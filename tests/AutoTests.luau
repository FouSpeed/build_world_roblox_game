--!strict
-- Le mode Auto : le pilote automatique (où il va, quand il change de cible) et son déblocage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared.Config.MovementConfig)
local Autopilot = require(Shared.Game.Autopilot)
local Creatures = require(Shared.Game.Creatures)
local Economy = require(Shared.Game.Economy)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local PlanetMotor = require(Shared.Movement.PlanetMotor)
local PlanetSim = require(Shared.Game.PlanetSim)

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

suite:test("il contourne un arbre sur son chemin, pas la cible elle-même", function()
	local tree = { up = at(0.1), radius = 1.2 }
	local here = world({ obstacles = { tree } })
	local straight = Autopilot.steer(world({}), at(0.3))
	local around = Autopilot.steer(here, at(0.3))
	local angle = math.deg(math.acos(math.clamp(straight:Dot(around), -1, 1)))
	check(angle > 15, `il fonce dans l'arbre (écart {math.floor(angle)}°)`)
	check(math.abs(around.Magnitude - 1) < 1e-6 and math.abs(around:Dot(here.up)) < 1e-6, "direction invalide")
	-- L'arbre est loin sur le côté : il va tout droit.
	local aside = Autopilot.steer(world({ obstacles = { { up = Vector3.new(0, math.cos(0.1), math.sin(0.1)), radius = 1.2 } } }), at(0.3))
	check(aside:Dot(straight) > 0.999, "détour inutile")
	-- Le composteur visé est un obstacle : il va droit dessus.
	local composter = Autopilot.steer(world({ obstacles = { { up = at(0.3), radius = 1.8 } } }), at(0.3))
	check(composter:Dot(straight) > 0.999, "détour autour de sa propre cible")
	return `écart {math.floor(angle)}°`
end)

suite:test("il n'entre jamais dans le portail, même pour une feuille tombée dedans", function()
	local portal = { up = at(0.1), radius = 3.2 }
	local straight = Autopilot.steer(world({}), at(0.3))
	-- Le portail sur son chemin : il le contourne.
	local around = Autopilot.steer(world({ forbidden = { portal } }), at(0.3))
	local angle = math.deg(math.acos(math.clamp(straight:Dot(around), -1, 1)))
	check(angle > 15, `il fonce dans le portail (écart {math.floor(angle)}°)`)
	-- Une cible juste derrière le portail : il le contourne quand même (pas comme un composteur).
	local behind = Autopilot.steer(world({ forbidden = { portal } }), at(0.12))
	check(behind:Dot(Autopilot.steer(world({}), at(0.12))) < 0.97, "il traverse le portail pour sa cible")
	-- Une feuille dans le portail est ignorée ; une case voisine se pose encore de l'extérieur.
	local pilot = Autopilot.new()
	local target = Autopilot.choose(pilot, world({ forbidden = { portal }, leaves = { [1] = at(0.1), [2] = at(0.4) } }))
	check(target ~= nil and target.key == "leaf2", `feuille dans le portail visée : {target and target.key}`)
	target = Autopilot.choose(pilot, world({ forbidden = { portal }, blocks = 1, frontier = { { id = 9, up = at(0.1 + 3 / 40) } } }))
	check(target ~= nil and target.key == "tile9", `case voisine du portail oubliée : {target and target.key}`)
	return `écart {math.floor(angle)}°`
end)

suite:test("il ne fait que ce que le joueur a choisi", function()
	local leaves = { [7] = at(0.3) }
	local frontier = { { id = 50, up = at(0.4) } }
	local creatures = { [3] = at(0.2) }
	local function choose(mode: string, overrides: { [string]: any }?): string?
		local base: { [string]: any } =
			{ mode = mode, leaves = leaves, frontier = frontier, creatures = creatures, blocks = 2, bag = 3 }
		for key, value in overrides or {} do
			base[key] = value
		end
		local target = Autopilot.choose(Autopilot.new(), world(base))
		return target and target.key
	end
	check(choose("blocks") == "tile50", `blocs : {choose("blocks")}`)
	check(choose("blocks", { blocks = 0 }) == nil, `blocs, sans bloc : {choose("blocks", { blocks = 0 })}`)
	check(choose("blocks", { bag = 10 }) == "tile50", "blocs, sac plein : il ne devrait pas aller au composteur")
	check(choose("leaves") == "leaf7", `feuilles : {choose("leaves")}`)
	check(choose("leaves", { bag = 10 }) == "composter1", `feuilles, sac plein : {choose("leaves", { bag = 10 })}`)
	check(choose("creatures") == "creature3", `créatures : {choose("creatures")}`)
	check(choose("creatures", { creatures = {} }) == nil, "créatures, aucune : il ne devrait pas bouger")
	-- Tout : les blocs d'abord, puis la plus proche entre feuille et créature.
	check(choose("all") == "tile50", `tout : {choose("all")}`)
	check(choose("all", { blocks = 0 }) == "creature3", `tout, sans bloc : {choose("all", { blocks = 0 })}`)
	check(choose("all", { blocks = 0, creatures = { [3] = at(0.5) } }) == "leaf7", "tout : feuille plus proche oubliée")
	check(Autopilot.isMode("leaves") and not Autopilot.isMode("fly"), "liste des modes")
	return nil
end)

