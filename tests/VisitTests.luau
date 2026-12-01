--!strict
-- Retour sur une planète terminée : production de sa ressource, sacs à ramasser, animaux,
-- arbres, graines, absence et anciennes sauvegardes.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Planètes terminées")

-- Une partie qui vient de renaître : la Terre est terminée, avec un arbre épique en plus.
local function reborn(seed: number?): PlanetSim.Sim
	local sim = Helpers.newSim(seed)
	sim.data.seeds.epic = 1
	Helpers.plantSeed(sim, "epic")
	Helpers.fill(sim, 0)
	assert(sim:rebirth(), "renaissance")
	sim:drain()
	return sim
end

local function inPiles(sim: PlanetSim.Sim): number
	local total = 0
	for _, pile in (sim.visit :: SimCore.Visit).piles do
		total += pile.amount
	end
	return total
end

-- Une tuile libre de la planète visitée et un endroit proche où se tenir.
local function visitSpot(sim: PlanetSim.Sim): (number, Vector3)
	local visit = sim.visit :: SimCore.Visit
	local occupied = SimCore.builtTiles(visit.past.planet, visit.past.trees, {})
	for _, tile in visit.tiles do
		if not occupied[tile] then
			local center = require(Shared.Planet.CubeSphere).center(tile, visit.surface.tilesPerEdge)
			local side = center:Cross(Vector3.new(0.3, 0.2, 0.9)).Unit
			return tile, (center + side * (6 / visit.surface.radius)).Unit
		end
	end
	error("planète pleine")
end

suite:test("une planète terminée produit selon la rareté et le niveau de ses arbres", function()
	local sim = reborn()
	local data = sim.data
	local function rate(kind: string, level: number): number
		local tree = { id = 1, tile = 1, kind = kind, birth = data.clock - Economy.growthFor(level) - 0.01 }
		return Economy.resourceRate(data, 1, { tree })
	end
	check(Economy.resourceRate(data, 1, {}) == 0, "production sans arbre")
	local previous = 0
	for _, kind in LootConfig.Rarities do
		check(rate(kind, 1) > previous, `rareté {kind}`)
		previous = rate(kind, 1)
	end
	check(rate("basic", 20) > rate("basic", 1), "le niveau ne compte pas")
	local past = data.history[1]
	local low = Economy.resourceRate(data, 1, past.trees) * 100
	Helpers.run(sim, 100)
	local high = Economy.resourceRate(data, 1, past.trees) * 100
	check(past.waiting >= low - 0.01 and past.waiting <= high + 0.01, `{past.waiting} entre {low} et {high}`)
	check((data.resources.humus or 0) == 0, "ramassée sans y aller")
	return string.format("%.1f Humus par minute avec 2 arbres", past.waiting * 0.6)
end)

suite:test("la ressource attend en sacs, sans plafond", function()
	local sim = reborn()
	local past = sim.data.history[1]
	past.waiting = 5000
	check(sim:enterVisit(1), "visite refusée")
	local visit = sim.visit :: SimCore.Visit
	check(visit.pileCount == GameConfig.Resource.MaxPiles, `{visit.pileCount} sacs`)
	check(inPiles(sim) == 5000, `{inPiles(sim)} dans les sacs`)
	Helpers.run(sim, 60)
	check(visit.pileCount == GameConfig.Resource.MaxPiles, "trop de sacs")
	check(inPiles(sim) == math.floor(past.waiting + 1e-6), "ressource hors des sacs")
	check(sim:leaveVisit() and sim.visit == nil, "retour impossible")
	check(past.waiting >= 5000, "ressource perdue en partant")
	check(sim:enterVisit(2) == false, "visite d'une planète non terminée")
	return nil
end)

suite:test("marcher sur un sac le ramasse, sans rien créer ni perdre", function()
	local sim = reborn()
	local data = sim.data
	local past = data.history[1]
	past.waiting = 30
	sim:enterVisit(1)
	local visit = sim.visit :: SimCore.Visit
	local before = past.waiting
	for _ = 1, 60 do
		local pile = select(2, next(visit.piles))
		if not pile then
			break
		end
		sim:step(0.1, pile.up)
	end
	local gathered = data.resources.humus or 0
	check(gathered >= 30, `{gathered} ramassé`)
	local produced = gathered + past.waiting - before
	local expected = Economy.resourceRate(data, 1, past.trees) * 6
	check(produced >= 0 and produced <= expected + 0.01, `{produced} créé pour {expected}`)
	check(inPiles(sim) <= past.waiting + 1e-6, "sacs en trop")
	return nil
end)

