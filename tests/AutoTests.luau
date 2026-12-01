--!strict
-- Le mode Auto : le pilote automatique (où il va, quand il change de cible) et son déblocage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared.Config.MovementConfig)
local Autopilot = require(Shared.Game.Autopilot)
local Economy = require(Shared.Game.Economy)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Mode Auto")

-- Un point à `angle` radians du pôle, dans la direction X.
local function at(angle: number): Vector3
	return Vector3.new(math.sin(angle), math.cos(angle), 0)
end

local function world(overrides: { [string]: any }): Autopilot.World
	local base: { [string]: any } = {
		up = at(0),
		radius = 40,
		leaves = {},
		frontier = {},
		composters = { { id = 1, up = at(0.5) } },
		bag = 0,
		capacity = 10,
		blocks = 0,
	}
	for key, value in overrides do
		base[key] = value
	end
	return base :: any
end

suite:test("il choisit : blocs à poser, puis feuilles, puis composteur", function()
	local pilot = Autopilot.new()
	local leaves = { [7] = at(0.3), [8] = at(0.1) }
	local frontier = { { id = 50, up = at(0.4) }, { id = 51, up = at(0.2) } }
	local target = Autopilot.choose(pilot, world({ leaves = leaves, frontier = frontier, blocks = 2 }))
	check(target ~= nil and target.key == "tile51", `avec des blocs : {target and target.key}`)
	target = Autopilot.choose(pilot, world({ leaves = leaves, frontier = frontier, blocks = 0, bag = 3 }))
	check(target ~= nil and target.key == "leaf8", `sans bloc : {target and target.key}`)
	target = Autopilot.choose(pilot, world({ leaves = leaves, bag = 10 }))
	check(target ~= nil and target.key == "composter1", `sac plein : {target and target.key}`)
	target = Autopilot.choose(pilot, world({ bag = 2 }))
	check(target ~= nil and target.key == "composter1", `plus de feuille au sol : {target and target.key}`)
	target = Autopilot.choose(pilot, world({}))
	check(target == nil, "rien à faire : il ne devrait pas bouger")
	return nil
end)

suite:test("il marche vers sa cible, s'arrête à côté et change de cible s'il est bloqué", function()
	local pilot = Autopilot.new()
	local here = world({ leaves = { [1] = at(0.3), [2] = at(0.6) } })
	local move = Autopilot.step(pilot, here, 0.1)
	check(math.abs(move.Magnitude - 1) < 1e-6 and move.X > 0.9, `direction {move}`)
	check(math.abs(move:Dot(here.up)) < 1e-6, "direction pas tangente à la planète")
	-- À côté du composteur, sac plein : il attend que le sac se vide.
	move = Autopilot.step(pilot, world({ up = at(0.5), bag = 10 }), 0.1)
	check(move.Magnitude == 0, "il devrait attendre au composteur")
	-- Il ne se rapproche plus de la feuille 1 (un bord l'arrête) : il essaie la 2.
	pilot = Autopilot.new()
	local _, first = Autopilot.step(pilot, here, 0.1)
	for _ = 1, math.ceil(Autopilot.StuckSeconds / 0.1) + 1 do
		Autopilot.step(pilot, here, 0.1)
	end
	local _, after = Autopilot.step(pilot, here, 0.1)
	check(first ~= nil and first.key == "leaf1", `première cible {first and first.key}`)
	check(after ~= nil and after.key == "leaf2", `après blocage {after and after.key}`)
	-- La cible laissée de côté revient après quelques secondes.
	for _ = 1, math.ceil(Autopilot.SkipSeconds / 0.1) + 1 do
		Autopilot.step(pilot, world({ up = at(0.6), leaves = { [1] = at(0.3), [2] = at(0.6) } }), 0.1)
	end
	check(pilot.skip.leaf1 == nil, "feuille 1 toujours écartée")
	return nil
end)

suite:test("seul sur la Terre, il ramasse, recycle et construit", function()
	local sim = Helpers.newSim(3)
	local data = sim.data
	local _, start = Helpers.spot(sim)
	local state = PlanetMotor.new(start, start:Cross(Vector3.xAxis))
	local pilot = Autopilot.new()
	local placed = sim.surface.placedCount
	local dt = 0.1
	local seconds = 600
	for index = 1, math.round(seconds / dt) do
		local leaves: { [number]: Vector3 } = {}
		for id, leaf in sim.leaves do
			leaves[id] = leaf.up
		end
		local frontier: { Autopilot.Spot } = {}
		for tile in sim.surface.frontier do
			table.insert(frontier, { id = tile, up = sim:tileCenter(tile) })
		end
		local composters: { Autopilot.Spot } = {}
		for _, machine in data.machines do
			if machine.tile ~= 0 and SimCore.isComposter(machine.kind) then
				table.insert(composters, { id = machine.id, up = sim:tileCenter(machine.tile) })
			end
		end
		local move = Autopilot.step(pilot, {
			up = state.up,
			radius = sim.surface.radius,
			leaves = leaves,
			frontier = frontier,
			composters = composters,
			bag = data.leaves,
			capacity = Economy.bagCapacity(data),
			blocks = data.blocks,
		}, dt)
		PlanetMotor.step(state, { move = move, jumpHeld = false, jumpPressed = false }, dt, sim.surface, MovementConfig)
		sim:step(dt, state.up)
		if index % 500 == 0 then
			sim:drain()
			task.wait()
		end
	end
	local built = sim.surface.placedCount - placed
	check(built >= 25, `seulement {built} cases posées en 10 min`)
	check(data.xp > 0, "aucune XP gagnée")
	return `{built} cases posées en 10 min, {math.floor(data.coins)} pièces`
end)

suite:test("le déblocage est gardé dans la sauvegarde", function()
	local sim = Helpers.newSim()
	check(sim.data.autoUnlocked == false, "débloqué dès le départ")
	check(sim:unlockAuto(), "déblocage refusé")
	check(sim.data.autoUnlocked == true, "déblocage pas enregistré")
	check(not sim:unlockAuto(), "débloqué deux fois")
	-- Une ancienne partie, sans le champ, le reçoit.
	local old = PlayerData.template() :: any
	old.autoUnlocked = nil
	old.version = 7
	PlayerData.migrate(old)
	check(old.autoUnlocked == false, `ancienne partie : {old.autoUnlocked}`)
	return nil
end)

return suite
