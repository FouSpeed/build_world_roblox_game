--!strict
-- La planète 11, Nexus (phase 7) : niveaux, taille, coût, Éclats de noyau et améliorations.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreConfig = require(Shared.Config.CoreConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local PlayerData = require(Shared.Game.PlayerData)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Planète 11")

local FIRST = PlanetCatalog.Count + 1

-- Une partie sur la planète 11, au niveau 1.
local function onCore(): PlanetSim.Sim
	local data = PlayerData.template()
	PlayerData.startPlanet(data, FIRST)
	return PlanetSim.new(data, 1)
end

suite:test("après la planète 10, le décollage mène à Nexus, niveau 1", function()
	local data = PlayerData.template()
	PlayerData.startPlanet(data, PlanetCatalog.Count)
	local sim = PlanetSim.new(data, 1)
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "décollage refusé")
	check(data.planet == FIRST and PlanetCatalog.coreLevel(data.planet) == 1, `planète {data.planet}`)
	check(sim:kind().Key == "core" and sim:kind().Creature == "comet", "pas Nexus")
	check(#data.history == 1 and data.history[1].planet == PlanetCatalog.Count, "planète 10 oubliée")
	return nil
end)

suite:test("Nexus grandit jusqu'à sa taille maximale, puis coûte plus cher", function()
	local previous, cost = 0, 0
	local lines = {}
	for level = 1, 12 do
		local kind = PlanetCatalog.get(PlanetCatalog.Count + level)
		local tiles = CubeSphere.tileCount(kind.TilesPerEdge)
		check(tiles >= previous and kind.LeavesPerBlock >= cost, `niveau {level}`)
		if kind.TilesPerEdge < CoreConfig.MaxTilesPerEdge then
			check(kind.LeavesPerBlock == CoreConfig.LeavesPerBlock, "plus cher avant la taille maximale")
		end
		previous, cost = tiles, kind.LeavesPerBlock
		table.insert(lines, `{level} : {tiles} tuiles, {cost} feuilles`)
	end
	check(previous == CubeSphere.tileCount(CoreConfig.MaxTilesPerEdge), "taille maximale dépassée")
	check(cost > CoreConfig.LeavesPerBlock, "jamais plus cher")
	-- L'apparence s'embellit par paliers.
	local low, high = PlanetCatalog.get(FIRST), PlanetCatalog.get(PlanetCatalog.Count + 20)
	check(not low.GlowTiles and not low.TileReflectance, "brille dès le niveau 1")
	check(high.GlowTiles and high.TileReflectance and high.Look.Air == "cosmic", "pas plus beau au niveau 20")
	return table.concat(lines, ", ")
end)

suite:test("monter de niveau : plus grande, presque vide, objets gardés, Éclats gagnés", function()
	local sim = onCore()
	local data = sim.data
	data.seeds["11:simple"] = 1
	check(Helpers.plantSeed(sim, "simple"), "plantation")
	data.blocks, data.leaves = 7, 5
	local trees = #data.trees
	local before = CubeSphere.tileCount(data.tilesPerEdge)
	check(not sim:rebirth(), "niveau suivant avant 100 %")
	Helpers.fill(sim, 0)
	sim:drain()
	check(sim:rebirth(), "niveau suivant refusé")
	check(PlanetCatalog.coreLevel(data.planet) == 2, "niveau inchangé")
	check(CubeSphere.tileCount(data.tilesPerEdge) > before, "pas plus grande")
	check(#data.tiles < 60, `{#data.tiles} tuiles gardées`)
	check(#data.trees == trees and #data.machines == 1 and data.machines[1].tile ~= 0, "objets perdus")
	for _, tree in data.trees do
		check(sim.surface.placed[tree.tile], "arbre dans le vide")
	end
	check(sim.surface.placed[data.machines[1].tile], "composteur dans le vide")
	check(data.blocks == 7 and data.leaves == 5, "blocs ou feuilles perdus")
	check(data.resources.shards == Economy.shardsFor(1) and data.coreBest == 1, "Éclats")
	check(#data.history == 0 and data.crystals == 0, "compté comme un décollage")
	local events = sim:drain()
	local announced = false
	for _, event in events do
		announced = announced or (event.type == "coreLevel" and event.level == 2)
	end
	check(announced, "niveau non annoncé")
	-- Les graines sont celles de Nexus, à tous les niveaux.
	data.seeds[PlayerData.seedKey(data.planet, "simple")] = 2
	check(data.seeds["11:simple"] == 2, "graines d'un autre niveau")
	check(Helpers.plantSeed(sim, "simple"), "graine du niveau 1 refusée")
	-- Et la partie se recharge à l'identique.
	local again = PlanetSim.new(HttpService:JSONDecode(HttpService:JSONEncode(data)), 1)
	check(again.surface.placedCount == sim.surface.placedCount and again.data.planet == data.planet, "reprise")
	return `{Economy.shardsFor(1)} Éclats au niveau 1, {Economy.shardsFor(10)} au niveau 10`
end)

suite:test("les Éclats achètent des améliorations sans fin", function()
	local sim = onCore()
	local data = sim.data
	check(not PlanetUpgrades.unlocked(data, "shards"), "vendues avant un niveau rempli")
	data.coreBest = 1
	data.resources.shards = 1e9
	local recycle, coins = Economy.recycleFactor(data), Economy.coinFactor(data)
	for _ = 1, 30 do
		check(sim:buyUpgrade("shardsRecycle") and sim:buyUpgrade("shardsCoins"), "achat refusé")
	end
	check(math.abs(Economy.recycleFactor(data) - recycle * 1.6) < 1e-6, "recyclage")
	check(math.abs(Economy.coinFactor(data) - coins * 1.6) < 1e-6, "pièces")
	check(PlanetUpgrades.price(data, "shardsBag") ~= nil, "plafond")
	-- Sur Nexus, les créatures rapportent plus à chaque niveau.
	data.coreBest = 0
	local one = Economy.creatureValue(data)
	data.planet = FIRST + 4
	check(Economy.creatureValue(data) > one * 2, "créatures du niveau 5")
	return nil
end)

suite:test("une ancienne partie sur la planète 14 passe sur Nexus, niveau 4", function()
	local data = PlayerData.template()
	PlayerData.startPlanet(data, 10)
	data.history = {
		{ planet = 10, tilesPerEdge = 18, trees = {}, waiting = 0 },
		{ planet = 12, tilesPerEdge = 18, trees = { { id = 90, tile = 5, kind = "epic", birth = 0 } }, waiting = 3 },
	}
	data.planet = 14
	data.tilesPerEdge = 18
	data.coreBest = nil :: any
	local sim = PlanetSim.new(data, 1)
	check(PlanetCatalog.coreLevel(sim.data.planet) == 4 and sim:kind().Key == "core", "pas sur Nexus")
	check(sim.data.tilesPerEdge == PlanetCatalog.get(14).TilesPerEdge, "taille non adaptée")
	check(#sim.data.history == 1 and sim.data.history[1].planet == 10, "anciennes planètes générées gardées")
	check(sim.data.coreBest == 3, `meilleur niveau {sim.data.coreBest}`)
	local kept = false
	for _, stored in sim.data.storedTrees do
		kept = kept or stored.id == 90
	end
	check(kept, "arbre perdu")
	return nil
end)

return suite
