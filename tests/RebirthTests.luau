--!strict
-- Le rebirth (phase 7) : retour à la planète 1 quand Nexus est assez remplie, ce qui est
-- gardé ou remis à zéro, les points de rebirth et l'autel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local Altar = require(Shared.Game.Altar)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Relics = require(Shared.Game.Relics)
local Store = require(Shared.Game.Store)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Rebirth")

-- Une partie sur Nexus au niveau `level`, avec une planète terminée derrière elle.
local function onNexus(level: number): PlanetSim.Sim
	local data = PlayerData.template()
	PlayerData.startPlanet(data, 1)
	data.history = {
		{
			planet = 1,
			tilesPerEdge = PlanetCatalog.get(1).TilesPerEdge,
			trees = { { id = 900, tile = 3, kind = "rare", birth = 0 }, { id = 901, tile = 9, kind = "basic", birth = 0 } },
			waiting = 42,
		},
	}
	PlayerData.startPlanet(data, PlanetCatalog.Count + level)
	return PlanetSim.new(data, 1)
end

suite:test("niveau de Nexus demandé : 1, puis 5, 10, 15…", function()
	local wanted = { 1, 5, 10, 15, 20 }
	for n, level in wanted do
		check(Altar.requirement(n) == level, `rebirth {n} : niveau {Altar.requirement(n)}`)
	end
	local sim = onNexus(1)
	check(not sim:canRebirthRun(), "rebirth sans niveau rempli")
	check(not sim:rebirthRun(), "rebirth accepté trop tôt")
	return nil
end)

suite:test("le rebirth remet à zéro ce qu'il faut et garde le reste", function()
	local sim = onNexus(3) -- niveaux 1 et 2 remplis
	local data = sim.data
	data.coins, data.bagLevel, data.crystals, data.xp = 5000, 4, 10, 900
	data.machines[1].level = 12
	data.seeds["11:epic"] = 1
	table.insert(data.trees, { id = 950, tile = data.tiles[2], kind = "legendary", birth = 0 })
	data.animals["collector_epic:0"] = 1
	data.relics.coins = 2
	data.resources.humus, data.resources.shards = 10, 77
	data.upgrades.humusLeaves = 3
	data.skills.bigBag = 2
	data.passes.coins = true
	data.creatureUpgrades.creatureCount = 3
	local speedBefore = Economy.speed(data) / (1 + data.crystals * 0.6)
	local can, required = sim:canRebirthRun()
	check(can and required == 1, "rebirth refusé")
	check(sim:rebirthRun(), "rebirth refusé")
	check(data.planet == 1 and #data.history == 0 and sim:kind().Key == "earth", "pas de retour à la Terre")
	check(data.coins == 0 and data.bagLevel == 0 and data.crystals == 0, "pièces, sac ou cristaux gardés")
	check(next(data.creatureUpgrades) == nil, "améliorations des créatures gardées")
	check(#data.machines == 1 and data.machines[1].level == 1, "composteur gardé")
	check(#data.trees == 1 and data.trees[1].kind == "basic", "arbres de départ")
	local stored: { [number]: boolean } = {}
	for _, tree in data.storedTrees do
		stored[tree.id] = true
	end
	check(stored[900] and stored[950] and not stored[901], "arbres plantés pas rangés (ou arbre basique gardé)")
	check(data.reborn == 1 and data.rebirthPoints == 2, `{data.rebirthPoints} points`)
	check(data.xp == 900 and data.skills.bigBag == 2 and data.relics.coins == 2, "progression perdue")
	check(data.animals["collector_epic:0"] == 1 and data.seeds["11:epic"] == 1, "animaux ou graines perdus")
	check(data.resources.humus == 52 and data.resources.shards == 77, "ressources perdues (ou au sol oubliée)")
	check(data.upgrades.humusLeaves == 3 and data.passes.coins, "améliorations ou pass perdus")
	check(Economy.speed(data) > speedBefore * 1.4, "pas de bonus de vitesse")
	check(Relics.hasPedestal(data, 1) and Relics.hasPedestal(data, 6), "socles fermés")
	-- La Terre refaite redonne sa relique, et le prochain rebirth demande le niveau 5.
	check(next(data.relicGifts) == nil, "reliques déjà données")
	local _, upcoming = sim:canRebirthRun()
	check(upcoming == 5, `prochain rebirth au niveau {upcoming}`)
	return nil
end)

suite:test("l'autel : places d'animaux, places d'arbres et vitesse, payées en points", function()
	local sim = Helpers.newSim()
	local data = sim.data
	check(not sim:buyAltar("altarAnimals"), "achat sans point")
	data.rebirthPoints = 100
	local animals, trees, speed = Store.maxActive(data), Economy.treeLimit(data), Economy.speed(data)
	check(sim:buyAltar("altarAnimals") and data.rebirthPoints == 98, "prix du premier niveau")
	check(sim:buyAltar("altarAnimals") and data.rebirthPoints == 94, "prix du second niveau")
	check(Store.maxActive(data) == animals + 2, "places d'animaux")
	check(sim:buyAltar("altarTrees") and Economy.treeLimit(data) == trees + 2, "places d'arbres")
	check(sim:buyAltar("altarSpeed") and math.abs(Economy.speed(data) - speed * 1.1) < 1e-6, "vitesse")
	data.rebirthPoints = 1e6
	for _ = 1, 20 do
		sim:buyAltar("altarTrees")
	end
	check(Altar.level(data, "altarTrees") == 10 and Altar.price(data, "altarTrees") == nil, "plafond")
	data.skills.treeSlots = 25
	check(Economy.treeLimit(data) == RebirthConfig.MaxTrees, "plus de 40 arbres")
	check(not sim:buyAltar("inconnu"), "amélioration inconnue")
	return nil
end)

return suite