suite:test("les ramasseurs suivent le joueur, les autres restent au travail", function()
	local sim = reborn()
	local data = sim.data
	for _, species in { "collector_common", "placer_common", "recycler_common" } do
		local key = PlayerData.animalKey(species, 0)
		data.animals[key] = 1
		check(sim:equip(key), species)
	end
	check(#sim.workers == 3, "animaux au départ")
	data.history[1].waiting = 8
	sim:enterVisit(1)
	local visit = sim.visit :: SimCore.Visit
	check(#visit.workers == 1 and visit.workers[1].role == "collector", "ramasseur absent")
	check(#sim.workers == 2, "animaux restés")
	for _, worker in sim.workers do
		check(worker.role ~= "collector", "ramasseur aux deux endroits")
	end
	check(#sim:animalsState() == 1, "animaux affichés")
	Helpers.run(sim, 90)
	local gathered = data.resources.humus or 0
	check(gathered > 0, "le ramasseur ne ramasse rien")
	sim:leaveVisit()
	check(#sim.workers == 3 and #sim:animalsState() == 3, "retour des animaux")
	return `{gathered} ramassé par un animal commun en 90 s`
end)

suite:test("on plante et on enlève des arbres sur une planète terminée, sans machines", function()
	local sim = reborn()
	local data = sim.data
	local past = data.history[1]
	local current = #data.trees
	data.seeds = { rare = 2 }
	data.coins = 1e6
	sim:enterVisit(1)
	local tile, stand = visitSpot(sim)
	sim:leaveVisit()
	check(sim:pickUpMachine(data.machines[1].id), "composteur repris")
	sim:enterVisit(1)
	check(sim:placeMachine(data.machines[1].id, tile, stand) == false, "machine posée")
	check(sim:pickUpMachine(data.machines[1].id) == false, "machine reprise")
	check(sim:plantSeed("rare", tile, stand), "plantation")
	check(#past.trees == 3 and #data.trees == current, "mauvaise planète")
	check(data.seeds.rare == 1, "graine non consommée")
	local other, from = visitSpot(sim)
	check(sim:plantSeed("simple", other, from) == false, "graine absente")
	local planted = past.trees[3]
	check(sim:removeTree(planted.id), "retrait")
	check(#data.storedTrees == 1 and data.storedTrees[1].planet == 1, "arbre mal rangé")
	check(sim:plantStored(planted.id, other, from), "replantation")
	local basic = past.trees[1]
	check(basic.kind == "basic" and sim:removeTree(basic.id), "retrait de l'arbre basique")
	check(#data.storedTrees == 0 and #past.trees == 2, "arbre basique gardé")
	check(sim:rebirth() == false, "renaissance pendant la visite")
	return nil
end)

suite:test("les graines de la planète terminée ne tombent que sur place", function()
	local chance = LootConfig.Drop.Chance
	local ok, problem = pcall(function()
		LootConfig.Drop.Chance = 1
		local sim = reborn()
		-- Graines tombées des arbres de la planète terminée (et pas de la planète en cours).
		local function earthSeeds(): number
			local total = 0
			for _, event in sim:drain() do
				if event.type == "seed" and event.visit then
					total += 1
				end
			end
			return total
		end
		Helpers.run(sim, 30)
		check(earthSeeds() == 0, "graine tombée en notre absence")
		sim:enterVisit(1)
		Helpers.run(sim, 30)
		check(earthSeeds() > 0, "aucune graine sur place")
		check(next(sim.leaves) == nil or sim.data.planet == 2, "feuilles ailleurs")
	end)
	LootConfig.Drop.Chance = chance
	check(ok, tostring(problem))
	return nil
end)

suite:test("la planète en cours continue de produire pendant la visite", function()
	local sim = reborn()
	local leaves = sim.leafCount
	local creatures = sim.creatureCount
	sim:enterVisit(1)
	Helpers.run(sim, 30)
	check(sim.creatureCount == creatures, "les créatures disparaissent")
	check(sim.leafCount > leaves, "les feuilles ne tombent plus")
	return nil
end)

suite:test("hors ligne, la ressource arrive à 50 % pendant 4 h au plus", function()
	local sim = reborn()
	local data = sim.data
	local past = data.history[1]
	local counted = GameConfig.Offline.MaxSeconds * GameConfig.Offline.Efficiency
	local low = Economy.resourceRate(data, 1, past.trees) * counted
	local summary = sim:absent(10 * 3600)
	local high = Economy.resourceRate(data, 1, past.trees) * counted
	check(past.waiting > low and past.waiting < high, `{past.waiting} entre {low} et {high}`)
	check(summary.resources.humus == math.floor(past.waiting), "bilan")
	return `{summary.resources.humus} Humus au retour avec 2 arbres`
end)

suite:test("une sauvegarde de la phase 3 reçoit la ressource sans rien perdre", function()
	local old = HttpService:JSONDecode(HttpService:JSONEncode(reborn().data)) :: any
	old.version = 2
	old.resources = nil
	old.history[1].waiting = nil
	local trees = #old.history[1].trees
	local sim = PlanetSim.new(old, 1)
	check(sim.data.version == PlayerData.VERSION, "version")
	check(sim.data.history[1].waiting == 0 and next(sim.data.resources) == nil, "ressource inventée")
	check(#sim.data.history[1].trees == trees, "arbres perdus")
	sim.data.resources.humus = 12
	sim.data.history[1].waiting = 3.5
	local again = PlanetSim.new(HttpService:JSONDecode(HttpService:JSONEncode(sim.data)), 1)
	check(again.data.resources.humus == 12 and again.data.history[1].waiting == 3.5, "ressource non gardée")
	return nil
end)

return suite
