--!strict
-- Reliques : garantie, tirages, niveaux, socles, bonus, anciennes sauvegardes et refus du
-- serveur.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local RelicConfig = require(Shared.Config.RelicConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local Economy = require(Shared.Game.Economy)
local Observatory = require(Shared.Game.Observatory)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Relics = require(Shared.Game.Relics)
local PlayerSession = require((ServerScriptService :: any).Server.PlayerSession)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Reliques")

-- Une partie qui vient de renaître : la Terre est terminée.
local function reborn(seed: number?): PlanetSim.Sim
	local sim = Helpers.newSim(seed)
	Helpers.fill(sim, 0)
	assert(sim:rebirth(), "renaissance")
	sim:drain()
	return sim
end

-- Nombre de reliques reçues, niveaux compris.
local function owned(data: PlayerData.Data): number
	local total = 0
	for _, level in data.relics do
		total += level
	end
	return total
end

local function relicEvents(events: { any }): { any }
	local found = {}
	for _, event in events do
		if event.type == "relic" then
			table.insert(found, event)
		end
	end
	return found
end

suite:test("une planète à 100 % donne une relique, une seule fois", function()
	local sim = Helpers.newSim(3)
	local data = sim.data
	Helpers.fill(sim, 1)
	Helpers.run(sim, 0.5)
	check(owned(data) == 0, "relique avant 100 %")
	Helpers.fill(sim, 0)
	sim:step(0.1)
	local events = relicEvents(sim:drain())
	check(owned(data) == 1 and #events == 1, `{owned(data)} relique(s), {#events} annonce(s)`)
	check(events[1].planet == 1 and events[1].level == 1, "annonce")
	Helpers.run(sim, 1)
	assert(sim:rebirth(), "renaissance")
	Helpers.run(sim, 1)
	check(owned(data) == 1, "relique donnée deux fois")
	-- La planète suivante, même sans planète d'après, donne la sienne : une nouvelle.
	Helpers.fill(sim, 0)
	sim:step(0.1)
	check(owned(data) == 2, "Roche à 100 % sans relique")
	local different = 0
	for _ in data.relics do
		different += 1
	end
	check(different == 2, "la seconde relique est un doublon")
	return nil
end)

suite:test("la renaissance juste après la dernière tuile donne aussi la relique", function()
	local sim = reborn()
	check(owned(sim.data) == 1, `{owned(sim.data)}`)
	return nil
end)

suite:test("garantie : d'abord une nouvelle, puis un doublon, jamais au-delà du niveau 5", function()
	local data = PlayerData.template()
	local random = Random.new(11)
	for planet = 1, #RelicConfig.Relics do
		local gift = Relics.reward(data, planet, random)
		check(gift ~= nil and gift.level == 1, `planète {planet} : doublon trop tôt`)
	end
	local again = Relics.reward(data, 20, random)
	check(again ~= nil and again.level == 2, "pas de doublon après les six")
	check(Relics.reward(data, 20, random) == nil, "planète récompensée deux fois")
	for _ = 1, 200 do
		Relics.give(data, random)
	end
	for _, relic in RelicConfig.Relics do
		check(Relics.level(data, relic.Key) == RelicConfig.MaxLevel, `{relic.Key} : niveau`)
	end
	check(Relics.give(data, random) == nil, "relique au-delà du maximum")
	check(Relics.reward(data, 21, random) == nil and data.relicGifts["21"] == true, "garantie au maximum")
	check(#Relics.roll(data, 100000, random) == 0, "chute au-delà du maximum")
	return nil
end)

suite:test("chute : environ 1 bloc sur 1 000, en jeu seulement", function()
	local random = Random.new(5)
	local blocks, drops = 400000, 0
	local data = PlayerData.template()
	for _ = 1, blocks do
		local gifts = Relics.roll(data, 1, random)
		if #gifts > 0 then
			drops += 1
			data.relics = {} -- pour ne jamais atteindre le niveau maximal
		end
	end
	local rate = drops / blocks
	check(math.abs(rate - RelicConfig.DropChance) < RelicConfig.DropChance * 0.25, `1 sur {1 / rate}`)

	-- Beaucoup de feuilles recyclées en jeu, puis la même quantité hors ligne.
	local function loaded(): PlanetSim.Sim
		local sim = Helpers.newSim(9)
		sim.data.hopper = 3e6
		sim.data.machines[1].level = 1e6
		sim:drain()
		return sim
	end
	local online = loaded()
	for _ = 1, 60 do
		online:step(0.1)
	end
	check(online.data.blocks > 10000, `{online.data.blocks} blocs`)
	check(owned(online.data) > 0, "aucune relique en jeu")
	local offline = loaded()
	offline:absent(GameConfig.Offline.MaxSeconds)
	check(offline.data.blocks > 10000, `{offline.data.blocks} blocs hors ligne`)
	check(owned(offline.data) == 0, "relique tombée hors ligne")
	return string.format("1 sur %.0f", 1 / rate)
end)

suite:test("socles : planètes terminées, relique possédée, un seul exemplaire", function()
	local sim = reborn()
	local data = sim.data
	table.clear(data.relics)
	data.relics.coins = 1
	data.relics.build = 3
	check(not sim:placeRelic(2, "coins"), "socle de la planète en cours")
	check(not sim:placeRelic(1, "leaves"), "relique non possédée")
	check(not sim:placeRelic(1, "inconnue"), "relique inconnue")
	check(sim:placeRelic(1, "coins") and Relics.on(data, 1) == "coins", "pose")
	check(sim:placeRelic(1, "build") and Relics.on(data, 1) == "build", "remplacement")
	check(Relics.placedOn(data, "coins") == nil and data.relics.coins == 1, "ancienne relique perdue")
	-- Un second socle : la relique déplacée quitte le premier.
	table.insert(data.history, { planet = 2, tilesPerEdge = 18, trees = {} })
	check(sim:placeRelic(2, "build"), "second socle")
	check(Relics.on(data, 1) == nil and Relics.on(data, 2) == "build", "relique sur deux socles")
	check(sim:removeRelic(2) and Relics.on(data, 2) == nil and not sim:removeRelic(2), "retrait")
	check(data.relics.build == 3, "niveau perdu")
	return nil
end)

suite:test("seule une relique posée agit, sur son bonus seulement", function()
	local sim = reborn()
	local data = sim.data
	local past = data.history[1]
	local function measures(): { [string]: number }
		return {
			coins = Economy.coinFactor(data),
			leaves = Economy.leafSpeed(data),
			recycle = Economy.recycleFactor(data),
			build = Economy.buildFactor(data),
			resource = Economy.resourceRate(data, 1, past.trees),
		}
	end
	table.clear(data.relics)
	local base = measures()
	for _, relic in RelicConfig.Relics do
		data.relics[relic.Key] = 1
	end
	for key, value in measures() do
		check(math.abs(value - base[key]) < 1e-9, `{key} agit sans être posée`)
	end
	for _, level in { 1, RelicConfig.MaxLevel } do
		for _, relic in RelicConfig.Relics do
			data.relics[relic.Key] = level
			assert(sim:placeRelic(1, relic.Key), "pose")
			for key, value in measures() do
				local expected = if key == relic.Key then 1 + 0.25 * level else 1
				check(math.abs(value / base[key] - expected) < 1e-6, `{relic.Key} {level} : {key} ×{value / base[key]}`)
			end
		end
	end
	check(math.abs(Relics.bonusAt(5) - 1.25) < 1e-9, "bonus au niveau 5")
	-- Les animaux poseurs profitent aussi de leur relique.
	for role, relic in { placer = "build" } do
		sim:removeRelic(1)
		local alone = Economy.animalPower(data, `{role}_common:0`)
		assert(sim:placeRelic(1, relic), "pose")
		check(Economy.animalPower(data, `{role}_common:0`) > alone * 1.2, `animal {role}`)
	end
	return nil
end)

suite:test("la renaissance garde les reliques et les socles", function()
	local sim = Helpers.newSim(4)
	local data = sim.data
	-- Un socle déjà occupé au moment de renaître.
	data.relics.coins = 2
	data.history = { { planet = 2, tilesPerEdge = 18, trees = {} } }
	data.relicGifts["2"] = true
	assert(sim:placeRelic(2, "coins"), "pose")
	Helpers.fill(sim, 0)
	assert(sim:rebirth(), "renaissance")
	check(Relics.on(data, 2) == "coins" and data.relics.coins == 2, "relique perdue à la renaissance")
	check(owned(data) == 3, "relique de la planète quittée")
	return nil
end)

suite:test("une ancienne partie reçoit une relique par planète terminée, sans rien perdre", function()
	-- Telle que l'étape 3 l'enregistrait : Terre terminée, Roche à 100 %.
	local sim = reborn()
	Helpers.fill(sim, 0)
	local old: any = HttpService:JSONDecode(HttpService:JSONEncode(sim.data))
	old.version = 3
	old.relics, old.pedestals, old.relicGifts = nil, nil, nil
	old.coins = 1234
	old.history[1].waiting = 55
	local before = HttpService:JSONDecode(HttpService:JSONEncode(old))
	local loaded = PlanetSim.new(old, 2)
	local data = loaded.data
	check(data.version == PlayerData.VERSION, "version")
	check(data.coins == before.coins and data.stardust == 55, "progression")
	check(#data.tiles == #before.tiles and #data.history[1].trees == #before.history[1].trees, "planètes")
	loaded:step(0.1)
	local events = relicEvents(loaded:drain())
	check(#events == 2 and owned(data) == 2, `{#events} annonce(s)`)
	-- Rouverte, elle ne reçoit rien de plus.
	local again = PlanetSim.new(HttpService:JSONDecode(HttpService:JSONEncode(data)), 2)
	again:step(0.1)
	check(owned(again.data) == 2 and #relicEvents(again:drain()) == 0, "reliques données à nouveau")
	return nil
end)

suite:test("les socles tiennent sur la plateforme sans se toucher", function()
	local observatory = WorldConfig.Observatory
	for count = 1, RelicConfig.Pedestals do
		local places = {}
		for index = 1, count do
			local place = Observatory.pedestalOffset(index, count)
			check(place.Magnitude <= observatory.Radius - 3, `{count} : hors de la plateforme`)
			for _, point in { observatory.Arrival, observatory.ReturnPortal, observatory.Telescope } do
				local gap = Vector3.new(place.X - point.X, 0, place.Z - point.Z).Magnitude
				check(gap > 7, `{count} : socle {index} trop près ({gap})`)
			end
			for _, other in places do
				check((place - other).Magnitude > 4.5, `{count} : socles qui se touchent`)
			end
			table.insert(places, place)
		end
	end
	return nil
end)

suite:test("sauvegarde v12 : les reliques retirées renforcent la relique de pièces", function()
	local data = PlayerData.template()
	data.version = 12
	data.relics = { coins = 2, xp = 2, resource = 3, build = 1 }
	data.pedestals = { ["1"] = "xp", ["2"] = "build", ["6"] = "coins" }
	PlayerData.migrate(data)
	check(data.relics.coins == RelicConfig.MaxLevel and data.relics.xp == nil, "niveaux")
	check(data.pedestals["1"] == nil and data.pedestals["2"] == "build" and data.pedestals["6"] == nil, "socles")
	return nil
end)

local SLOT = 4

suite:test("le serveur ne pose que sur sa plateforme et annonce à l'arrivée", function()
	local sim = reborn()
	local data = sim.data
	-- Partie pas encore récompensée, comme une ancienne sauvegarde.
	table.clear(data.relics)
	table.clear(data.relicGifts)

	local character = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = character
	Instance.new("Humanoid").Parent = character
	local player = { Character = character, SetAttribute = function() end }
	local sent: { any } = {}
	local update = {
		FireClient = function(_, _, message: any)
			table.insert(sent, message)
		end,
	}
	local session = PlayerSession.new(player :: any, SLOT, { Data = data }, false, update :: any)
	session:step(0.1) -- la relique arrive avant que le client soit prêt
	check(#sent == 0, "message avant que le client soit prêt")
	session:handle("ready", nil, nil)
	check(#sent == 1 and #relicEvents(sent[1].events) == 1, "annonce perdue")
	local key = next(data.relics) :: string
	check(sent[1].snapshot.inventory.relics[key] == 1, "reliques absentes de l'image envoyée")

	local center = WorldConfig.observatoryCenter(SLOT)
	local function try(): boolean
		session:handle("placeRelic", 1, key)
		return Relics.on(data, 1) == key
	end
	root.CFrame = CFrame.new(center + Vector3.new(0, 3, 0))
	check(not try(), "pose depuis la planète")
	session.zone = "island"
	check(not try(), "pose depuis l'île")
	session.zone = "observatory"
	root.CFrame = CFrame.new(center + Vector3.new(500, 3, 0))
	check(not try(), "pose loin de sa plateforme")
	root.CFrame = CFrame.new(center + Vector3.new(0, 3, 0))
	session:handle("placeRelic", "1", key)
	session:handle("placeRelic", 1, 5)
	check(Relics.on(data, 1) == nil, "valeurs fausses acceptées")
	check(try(), "pose refusée sur sa plateforme")
	session.zone = "island"
	session:handle("removeRelic", 1)
	check(Relics.on(data, 1) == key, "retrait depuis l'île")
	session.zone = "observatory"
	session:handle("removeRelic", 1)
	check(Relics.on(data, 1) == nil, "retrait refusé")
	character:Destroy()
	return nil
end)

return suite
