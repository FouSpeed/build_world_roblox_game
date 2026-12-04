--!strict
-- Le rebirth (phase 7) : retour à la planète 1 quand Nexus est assez remplie, ce qui est
-- gardé ou remis à zéro, le point de rebirth et l'arbre de rebirth (lot 2, chantier 9).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local RebirthTree = require(Shared.Game.RebirthTree)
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
		},
	}
	PlayerData.startPlanet(data, PlanetCatalog.Count + level)
	return PlanetSim.new(data, 1)
end

suite:test("niveau de Nexus demandé : 1, puis 5, 10, 15…", function()
	local wanted = { 1, 5, 10, 15, 20 }
	for n, level in wanted do
		check(RebirthTree.requirement(n) == level, `rebirth {n} : niveau {RebirthTree.requirement(n)}`)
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
	data.seeds.epic = 1
	table.insert(data.trees, { id = 950, tile = data.tiles[2], kind = "legendary", birth = 0 })
	data.animals["collector_epic:0"] = 1
	data.relics.coins = 2
	data.stardust = 87
	data.upgrades.humusCoins = 3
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
	check(data.reborn == 1 and data.rebirthPoints == 1, `{data.rebirthPoints} points`)
	check(data.xp == 900 and data.skills.bigBag == 2 and data.relics.coins == 2, "progression perdue")
	check(data.animals["collector_epic:0"] == 1 and data.seeds.epic == 1, "animaux ou graines perdus")
	check(data.stardust == 87, "Poussière d'étoile perdue")
	check(data.upgrades.humusCoins == 3 and data.passes.coins, "améliorations ou pass perdus")
	check(Economy.speed(data) > speedBefore * 1.4, "pas de bonus de vitesse")
	check(Relics.hasPedestal(data, 1) and Relics.hasPedestal(data, 4), "socles fermés")
	-- La Terre refaite redonne sa relique, et le prochain rebirth demande le niveau 5.
	check(next(data.relicGifts) == nil, "reliques déjà données")
	local _, upcoming = sim:canRebirthRun()
	check(upcoming == 5, `prochain rebirth au niveau {upcoming}`)
	return nil
end)

suite:test("l'arbre : la racine d'abord, puis les cases voisines, un point chacune", function()
	local sim = Helpers.newSim()
	local data = sim.data
	check(not sim:buyNode("root"), "achat sans point")
	data.rebirthPoints = 1 -- le premier rebirth : la racine est achetable
	check(not sim:buyNode("speed1"), "case achetée avant sa voisine")
	local speed = Economy.speed(data)
	check(sim:buyNode("root") and data.rebirthPoints == 0, "racine refusée")
	check(math.abs(Economy.speed(data) - speed * 1.1) < 1e-6, "vitesse de la racine")
	check(not sim:buyNode("root"), "racine achetée deux fois")
	data.rebirthPoints = 100
	local animals, trees = Store.maxActive(data), Economy.treeLimit(data)
	check(sim:buyNode("animals1") and Store.maxActive(data) == animals + 1, "place d'animal")
	check(sim:buyNode("trees1") and Economy.treeLimit(data) == trees + 2, "places d'arbres")
	check(not sim:buyNode("coins1"), "pièces avant les cases de vitesse")
	local coins = Economy.coinMultiplier(data)
	check(sim:buyNode("speed1") and sim:buyNode("speed2") and sim:buyNode("coins1"), "branche vitesse")
	check(math.abs(Economy.coinMultiplier(data) - coins * 1.25) < 1e-6, "pièces")
	check(not sim:buyNode("inconnu"), "case inconnue")
	return nil
end)

suite:test("l'arbre : pose des blocs plus rapide et plus loin", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.rebirthPoints = 100
	local interval, reach = Economy.buildInterval(data), Economy.buildReach(data)
	check(sim:buyNode("root") and sim:buyNode("build1"), "construction refusée")
	check(math.abs(Economy.buildInterval(data) - interval / 1.2) < 1e-6, "délai de pose")
	check(sim:buyNode("double") and sim:buyNode("build2") and sim:buyNode("reach1"), "portée refusée")
	check(math.abs(Economy.buildReach(data) - (reach + 2)) < 1e-6, "portée de pose")
	return nil
end)

suite:test("l'arbre : un composteur en plus, dans le sac, sur chaque planète", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.rebirthPoints = 100
	data.machines[1].level = 7
	for _, key in { "root", "trees1", "trees2", "trees3", "composter1" } do
		check(sim:buyNode(key), `{key} refusée`)
	end
	local function composters(): (number, number, number)
		local count, bag, level = 0, 0, 0
		for _, machine in data.machines do
			if machine.kind == "basic" then
				count += 1
				level = math.max(level, machine.level)
				if machine.tile == 0 then
					bag += 1
				end
			end
		end
		return count, bag, level
	end
	local count, bag, level = composters()
	check(count == 2 and bag == 1 and level == 7, `composteurs : {count}, dans le sac : {bag}, niveau {level}`)
	PlayerData.startPlanet(data, 2)
	count, bag = composters()
	check(count == 2 and bag == 1, "composteur en plus perdu au décollage")
	return nil
end)

suite:test("l'arbre complet : chaque point gardé donne de la vitesse", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.rebirthPoints = #RebirthConfig.Tree
	-- Dans l'ordre de la liste, chaque case vient après sa case parente.
	for _, node in RebirthConfig.Tree do
		check(sim:buyNode(node.Key), `{node.Key} refusée`)
	end
	check(RebirthTree.complete(data) and data.rebirthPoints == 0, "arbre pas complet")
	local speed = Economy.speed(data)
	data.rebirthPoints = 4
	local wanted = speed / (1 + RebirthTree.bonus(data, "speed") - 0.2) * (1 + RebirthTree.bonus(data, "speed"))
	check(math.abs(Economy.speed(data) - wanted) < 1e-6 and wanted > speed, "points gardés sans effet")
	data.skills.treeSlots = 25
	check(Economy.treeLimit(data) == RebirthConfig.MaxTrees, "plus de 40 arbres")
	return nil
end)

suite:test("sauvegarde v11 : l'autel est rendu en points, un par rebirth", function()
	local data = PlayerData.template()
	local old = data :: any
	old.version = 11
	old.rebirthTree = nil
	old.altar = { altarSpeed = 5, altarAnimals = 2 }
	data.reborn = 3
	data.rebirthPoints = 0
	PlayerData.migrate(data)
	check(data.rebirthPoints == 3 and next(data.rebirthTree) == nil, `{data.rebirthPoints} points`)
	check(old.altar == nil and data.version == PlayerData.VERSION, "ancien autel gardé")
	return nil
end)

return suite