suite:test("gratuit : seules les créatures ; le pass ouvre tous les modes", function()
	for _, mode in Autopilot.Modes do
		check(not Autopilot.allowed(mode, false, false), `{mode} : ouvert sans rien`)
		check(Autopilot.allowed(mode, true, false) == (mode == "creatures"), `{mode} : favori seul`)
		check(Autopilot.allowed(mode, false, true), `{mode} : refusé avec le pass`)
	end
	check(not Autopilot.allowed("fly", true, true), "mode inconnu accepté")
	return nil
end)

suite:test("au composteur, il vide tout son sac avant de repartir", function()
	local pilot = Autopilot.new()
	local leaves = { [1] = at(0.1) }
	local target = Autopilot.choose(pilot, world({ leaves = leaves, bag = 10 }))
	check(target ~= nil and target.key == "composter1", "sac plein : pas au composteur")
	-- Une partie déposée : il reste, même avec une feuille au sol.
	target = Autopilot.choose(pilot, world({ leaves = leaves, bag = 4 }))
	check(target ~= nil and target.key == "composter1", `repart trop tôt : {target and target.key}`)
	target = Autopilot.choose(pilot, world({ leaves = leaves, bag = 0 }))
	check(target ~= nil and target.key == "leaf1", `sac vide : {target and target.key}`)
	return nil
end)

type Played = { built: number, skipped: number, portalEntries: number, coins: number, xp: number }

-- Le pilote seul sur la Terre pendant `seconds`, dans le mode voulu, comme dans le jeu.
local function play(mode: string, seconds: number): Played
	local sim = Helpers.newSim(3)
	local data = sim.data
	local coins = data.coins
	local _, start = Helpers.spot(sim)
	local state = PlanetMotor.new(start, start:Cross(Vector3.xAxis))
	local pilot = Autopilot.new()
	local placed = sim.surface.placedCount
	-- Le joueur bute sur l'arbre, le composteur et le panneau, comme dans le jeu.
	sim.surface.obstacles = PlanetSim.obstacles(data.planet, data.trees, data.machines)
	local forbidden = PlanetSim.autoForbidden(data.planet)
	local portal = forbidden[1]
	local inPortal = sim.surface:distance(state.up, portal.up) <= portal.radius + 1.5 -- comme le jeu, qui réarme à 1,5 de plus
	local portalEntries = 0
	local skipped = 0
	local dt = 0.1
	for index = 1, math.round(seconds / dt) do
		local leaves: { [number]: Vector3 } = {}
		for id, leaf in sim.leaves do
			leaves[id] = leaf.up
		end
		local creatures: { [number]: Vector3 } = {}
		for id, creature in sim.creatures do
			creatures[id] = Creatures.position(creature)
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
			mode = mode,
			leaves = leaves,
			creatures = creatures,
			frontier = frontier,
			composters = composters,
			obstacles = sim.surface.obstacles,
			forbidden = forbidden,
			bag = data.leaves,
			capacity = Economy.bagCapacity(data),
			blocks = data.blocks,
		}, dt)
		for _, left in pilot.skip do
			if left == Autopilot.SkipSeconds then
				skipped += 1
			end
		end
		PlanetMotor.step(state, { move = move, jumpHeld = false, jumpPressed = false }, dt, sim.surface, MovementConfig)
		sim:step(dt, state.up)
		-- Le jeu fait changer de planète à cette distance du portail.
		local gap = sim.surface:distance(state.up, portal.up)
		if gap <= portal.radius and not inPortal then
			portalEntries += 1
			inPortal = true
		elseif gap > portal.radius + 1.5 then
			inPortal = false
		end
		if index % 500 == 0 then
			sim:drain()
			task.wait()
		end
	end
	return {
		built = sim.surface.placedCount - placed,
		skipped = skipped,
		portalEntries = portalEntries,
		coins = data.coins - coins,
		xp = data.xp,
	}
end

suite:test("seul sur la Terre, il ramasse, recycle, construit et attrape", function()
	local played = play("all", 600)
	check(played.built >= 25, `seulement {played.built} cases posées en 10 min`)
	check(played.xp > 0, "aucune XP gagnée")
	check(played.coins > 0, "aucune créature attrapée")
	check(played.skipped <= 10, `bloqué {played.skipped} fois`)
	check(played.portalEntries == 0, `entré {played.portalEntries} fois dans le portail`)
	return `{played.built} cases posées en 10 min, bloqué {played.skipped} fois, {math.floor(played.coins)} pièces`
end)

-- Les cases posées en passant (on remplit un emplacement en s'en approchant avec des blocs)
-- ne comptent pas : le test des modes vérifie qu'il ne vise que ce qui est choisi.
suite:test("en mode créatures, il gagne plus de pièces qu'en mode feuilles", function()
	local creatures = play("creatures", 120)
	local leaves = play("leaves", 120)
	check(creatures.portalEntries == 0 and leaves.portalEntries == 0, "entré dans le portail")
	check(creatures.coins > leaves.coins, `pas plus de pièces : {creatures.coins} contre {leaves.coins} (feuilles)`)
	return `2 min : {math.floor(creatures.coins)} pièces (créatures), {math.floor(leaves.coins)} (feuilles)`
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
