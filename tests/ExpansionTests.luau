--!strict
-- Les planètes 3 à 5 : leur réglage, le passage de la Roche au Désert pour une ancienne
-- partie, et les améliorations payées avec les nouvelles ressources.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local PlayerData = require(Shared.Game.PlayerData)
local Resize = require(Shared.Game.Resize)
local SimCore = require(Shared.Game.SimCore)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Planètes 3 à 5")

local function near(value: number, expected: number): boolean
	return math.abs(value - expected) < 1e-6
end

-- Une partie qui a terminé les `count` premières planètes et commence la suivante.
local function after(count: number): PlanetSim.Sim
	local sim = Helpers.newSim()
	for _ = 1, count do
		Helpers.fill(sim, 0)
		assert(sim:rebirth(), "renaissance")
	end
	sim:drain()
	return sim
end

local function translated(key: string): boolean
	return Locale.textFor("fr", key) ~= key and Locale.textFor("en", key) ~= key
end

suite:test("cinq planètes bien réglées, nommées en français et en anglais", function()
	check(#PlanetCatalog.Planets == 5, `{#PlanetCatalog.Planets} planètes`)
	local keys = { "earth", "rock", "desert", "ocean", "lava" }
	local resources: { [string]: boolean } = {}
	local previous = 0
	for index, kind in PlanetCatalog.Planets do
		check(kind.Key == keys[index], `planète {index} : {kind.Key}`)
		check(not resources[kind.Resource], `ressource en double : {kind.Resource}`)
		resources[kind.Resource] = true
		local count = CubeSphere.tileCount(kind.TilesPerEdge)
		check(count <= 2000, `{kind.Key} : {count} tuiles`)
		check(kind.LeavesPerBlock >= previous, `{kind.Key} coûte moins que la précédente`)
		if index >= 3 then
			check(kind.LeavesPerBlock > previous, `{kind.Key} ne coûte pas plus`)
		end
		previous = kind.LeavesPerBlock
		-- Le départ, l'arbre, la machine et le portail sont sur des tuiles posées différentes.
		local start: { [number]: boolean } = {}
		for _, tile in Resize.startTiles(index) do
			start[tile] = true
		end
		local used: { [number]: boolean } = {}
		for _, ref in { kind.Spawn, kind.Tree, kind.Composter, kind.Portal } do
			local tile = CubeSphere.refId(ref, kind.TilesPerEdge)
			check(start[tile] and not used[tile], `{kind.Key} : départ mal rangé`)
			used[tile] = true
		end
		for _, key in { `planet.{kind.Key}`, `resource.{kind.Resource}` } do
			check(translated(key), key)
		end
		for _, machine in { "basic", "composter" } do
			check(translated(`machine.{machine}.{kind.Key}`), `{machine} de {kind.Key}`)
		end
	end
	return nil
end)

suite:test("chaque ressource vend quatre améliorations, traduites, dont sa production", function()
	local seen: { [string]: boolean } = {}
	for _, kind in PlanetCatalog.Planets do
		local count, production = 0, 0
		for _, upgrade in PlanetUpgradeConfig.Upgrades do
			if upgrade.Resource == kind.Resource then
				count += 1
				production += if upgrade.Effect == "resource" then 1 else 0
				check(not seen[upgrade.Key], `clé en double : {upgrade.Key}`)
				seen[upgrade.Key] = true
				check(translated(`upgrade.{upgrade.Key}`), upgrade.Key)
				check(translated(`upgrade.{upgrade.Key}.desc`), `{upgrade.Key}.desc`)
			end
		end
		check(count == 4 and production == 1, `{kind.Resource} : {count} améliorations`)
	end
	return nil
end)

suite:test("de la Terre à la Lave, puis « bientôt disponible »", function()
	local sim = after(4)
	local data = sim.data
	check(data.planet == 5 and sim:kind().Key == "lava", `planète {data.planet}`)
	check(#data.history == 4 and data.rebirths == 4 and data.crystals == 4, "renaissances")
	check(#data.trees == 1 and data.trees[1].kind == "basic", "arbre de départ")
	Helpers.fill(sim, 0)
	sim:step(0.1, nil)
	check(data.relicGifts["5"], "relique de la Lave")
	sim:drain()
	check(not sim:rebirth(), "renaissance sans planète suivante")
	check(data.planet == 5, "planète changée")
	for index = 1, 4 do
		check(data.history[index].planet == index, "ordre des planètes")
		check(sim:enterVisit(index), `retour sur la planète {index}`)
		sim:leaveVisit()
	end
	return nil
end)

suite:test("une Roche déjà à 100 % mène au Désert sans rien perdre", function()
	local sim = after(1)
	local data = sim.data
	data.seeds["2:epic"] = 2
	data.seeds["2:golden"] = 3
	data.animals["collector_epic:1"] = 1
	data.skills.boots = 2
	data.xp = 5000
	data.upgrades.humusCoins = 4
	data.resources.humus = 1234
	table.insert(data.storedTrees, { id = 900, kind = "rare", planet = 2, growth = 300 })
	check(Helpers.plantSeed(sim, "golden"), "plantation sur la Roche")
	Helpers.fill(sim, 0)
	sim:step(0.1, nil) -- la relique de la Roche est donnée à 100 %
	sim:drain()
	check(data.planet == 2 and data.relicGifts["2"], "Roche terminée")

	local saved = HttpService:JSONDecode(HttpService:JSONEncode(data)) :: any
	local again = PlanetSim.new(saved, 1)
	local loaded = again.data
	check(again:isComplete() and loaded.planet == 2, "la Roche n'est plus terminée")
	local before = HttpService:JSONDecode(HttpService:JSONEncode(loaded)) :: any
	check(again:rebirth(), "renaissance refusée")
	check(loaded.planet == 3 and again:kind().Key == "desert", "pas au Désert")
	check(#loaded.history == 2, "histoire")
	check(#loaded.history[1].trees == #before.history[1].trees, "arbres de la Terre")
	check(#loaded.history[2].trees == #before.trees, "arbres de la Roche")
	check(loaded.xp == before.xp and loaded.skills.boots == 2, "niveau et compétences")
	check(loaded.upgrades.humusCoins == 4 and loaded.resources.humus >= 1234, "améliorations et ressources")
	check(loaded.animals["collector_epic:1"] == 1, "animaux")
	check(loaded.seeds["2:golden"] == before.seeds["2:golden"], "graines")
	check(#loaded.storedTrees == #before.storedTrees, "inventaire d'arbres")
	for key, level in before.relics do
		check(loaded.relics[key] == level, `relique {key}`)
	end
	-- Le Quartz commence à pousser sur la Roche quittée.
	again:step(60, nil)
	check(loaded.history[2].waiting > 0, "pas de Quartz")
	check(PlanetUpgrades.unlocked(loaded, "quartz"), "Quartz fermé")
	check(not PlanetUpgrades.unlocked(loaded, "amber"), "Ambre ouvert trop tôt")
	return nil
end)

suite:test("un bloc coûte plus de feuilles sur les nouvelles planètes", function()
	local lines = {}
	for count = 0, 4 do
		local sim = after(count)
		local cost = sim:kind().LeavesPerBlock
		sim.data.compost = cost * 10 + cost - 1
		check(SimCore.makeBlocks(sim) == 10, `{sim:kind().Key} : blocs`)
		check(sim.data.compost == cost - 1, "feuilles restantes")
		table.insert(lines, `{Locale.textFor("fr", `planet.{sim:kind().Key}`)} {cost}`)
	end
	return table.concat(lines, ", ")
end)

suite:test("les nouvelles améliorations ont leur effet au niveau maximal", function()
	local sim = after(1)
	local data = sim.data
	local function measure(): { [string]: number }
		return {
			recycle = Economy.recycleFactor(data),
			build = Economy.buildFactor(data),
			pickup = Economy.pickupFactor(data),
			bag = Economy.bagCapacity(data),
			walk = Economy.walkFactor(data),
			growth = Economy.growthSpeed(data),
			offline = Economy.offlineEfficiency(data),
			coins = Economy.income(data),
			animal = Economy.animalPower(data, "collector_epic:0"),
		}
	end
	local base = measure()
	local function maxed(key: string): { [string]: number }
		table.clear(data.upgrades)
		data.upgrades[key] = PlanetUpgradeConfig.MaxLevel
		return measure()
	end
	check(near(maxed("quartzRecycle").recycle, base.recycle * 1.5), "recyclage")
	check(near(maxed("quartzBuild").build, base.build * 1.5), "pose")
	check(math.abs(maxed("quartzBag").bag - base.bag * 1.5) <= 1, "sac")
	local pickup = maxed("amberPickup")
	check(near(pickup.pickup, 1.5) and near(pickup.animal, base.animal * 1.5), "ramassage")
	check(near(maxed("pearlOffline").offline, 0.7), "hors ligne")
	check(near(maxed("pearlGrowth").growth, 1.5), "pousse")
	check(near(maxed("pearlWalk").walk, base.walk * 1.1), "marche")
	check(near(maxed("obsidianCoins").coins, base.coins * 1.5), "pièces")
	check(near(maxed("obsidianRecycle").recycle, base.recycle * 1.5), "Fournaise")
	check(near(maxed("obsidianBuild").build, base.build * 1.5), "Marteau")
	-- Les améliorations d'un même effet s'additionnent.
	maxed("quartzRecycle")
	data.upgrades.obsidianRecycle = PlanetUpgradeConfig.MaxLevel
	check(near(Economy.recycleFactor(data), base.recycle * 2), "addition")

	table.clear(data.upgrades)
	local xp = data.xp
	data.upgrades.amberXp = PlanetUpgradeConfig.MaxLevel
	Skills.addXp(data, 100)
	check(near(data.xp - xp, 150), "XP")
	data.upgrades.amberBlocks = PlanetUpgradeConfig.MaxLevel
	local bonus = Skills.bonusBlocks(data, 1000, Random.new(1))
	check(bonus >= 100 and bonus <= 101, `blocs en bonus : {bonus}`)

	-- Chaque ressource n'augmente que sa production.
	table.clear(data.upgrades)
	local trees = data.history[1].trees
	for planet, kind in PlanetCatalog.Planets do
		local rate = Economy.resourceRate(data, planet, trees)
		data.upgrades[`{kind.Resource}Resource`] = PlanetUpgradeConfig.MaxLevel
		check(near(Economy.resourceRate(data, planet, trees), rate * 1.5), kind.Resource)
		local other = PlanetCatalog.Planets[planet % #PlanetCatalog.Planets + 1]
		local unchanged = Economy.resourceRate(data, planet % #PlanetCatalog.Planets + 1, trees)
		check(near(unchanged, rate), `{other.Resource} modifié`)
		table.clear(data.upgrades)
	end
	return nil
end)

suite:test("la pousse plus rapide et les gains hors ligne s'appliquent en jeu", function()
	local plain, boosted = after(1), after(1)
	boosted.data.upgrades.pearlGrowth = PlanetUpgradeConfig.MaxLevel
	boosted.data.upgrades.pearlOffline = PlanetUpgradeConfig.MaxLevel
	local clock = boosted.data.clock
	boosted:step(10, nil)
	check(near(boosted.data.clock - clock, 15), "horloge des arbres en jeu")
	clock = boosted.data.clock
	local summary = boosted:absent(1000)
	check(near(boosted.data.clock - clock, 1500), "horloge des arbres hors ligne")
	check(near(summary.efficiency, 0.7), "part gardée")
	check(plain:absent(1000).efficiency == 0.5, "sans amélioration")
	check(summary.seconds == 1000, "durée affichée")
	return nil
end)

suite:test("rien n'est vendu avant d'avoir terminé la planète de la ressource", function()
	for count = 1, 4 do
		local sim = after(count)
		for index, kind in PlanetCatalog.Planets do
			sim.data.resources[kind.Resource] = 1000
			check(PlanetUpgrades.unlocked(sim.data, kind.Resource) == (index <= count), `{kind.Resource} après {count}`)
		end
		check(sim:buyUpgrade("pearlWalk") == (count >= 4), "achat de Perle")
	end
	return nil
end)

suite:test("les nouvelles planètes sont sauvegardées et reprises", function()
	local sim = after(3)
	sim.data.blocks = 12
	sim.data.resources.amber = 321
	local saved = HttpService:JSONDecode(HttpService:JSONEncode(sim.data)) :: any
	check(saved.version == PlayerData.VERSION, "version")
	local again = PlanetSim.new(saved, 1)
	check(again.data.planet == 4 and again.data.blocks == 12, "planète en cours")
	check(again.data.resources.amber == 321 and #again.data.history == 3, "ressources ou histoire")
	check(again.surface.placedCount == sim.surface.placedCount, "tuiles")
	return nil
end)

return suite
