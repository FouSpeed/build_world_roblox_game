--!strict
-- La pluie de comètes sur l'île (phase 8) : calendrier, comètes de chacun, captures vérifiées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CometConfig = require(Shared.Config.CometConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local CometShower = require(Shared.Game.CometShower)
local Economy = require(Shared.Game.Economy)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Pluie de comètes")

type Fake = { sim: any, zone: string, at: Vector3?, inbox: { any }, paid: number }

local function fake(planet: number?): Fake
	local sim = Helpers.newSim()
	if planet then
		sim.data.planet = planet
	end
	return { sim = sim, zone = "planet", at = nil, inbox = {}, paid = 0 }
end

local function newShower(seed: number?): CometShower.Shower
	return CometShower.new({
		position = function(member: Fake): Vector3?
			return member.at
		end,
		send = function(member: Fake, message: { [string]: any })
			table.insert(member.inbox, message.comets)
		end,
		paid = function(member: Fake)
			member.paid += 1
		end,
	}, Random.new(seed or 3))
end

local function run(shower: CometShower.Shower, seconds: number, members: { Fake })
	for _ = 1, math.round(seconds / 0.1) do
		shower:step(0.1, members)
	end
end

local function phases(member: Fake): { string }
	local list = {}
	for _, message in member.inbox do
		if message.phase then
			table.insert(list, message.phase)
		end
	end
	return list
end

suite:test("une pluie toutes les 5 à 10 minutes, annoncée 30 s avant", function()
	local shower = newShower()
	local member = fake()
	check(shower.phase == "idle" and not shower:inviting(), "pluie dès le début")
	local first = shower.left
	check(first >= CometConfig.IntervalMin and first <= CometConfig.IntervalMax, `première dans {first} s`)
	run(shower, first + 0.1, { member })
	check(shower.phase == "warning" and shower:inviting(), "pas d'annonce")
	check(math.abs(shower.left - CometConfig.Warning) < 0.2, `annonce de {shower.left} s`)
	run(shower, CometConfig.Warning, { member })
	check(shower.phase == "shower", "pas de pluie après l'annonce")
	run(shower, CometConfig.Duration, { member })
	check(shower.phase == "idle" and not shower:inviting(), "la pluie ne s'arrête pas")
	local list = table.concat(phases(member), ",")
	check(list == "warning,shower,idle", list)
	return `première dans {math.round(first)} s`
end)

suite:test("chacun reçoit ses 10 comètes, posées sur l'île loin des structures", function()
	local shower = newShower()
	local a, b = fake(), fake()
	shower:start(1)
	run(shower, 1.2 + CometConfig.SpawnWindow, { a, b })
	check(shower.phase == "shower", shower.phase)
	local mine, theirs = shower:comets(a), shower:comets(b)
	local count, rainbow = 0, 0
	for id, comet in mine do
		count += 1
		rainbow += if comet.variant == "rainbow" then 1 else 0
		check(theirs[id] == nil, "une comète partagée entre deux joueurs")
		local flat = Vector3.new(comet.position.X, 0, comet.position.Z).Magnitude
		check(flat >= CometConfig.InnerRadius - 0.01 and flat <= CometConfig.OuterRadius + 0.01, `posée à {flat} studs`)
		for index in WorldConfig.Island.Stands do
			local stand = WorldConfig.standCFrame(index).Position
			check((stand - comet.position).Magnitude >= CometConfig.Clearance - 0.01, "posée sur une structure")
		end
	end
	check(count == CometConfig.PerPlayer, `{count} comètes`)
	-- Le client de A n'a reçu que les siennes.
	local announced = 0
	for _, message in a.inbox do
		for _, comet in message.add or {} do
			check(mine[comet.id] ~= nil, "comète d'un autre envoyée")
			announced += 1
		end
	end
	check(announced == CometConfig.PerPlayer, `{announced} annoncées`)
	return `{count} comètes chacun, dont {rainbow} arc-en-ciel`
end)

suite:test("on attrape les siennes sur l'île, payées selon sa planète", function()
	local shower = newShower()
	local earth, lava = fake(1), fake(5)
	shower:start(0.5)
	run(shower, 0.8, { earth, lava })
	check(shower.phase == "shower", shower.phase)
	local id, comet = next(shower:comets(earth))
	assert(id and comet)
	-- Pas encore posée, ou joueur ailleurs que sur l'île : rien.
	earth.zone, earth.at = "island", comet.position
	check(not shower:tap(earth, id), "attrapée en pleine chute")
	run(shower, CometConfig.FallSeconds + 0.2, {})
	earth.zone = "planet"
	check(not shower:tap(earth, id), "attrapée hors de l'île")
	-- La comète d'un autre : refusée.
	lava.zone, lava.at = "island", comet.position
	check(not shower:tap(lava, id), "comète d'un autre attrapée")
	-- De trop loin : refusée ; de près : payée.
	earth.zone = "island"
	earth.at = comet.position + Vector3.new(CometConfig.TapReach + 5, 0, 0)
	check(not shower:tap(earth, id), "attrapée de trop loin")
	run(shower, 0.2, {})
	earth.at = comet.position + Vector3.new(CometConfig.TapReach - 2, 0, 0)
	local coins = earth.sim.data.coins
	check(shower:tap(earth, id), "appui refusé")
	local value = Economy.creatureValue(earth.sim.data, comet.variant)
	check(earth.sim.data.coins - coins == value and earth.paid == 1, "pas payée")
	check(not shower:tap(earth, id), "attrapée deux fois")
	-- En passant dessus, sans appuyer.
	run(shower, 4, { earth, lava })
	local other, second = next(shower:comets(earth))
	assert(other and second)
	earth.at = second.position
	run(shower, 0.1, { earth, lava })
	check(shower:comets(earth)[other] == nil, "pas attrapée en passant")
	-- La valeur suit la planète en cours.
	check(Economy.creatureValue(lava.sim.data, "golden") > Economy.creatureValue(earth.sim.data, "golden") * 4, "valeur")
	return `{value} pièces pour une {comet.variant} sur la Terre`
end)

suite:test("les comètes restantes disparaissent à la fin", function()
	local shower = newShower()
	local member = fake()
	shower:start(0.5)
	run(shower, 1.5 + CometConfig.Duration, { member })
	check(shower.phase == "idle", shower.phase)
	check(next(shower:comets(member)) == nil, "comètes restées après la pluie")
	-- Un joueur qui arrive pendant la pluie reçoit l'état et ses comètes.
	shower:start(0.5)
	run(shower, 5, { member })
	local late = fake()
	run(shower, 1, { member, late })
	late.inbox = {}
	shower:join(late)
	local status = late.inbox[1]
	check(status and status.phase == "shower" and #status.add > 0, "état non envoyé à l'arrivée")
	return nil
end)

return suite
