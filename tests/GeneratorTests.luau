--!strict
-- Les planètes générées : toujours les mêmes pour un numéro, enchaînées sans fin, leur atout,
-- la Poussière d'étoile, les six socles et les pages de l'observatoire.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GeneratedPlanetConfig = require(Shared.Config.GeneratedPlanetConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local RelicConfig = require(Shared.Config.RelicConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetGenerator = require(Shared.Planet.PlanetGenerator)
local Economy = require(Shared.Game.Economy)
local Observatory = require(Shared.Game.Observatory)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local Relics = require(Shared.Game.Relics)
local TreeRules = require(Shared.Game.TreeRules)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Planètes générées")

local FIRST = GeneratedPlanetConfig.First

local function near(value: number, expected: number): boolean
	return math.abs(value - expected) < 1e-6
end

-- Une partie qui a terminé les `count` premières planètes et commence la suivante.
local function after(count: number): PlanetSim.Sim
	local sim = Helpers.newSim()
	for _ = 1, count do
		Helpers.fill(sim, 0)
		assert(sim:rebirth(), "renaissance")
		task.wait()
	end
	sim:drain()
	return sim
end

local function translated(key: string): boolean
	return Locale.textFor("fr", key) ~= key and Locale.textFor("en", key) ~= key
end

-- Une planète générée avec cet atout, et une sans.
local function planetsFor(perk: string): (number, number)
	local with, without = nil :: number?, nil :: number?
	for index = FIRST, PlanetCatalog.Count do
		if PlanetCatalog.get(index).Perk == perk then
			with = with or index
		else
			without = without or index
		end
	end
	return assert(with, `aucune planète avec {perk}`), assert(without, "toutes ont cet atout")
end

suite:test("un numéro donne toujours la même planète", function()
	local names: { [string]: boolean } = {}
	for index = FIRST, PlanetCatalog.Count do
		local first, again = PlanetGenerator.traits(index), PlanetGenerator.traits(index)
		check(first.name == again.name and first.perk == again.perk, `planète {index} : {first.name}`)
		check(first.look.Tree == again.look.Tree and first.look.Machine == again.look.Machine, "formes")
		check(first.colors.TileLight == again.colors.TileLight and first.colors.Leaf == again.colors.Leaf, "couleurs")
		local kind = PlanetCatalog.get(index)
		check(kind.Name == first.name and PlanetCatalog.get(index) == kind, "catalogue")
		check(kind.Perk == GeneratedPlanetConfig.Perks[index - FIRST + 1], "un atout différent par planète")
		check(not names[first.name], `nom en double : {first.name}`)
		names[first.name] = true
	end
	check(PlanetCatalog.get(0) == nil and PlanetCatalog.get(6.5) == nil, "numéro impossible accepté")
	return `6 : {PlanetCatalog.get(6).Name}, 7 : {PlanetCatalog.get(7).Name}, 8 : {PlanetCatalog.get(8).Name}`
end)

suite:test("chaque planète générée est complète et différente de la précédente", function()
	local previousCost = PlanetCatalog.get(5).LeavesPerBlock
	local previousColor: Color3? = nil
	local seen: { [string]: boolean } = {}
	for index = FIRST, PlanetCatalog.Count do
		local kind = PlanetCatalog.get(index)
		check(kind.Key == "generated" and kind.Resource == "stardust", `planète {index}`)
		check(CubeSphere.tileCount(kind.TilesPerEdge) <= 2000, "trop de tuiles")
		check(string.sub(kind.Name :: string, -#tostring(index)) == tostring(index), `nom sans numéro : {kind.Name}`)
		check(table.find(GeneratedPlanetConfig.Perks, kind.Perk :: string), "atout inconnu")
		check(table.find(GeneratedPlanetConfig.Trees, kind.Look.Tree), "arbres")
		check(table.find(GeneratedPlanetConfig.Grounds, kind.Look.Ground), "sol")
		check(table.find(GeneratedPlanetConfig.Machines, kind.Look.Machine), "machine")
		check(table.find(GeneratedPlanetConfig.Airs, kind.Look.Air), "particules")
		check(kind.LeavesPerBlock >= previousCost, `planète {index} moins chère`)
		check(kind.Colors.TileLight ~= previousColor, `planète {index} : même sol que la précédente`)
		previousCost, previousColor = kind.LeavesPerBlock, kind.Colors.TileLight
		for _, value in { kind.Perk :: string, kind.Look.Tree } do
			seen[value] = true
		end
		check(translated(`perk.{kind.Perk}`), "atout non traduit")
		check(Locale.planetName(index) == kind.Name, "nom affiché")
	end
	for _, perk in GeneratedPlanetConfig.Perks do
		check(seen[perk], `atout jamais tiré : {perk}`)
	end
	check(seen.cosmic, "style cosmique jamais tiré")
	check(translated("machine.basic.generated") and translated("resource.stardust"), "textes")
	return nil
end)

suite:test("la durée visée monte de 85 min à 2 h, puis ne bouge plus", function()
	check(PlanetGenerator.minutes(6) == 85 and PlanetGenerator.minutes(7) == 90, "montée")
	check(PlanetGenerator.minutes(13) == 120 and PlanetGenerator.minutes(40) == 120, "plafond")
	local lines = {}
	for _, index in { 6, 9, 13, 20 } do
		table.insert(lines, `planète {index} : {PlanetCatalog.get(index).LeavesPerBlock}`)
	end
	return "feuilles par bloc, " .. table.concat(lines, ", ")
end)

suite:test("une Lave déjà à 100 % mène à la planète 6 sans rien perdre", function()
	local sim = after(4)
	local data = sim.data
	data.skills.boots = 3
	data.upgrades.pearlWalk = 2
	data.resources.pearl = 777
	data.seeds["5:golden"] = 2
	data.animals["placer_epic:1"] = 1
	Helpers.fill(sim, 0)
	sim:step(0.1, nil)
	data.relics.coins = data.relics.coins or 1
	check(sim:placeRelic(2, "coins"), "relique posée")
	sim:drain()

	local saved = HttpService:JSONDecode(HttpService:JSONEncode(data)) :: any
	local again = PlanetSim.new(saved, 1)
	local loaded = again.data
	check(loaded.planet == 5 and again:isComplete(), "la Lave n'est plus terminée")
	local before = HttpService:JSONDecode(HttpService:JSONEncode(loaded)) :: any
	check(again:rebirth(), "renaissance refusée")
	check(loaded.planet == 6 and #loaded.history == 5 and #loaded.tiles > 0, "pas sur la planète 6")
	check(loaded.skills.boots == 3 and loaded.upgrades.pearlWalk == 2, "compétences ou améliorations")
	check(loaded.resources.pearl >= 777 and loaded.seeds["5:golden"] == 2, "ressources ou graines")
	check(loaded.animals["placer_epic:1"] == 1 and loaded.pedestals["2"] == "coins", "animaux ou socles")
	check(#loaded.history[5].trees == #before.trees, "arbres de la Lave")
	local arrivals = 0
	for _, event in again:drain() do
		arrivals += if event.type == "arrival" and event.planet == 6 then 1 else 0
	end
	check(arrivals == 1, "atout non annoncé")
	return nil
end)

suite:test("les planètes s'enchaînent jusqu'à la dixième et produisent la Poussière d'étoile", function()
	local sim = after(9)
	local data = sim.data
	check(data.planet == 10 and #data.history == 9, `planète {data.planet}`)
	check(sim:kind().Name == PlanetCatalog.get(10).Name, "planète en cours")
	check((data.resources.stardust or 0) == 0, "Poussière avant d'avoir produit")
	sim:step(60, nil)
	local stardust = 0
	for _, past in data.history do
		if past.planet >= FIRST then
			stardust += past.waiting
		end
	end
	check(stardust > 0 and PlanetUpgrades.unlocked(data, "stardust"), "pas de Poussière")
	check(sim:enterVisit(7), "retour sur la planète 7")
	sim:step(1, nil)
	sim:leaveVisit()
	local saved = HttpService:JSONDecode(HttpService:JSONEncode(data)) :: any
	local again = PlanetSim.new(saved, 1)
	check(again.data.planet == 10 and #again.data.history == 9, "reprise")
	check(again.surface.placedCount == sim.surface.placedCount, "tuiles")
	return `{#HttpService:JSONEncode(data)} caractères sauvegardés après 9 planètes`
end)

suite:test("chaque atout ne vaut que sur sa planète", function()
	local sim = after(5)
	local data = sim.data
	local boost = 1 + GeneratedPlanetConfig.PerkBonus
	local effects: { [string]: (number) -> number } = {
		coins = function(planet)
			data.planet = planet
			return Economy.coinFactor(data)
		end,
		recycle = function(planet)
			data.planet = planet
			return Economy.recycleFactor(data)
		end,
		build = function(planet)
			data.planet = planet
			return Economy.buildFactor(data)
		end,
		resource = function(planet)
			return Economy.resourceRate(data, planet, data.history[1].trees)
		end,
	}
	for perk, measure in effects do
		local with, without = planetsFor(perk)
		check(near(measure(with), measure(without) * boost), perk)
	end
	-- Graines : avec une chance proche de 1 sur 1,25, l'atout les fait toutes tomber.
	local with, without = planetsFor("seeds")
	local chance = LootConfig.Drop.Chance
	local ok, problem = pcall(function()
		LootConfig.Drop.Chance = 1 / boost + 1e-9
		local function drops(planet: number): number
			local before = 0
			for _, count in data.seeds do
				before += count
			end
			for _ = 1, 200 do
				TreeRules.rollSeed(sim, data.trees[1], planet)
			end
			local total = 0
			for _, count in data.seeds do
				total += count
			end
			return total - before
		end
		check(drops(with) == 200, "graines avec l'atout")
		check(drops(without) < 200, "graines sans l'atout")
	end)
	LootConfig.Drop.Chance = chance
	check(ok, tostring(problem))
	return nil
end)

suite:test("la Poussière d'étoile achète sans fin, de plus en plus cher", function()
	local early = after(5)
	early.data.resources.stardust = 1e6
	check(not early:buyUpgrade("stardustCoins"), "vendu avant d'avoir terminé la planète 6")
	local sim = after(6)
	local data = sim.data
	data.resources.stardust = 1e12
	local income = Economy.coinFactor(data)
	local previous = 0
	for level = 1, 40 do
		local price = PlanetUpgrades.price(data, "stardustCoins") :: number
		check(price > previous, `prix du niveau {level}`)
		previous = price
		check(sim:buyUpgrade("stardustCoins"), `niveau {level}`)
	end
	check(data.upgrades.stardustCoins == 40 and PlanetUpgrades.price(data, "stardustCoins") ~= nil, "plafond")
	check(near(Economy.coinFactor(data), income * 1.8), "+2 % par niveau")
	check(PlanetUpgrades.price(data, "humusCoins") == PlanetUpgradeConfig.Price, "prix des autres changés")
	check(PlanetUpgrades.price(data, "inconnue") == nil, "amélioration inconnue")
	return `niveau 1 : {PlanetUpgradeConfig.Price}, niveau 40 : {previous}`
end)

suite:test("six socles au plus, un par relique", function()
	check(RelicConfig.Pedestals == 6, "nombre de socles")
	local sim = after(9)
	local data = sim.data
	for planet = 1, 9 do
		check(Relics.hasPedestal(data, planet) == (planet <= 6), `socle {planet}`)
	end
	data.relics.xp = 1
	check(sim:placeRelic(6, "xp"), "socle 6")
	check(not sim:placeRelic(7, "xp"), "socle 7")
	check(data.pedestals["6"] == "xp", "relique déplacée")
	local places = {}
	for planet = 1, 6 do
		local place = Observatory.pedestalOffset(planet)
		check(place.Z < 0 and place.Magnitude < 32, `socle {planet} hors de la plateforme`)
		for _, other in places do
			check((place - other).Magnitude > 7, "socles trop proches")
		end
		table.insert(places, place)
	end
	return nil
end)

suite:test("le ciel montre cinq planètes par page, en partant de la plus récente", function()
	local history = {}
	for planet = 1, 11 do
		table.insert(history, { planet = planet })
	end
	local entries = Observatory.entries(12, history)
	local function describe(page: number): string
		local parts = {}
		for _, entry in Observatory.page(entries, page) do
			table.insert(parts, tostring(entry.planet))
		end
		return table.concat(parts, " ")
	end
	check(Observatory.pageCount(#entries) == 3, "nombre de pages")
	check(describe(1) == "8 9 10 11 12", describe(1))
	check(describe(2) == "3 4 5 6 7", describe(2))
	check(describe(3) == "1 2", describe(3))
	check(Observatory.pageCount(0) == 1 and Observatory.pageCount(5) == 1, "une seule page")
	check(#Observatory.page({}, 1) == 0, "ciel vide")
	check(translated("observatory.pages") and translated("observatory.page.one"), "textes")
	return nil
end)

return suite
