--!strict
-- Œufs, chances, garantie, joueur sans tirage au sort, fusion et travail des animaux.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local LootConfig = require(Shared.Config.LootConfig)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local Policy = require(ServerScriptService.Server.Policy)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Œufs et animaux")

-- Le tableau du cahier des charges (PROMPT.md, « Œufs et graines »).
local EXPECTED: { [string]: { { [string]: number } | string } } = {
	simple = { { common = 70, rare = 22, epic = 7, legendary = 1 }, "rare" },
	golden = { { common = 40, rare = 40, epic = 16, legendary = 3.5, mythic = 0.5 }, "epic" },
	crystal = { { rare = 50, epic = 33, legendary = 14, mythic = 2.7, celestial = 0.3 }, "legendary" },
	stellar = { { epic = 55, legendary = 33, mythic = 10, celestial = 2 }, "mythic" },
}

local function total(outcomes: { Loot.Outcome }): number
	local sum = 0
	for _, outcome in outcomes do
		sum += outcome.chance
	end
	return sum
end

local function rarityOf(species: string): string
	local _, rarity = Loot.parseSpecies(species)
	return rarity :: string
end

local function hatched(sim: PlanetSim.Sim): { any }
	local list = {}
	for _, event in sim:drain() do
		if event.type == "hatched" then
			table.insert(list, event)
		end
	end
	return list
end

suite:test("les chances sont celles du cahier des charges et font 100 %", function()
	check(#LootConfig.Tiers == 4 and #LootConfig.Rarities == 6, "types ou raretés manquants")
	local lines = {}
	for _, tier in LootConfig.Tiers do
		local expected = EXPECTED[tier.Key]
		local odds = expected[1] :: { [string]: number }
		check(tier.Guarantee == expected[2], `garantie de {tier.Key}`)
		for _, rarity in LootConfig.Rarities do
			check(tier.Odds[rarity] == odds[rarity], `{tier.Key} {rarity} : {tier.Odds[rarity]}`)
		end
		for _, guaranteed in { false, true } do
			check(math.abs(total(Loot.rarityOutcomes(tier.Key, guaranteed)) - 100) < 1e-6, `{tier.Key} : graines`)
			for _, first in { false, true } do
				local outcomes = Loot.eggOutcomes(tier.Key, guaranteed, first)
				check(math.abs(total(outcomes) - 100) < 1e-6, `{tier.Key} : total des espèces`)
				for _, outcome in outcomes do
					check(not first or string.find(outcome.key, "^collector_"), "premier œuf : un autre rôle")
					check(
						not first or Loot.rank(outcome.rarity) >= Loot.rank(LootConfig.FirstEggMinimum),
						"premier œuf : rareté trop basse"
					)
					check(
						not guaranteed or Loot.rank(outcome.rarity) >= Loot.rank(tier.Guarantee),
						"œuf garanti : rareté trop basse"
					)
				end
			end
		end
		check(tier.EggPrice > 0 and tier.SeedPrice > 0, "prix")
		table.insert(lines, `{tier.Key} {tier.EggPrice}`)
	end
	for index = 2, #LootConfig.Tiers do
		check(LootConfig.Tiers[index].EggPrice > LootConfig.Tiers[index - 1].EggPrice, "prix des œufs non croissants")
		check(LootConfig.Tiers[index].SeedPrice > LootConfig.Tiers[index - 1].SeedPrice, "prix des graines")
	end
	return table.concat(lines, ", ")
end)

suite:test("les chances affichées sont assez précises", function()
	check(Loot.formatChance(70) == "70", Loot.formatChance(70))
	check(Loot.formatChance(70 / 3, true) == "23,3333", Loot.formatChance(70 / 3, true))
	check(Loot.formatChance(0.1) == "0.1", Loot.formatChance(0.1))
	check(Loot.formatChance(3.5 / 3) == "1.1667", Loot.formatChance(3.5 / 3))
	check(Loot.formatChance(0.0001234567) == "0.00012346", Loot.formatChance(0.0001234567))
	return nil
end)

suite:test("les tirages suivent les chances annoncées", function()
	local random = Random.new(7)
	local draws = 200000
	local outcomes = Loot.eggOutcomes("golden")
	local counts: { [string]: number } = {}
	for index = 1, draws do
		local key = Loot.pick(outcomes, random).key
		counts[key] = (counts[key] or 0) + 1
		if index % 50000 == 0 then
			task.wait()
		end
	end
	for _, outcome in outcomes do
		local measured = (counts[outcome.key] or 0) / draws * 100
		local margin = 5 * math.sqrt(outcome.chance * (100 - outcome.chance) / draws)
		check(math.abs(measured - outcome.chance) <= margin, `{outcome.key} : {measured} au lieu de {outcome.chance}`)
	end
	return `{draws} tirages`
end)

suite:test("le tout premier œuf donne un ramasseur au moins Rare, puis tous les rôles", function()
	local roles: { [string]: boolean } = {}
	local common = 0
	for seed = 1, 150 do
		local sim = Helpers.newSim(seed)
		sim.data.coins = 1e9
		sim.data.bestPlanet = #LootConfig.Tiers -- tous les types ouverts
		sim:drain()
		check(sim:buyEgg(LootConfig.Tiers[1 + seed % 4].Key), "achat refusé")
		local species = hatched(sim)[1].species
		check(string.find(species, "^collector_"), "premier œuf sans ramasseur")
		local _, rarity = Loot.parseSpecies(species)
		check(Loot.rank(rarity :: string) >= Loot.rank("rare"), `premier œuf : {species}`)
		check(#sim.data.active == 1, "le premier animal ne travaille pas")
		check(sim:buyEgg("simple"), "achat refusé")
		local role, second = Loot.parseSpecies(hatched(sim)[1].species)
		roles[role :: string] = true
		common += if second == "common" then 1 else 0
	end
	check(roles.collector and roles.placer and not roles.recycler, "rôles après le premier œuf")
	check(common > 0, "la garantie du premier œuf continue après lui")
	return nil
end)

suite:test("le 20e œuf de chaque type est garanti", function()
	local below = 0
	for _, tier in LootConfig.Tiers do
		for seed = 1, 25 do
			local sim = Helpers.newSim(seed)
			sim.data.coins = 1e12
			sim.data.bestPlanet = #LootConfig.Tiers -- tous les types ouverts
			sim:drain()
			for index = 1, 60 do
				check(sim:buyEgg(tier.Key), "achat refusé")
				local event = hatched(sim)[1]
				local rank = Loot.rank(rarityOf(event.species))
				check((index % 20 == 0) == event.guaranteed, `{tier.Key} : œuf {index}`)
				if index % 20 == 0 then
					check(rank >= Loot.rank(tier.Guarantee), `{tier.Key} œuf {index} : {event.species}`)
				elseif rank < Loot.rank(tier.Guarantee) then
					below += 1
				end
			end
		end
		task.wait()
	end
	check(below > 0, "la garantie s'applique à tous les œufs")
	-- Chaque type a son propre compteur.
	local sim = Helpers.newSim(3)
	sim.data.coins = 1e12
	sim.data.bestPlanet = #LootConfig.Tiers
	for _ = 1, 19 do
		sim:buyEgg("golden")
	end
	sim:drain()
	sim:buyEgg("simple")
	check(not hatched(sim)[1].guaranteed, "compteur commun aux types")
	sim:buyEgg("golden")
	check(hatched(sim)[1].guaranteed, "20e œuf doré")
	check(Loot.untilGuaranteed(0) == 20 and Loot.untilGuaranteed(19) == 1 and Loot.untilGuaranteed(20) == 20, "décompte")
	return nil
end)

suite:test("un œuf coûte son prix, sans argent rien ne se passe", function()
	local sim = Helpers.newSim()
	check(not sim:buyEgg("simple"), "œuf gratuit")
	check(sim.data.eggsTotal == 0, "œuf compté")
	sim.data.coins = LootConfig.Tiers[1].EggPrice + 5
	check(sim:buyEgg("simple") and sim.data.coins == 5, "prix")
	check(not sim:buyEgg("inconnu"), "œuf inconnu")
	return nil
end)

suite:test("x5 ouvre 5 œufs payés ensemble, un seul événement avec le plus rare", function()
	local sim = Helpers.newSim(7)
	local price = LootConfig.Tiers[1].EggPrice
	local batch = LootConfig.Batch
	sim.data.coins = price * batch - 1
	check(not sim:buyEgg("simple", batch), "5 œufs sans assez de pièces")
	check(sim.data.eggsTotal == 0 and sim.data.coins == price * batch - 1, "achat partiel")
	check(not sim:buyEgg("simple", 2) and not sim:buyEgg("simple", 0), "nombre d'œufs libre")
	sim:drain()
	sim.data.coins = price * batch
	check(sim:buyEgg("simple", batch), "5 œufs refusés")
	check(sim.data.coins == 0 and sim.data.eggsTotal == batch and sim.data.eggs.simple == batch, "compte")
	local events = hatched(sim)
	check(#events == 1 and events[1].all and #events[1].all == batch, "un événement pour 5 œufs")
	local function rank(species: string): number
		local _, rarity = Loot.parseSpecies(species)
		return Loot.rank(rarity :: string)
	end
	for _, species in events[1].all do
		check(rank(events[1].species) >= rank(species), "le plus rare n'est pas montré")
	end
	-- Le tout premier œuf garde sa rareté minimale, même dans un lot.
	check(rank(events[1].all[1]) >= Loot.rank(LootConfig.FirstEggMinimum), "premier œuf du lot")
	return nil
end)

suite:test("x5 achète 5 graines payées ensemble", function()
	local sim = Helpers.newSim(9)
	local price = LootConfig.Tiers[1].SeedPrice
	local batch = LootConfig.Batch
	sim.data.coins = price * batch - 1
	check(not sim:buySeed("simple", batch), "5 graines sans assez de pièces")
	check((sim.data.seeds.simple or 0) == 0 and sim.data.coins == price * batch - 1, "achat partiel")
	check(not sim:buySeed("simple", 2) and not sim:buySeed("simple", 0), "nombre de graines libre")
	sim.data.coins = price * batch
	check(sim:buySeed("simple", batch), "5 graines refusées")
	check(sim.data.coins == 0 and sim.data.seeds.simple == batch, "compte")
	return nil
end)

suite:test("pas d'œuf suivant avant que le précédent ait éclos", function()
	local sim = Helpers.newSim(8)
	sim.data.coins = 1e9
	check(sim:openEggs("simple"), "premier œuf refusé")
	check(not sim:openEggs("simple") and not sim:openEggs("golden", LootConfig.Batch), "œuf pendant l'éclosion")
	check(sim.data.eggsTotal == 1, "œufs comptés pendant l'éclosion")
	sim:step(LootConfig.HatchSeconds / 2)
	check(not sim:openEggs("simple"), "éclosion trop courte")
	sim:step(LootConfig.HatchSeconds / 2 + 0.01)
	check(sim:openEggs("simple", LootConfig.Batch), "œuf refusé après l'éclosion")
	check(sim.data.eggsTotal == 1 + LootConfig.Batch, "total")
	-- Sans pièces : refusé, et pas de délai pour rien.
	sim.data.coins = 0
	sim:step(LootConfig.HatchSeconds + 0.01)
	check(not sim:openEggs("simple") and sim.eggCooldown == 0, "délai sans achat")
	-- Les graines, elles, s'achètent vite.
	sim.data.coins = 1e9
	check(sim:openEggs("simple"), "œuf")
	check(sim:buySeed("simple") and sim:buySeed("simple"), "graines bloquées par l'œuf")
	return nil
end)

suite:test("un joueur sans tirage au sort achète directement ce qu'il choisit", function()
	local sim = Helpers.newSim()
	sim.restricted = true
	sim.data.coins = 1e12
	sim.data.bestPlanet = #LootConfig.Tiers -- tous les types ouverts
	check(not sim:buyEgg("simple"), "œuf vendu à un joueur concerné")
	check(not sim:buySeed("simple"), "graine au hasard vendue")
	check(sim.data.eggsTotal == 0 and next(sim.data.seeds) == nil, "achat appliqué")
	local previousAnimal, previousSeed = 0, 0
	for _, rarity in LootConfig.Rarities do
		local animal = Economy.directAnimalPrice(rarity) :: number
		local seed = Economy.directSeedPrice(rarity) :: number
		check(animal > previousAnimal and seed > previousSeed, `{rarity} : prix non croissant`)
		previousAnimal, previousSeed = animal, seed
		local before = sim.data.coins
		local species = `placer_{rarity}`
		check(sim:buyAnimal(species), "achat direct refusé")
		check(before - sim.data.coins == animal, "prix direct")
		check(sim.data.animals[`{species}:0`] == 1, "pas l'animal choisi")
		check(sim:buySeed(rarity), "graine directe refusée")
		check(sim.data.seeds[rarity] == 1, "graine absente")
	end
	check(not sim:buyAnimal("planter_common") and not sim:buyAnimal("recycler_common"), "espèce inconnue")
	check(Helpers.plantSeed(sim, "mythic"), "plantation refusée")
	check(sim.data.trees[#sim.data.trees].kind == "mythic", "l'arbre n'a pas la rareté choisie")
	-- Les autres joueurs n'ont pas l'achat direct.
	local free = Helpers.newSim()
	free.data.coins = 1e12
	check(not free:buyAnimal("placer_celestial") and not free:buySeed("celestial"), "achat direct ouvert à tous")
	local lines = {}
	for _, rarity in LootConfig.Rarities do
		table.insert(lines, `{rarity} {Economy.directAnimalPrice(rarity)}`)
	end
	return table.concat(lines, ", ")
end)

suite:test("si Roblox ne répond pas, le joueur est considéré concerné", function()
	check(Policy.restricted(false, "erreur"), "échec ignoré")
	check(Policy.restricted(true, nil), "réponse vide")
	check(Policy.restricted(true, {}), "champ absent")
	check(Policy.restricted(true, { ArePaidRandomItemsRestricted = true }), "joueur concerné")
	check(not Policy.restricted(true, { ArePaidRandomItemsRestricted = false }), "joueur non concerné")
	return nil
end)

suite:test("trois identiques fusionnent, jusqu'à trois étoiles", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.animals["collector_common:0"] = 28
	data.animals["placer_common:0"] = 2
	sim:equip("collector_common:0")
	check(not sim:fuse("placer_common:0"), "fusion à deux")
	for _ = 1, 9 do
		check(sim:fuse("collector_common:0"), "fusion refusée")
	end
	check(data.animals["collector_common:0"] == 1 and data.animals["collector_common:1"] == 9, "première étoile")
	check(data.active[1] == "collector_common:0", "l'actif restant change")
	for _ = 1, 3 do
		check(sim:fuse("collector_common:1"), "deuxième étoile")
	end
	check(sim:fuse("collector_common:2"), "troisième étoile")
	check(data.animals["collector_common:3"] == 1, "pas d'animal à trois étoiles")
	data.animals["collector_common:3"] = 3
	check(not sim:fuse("collector_common:3"), "quatrième étoile")
	-- Les animaux au travail suivent la fusion.
	sim:unequip(1)
	data.animals["collector_rare:0"] = 3
	for _ = 1, 3 do
		check(sim:equip("collector_rare:0"), "mise au travail")
	end
	check(sim:fuse("collector_rare:0"), "fusion d'actifs")
	check(#data.active == 1 and data.active[1] == "collector_rare:1", table.concat(data.active, ","))
	check(#sim.workers == 1, "animaux affichés")
	local rate0 = Economy.animalRate("collector_rare:0")
	check(Economy.animalRate("collector_rare:1") > rate0, "l'étoile n'ajoute rien")
	check(Economy.animalRate("collector_epic:0") > rate0, "la rareté n'ajoute rien")
	return nil
end)

suite:test("trois animaux au travail au maximum", function()
	local sim = Helpers.newSim()
	sim.data.animals["placer_common:0"] = 5
	for _ = 1, AnimalConfig.MaxActive do
		check(sim:equip("placer_common:0"), "mise au travail")
	end
	check(not sim:equip("placer_common:0"), "quatrième animal")
	check(sim:unequip(2) and #sim.data.active == 2, "repos")
	check(not sim:unequip(9), "place vide")
	sim.data.animals["placer_rare:0"] = 1
	check(sim:equip("placer_rare:0"), "place libérée")
	check(not sim:equip("placer_epic:0"), "animal non possédé")
	return nil
end)

suite:test("les animaux ramassent et posent seuls", function()
	local sim = Helpers.newSim()
	local data = sim.data
	for _, species in { "collector_celestial", "placer_celestial" } do
		data.animals[`{species}:0`] = 1
		check(sim:equip(`{species}:0`), "mise au travail")
	end
	local placed = sim.surface.placedCount
	Helpers.run(sim, 180) -- joueur absent de la planète
	check(data.leaves == 0, "le sac du joueur se remplit")
	check(sim.surface.placedCount > placed + 10, `{sim.surface.placedCount - placed} tuiles posées`)
	return `{sim.surface.placedCount - placed} tuiles en 3 min`
end)

suite:test("le ramasseur porte un petit sac et le vide au composteur", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.animals["collector_celestial:0"] = 1
	check(sim:equip("collector_celestial:0"), "mise au travail")
	local worker = sim.workers[1]
	local composter = data.machines[1]
	local most, trips, carried, emptied = 0, 0, 0, 0
	local wasDelivering = false
	for _ = 1, 120 * 10 do
		local hopper = data.hopper
		sim:step(0.1)
		most = math.max(most, worker.load)
		-- Le composteur ne reçoit des feuilles qu'à l'arrivée du ramasseur, à côté de lui.
		if data.hopper > hopper then
			emptied += 1
			local near = SimCore.tileCenter(sim, composter.tile):Dot(worker.up)
			check(near > math.cos(6 / sim.surface.radius), "feuilles vidées loin du composteur")
		end
		if worker.task == "deliver" and not wasDelivering then
			trips += 1
			carried += worker.load
		end
		wasDelivering = worker.task == "deliver"
	end
	check(most <= AnimalConfig.CarryLeaves, `{most} feuilles portées`)
	check(trips >= 3, `{trips} allers-retours`)
	check(emptied >= 3, `{emptied} sacs vidés`)
	-- Un ramasseur qu'on retire vide ce qu'il porte.
	worker.load = 3
	local before = data.hopper
	sim:unequip(1)
	check(data.hopper == before + 3, "feuilles perdues en le retirant")
	return `{trips} allers-retours, {carried} feuilles portées en 2 min`
end)

suite:test("sauvegarde v9 : les recycleurs deviennent des ramasseurs", function()
	local sim = Helpers.newSim()
	local saved: any = table.clone(sim.data)
	saved.version = 9
	saved.animals = { ["recycler_epic:2"] = 2, ["collector_epic:2"] = 1, ["placer_rare:0"] = 1 }
	saved.active = { "recycler_epic:2", "placer_rare:0" }
	PlayerData.migrate(saved)
	check(saved.animals["collector_epic:2"] == 3 and saved.animals["recycler_epic:2"] == nil, "conversion")
	check(saved.active[1] == "collector_epic:2" and saved.active[2] == "placer_rare:0", "animaux au travail")
	check(saved.version == PlayerData.VERSION and PlayerData.VERSION == 14, "version")
	return nil
end)

suite:test("la renaissance conserve les animaux", function()
	local sim = Helpers.newSim()
	sim.data.animals["placer_epic:2"] = 1
	sim.data.eggs.simple = 12
	sim.data.eggsTotal = 12
	sim:equip("placer_epic:2")
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	check(sim.data.animals["placer_epic:2"] == 1 and sim.data.active[1] == "placer_epic:2", "animaux perdus")
	check(sim.data.eggs.simple == 12 and #sim.workers == 1, "compteurs perdus")
	return nil
end)

local _ = PlayerData

suite:test("« Équiper les meilleurs », équipement automatique et « Tout fusionner »", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.animals = {
		["collector_common:0"] = 9,
		["collector_epic:0"] = 1,
		["placer_rare:0"] = 1,
		["placer_common:0"] = 1,
	}
	data.active = {}
	check(sim:equipBest(), "rien au travail")
	local roles = {}
	for _, key in data.active do
		roles[Loot.parseSpecies((PlayerData.parseAnimal(key)))] = true
	end
	check(#data.active == 3 and roles.collector and roles.placer, "un de chaque rôle")
	check(table.find(data.active, "collector_epic:0") and table.find(data.active, "placer_rare:0"), "pas les meilleurs")
	check(not sim:equipBest(), "changement inutile")
	check(sim:fuseAll() == 4, "fusions") -- 9 communs → 3 à une étoile → 1 à deux étoiles
	check(data.animals["collector_common:2"] == 1 and data.animals["collector_common:0"] == nil, "fusion incomplète")
	-- Un œuf qui donne mieux se met au travail tout seul.
	data.coins = 1e9
	data.eggsTotal = 1
	data.bestPlanet = #LootConfig.Tiers -- tous les types ouverts
	local before = table.clone(data.active)
	for _ = 1, 40 do
		sim:buyEgg("stellar")
	end
	local strongest = 0
	for _, key in before do
		strongest = math.max(strongest, Economy.animalRate(key))
	end
	local best = 0
	for _, key in data.active do
		best = math.max(best, Economy.animalRate(key))
	end
	check(best > strongest, "le meilleur animal ne travaille pas")
	return nil
end)

suite:test("œufs et graines s'ouvrent planète après planète, gardés au rebirth", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.coins = 1e9
	sim:drain()
	check(data.planet == 1 and data.bestPlanet == 1, "départ")
	for _, tier in LootConfig.Tiers do
		check(tier.Planet == table.find(LootConfig.Tiers, tier), `{tier.Key} : mauvaise planète`)
	end
	-- Planète 1 : l'œuf et la graine simples seulement.
	local coins = data.coins
	check(not sim:buyEgg("golden") and not sim:buySeed("golden"), "type fermé vendu")
	check(data.coins == coins and data.eggsTotal == 0 and (data.seeds.golden or 0) == 0, "achat appliqué")
	local locked = 0
	for _, event in sim:drain() do
		if event.type == "notice" and event.key == "notice.tierLocked" and event.values.n == 2 then
			locked += 1
		end
	end
	check(locked == 2, "message de la planète à atteindre")
	check(sim:buySeed("simple") and sim:buyEgg("simple"), "types ouverts refusés")
	-- Planète 3 atteinte : jusqu'au cristal, et c'est gardé en revenant à la planète 1.
	PlayerData.startPlanet(data, 3)
	PlayerData.startPlanet(data, 1)
	check(data.bestPlanet == 3, "planète la plus loin oubliée")
	check(sim:buySeed("crystal") and not sim:buySeed("stellar"), "planète 3")
	return nil
end)

suite:test("graines tombées et achats directs : seulement les types ouverts", function()
	for best = 1, #LootConfig.Tiers do
		local outcomes = Loot.dropOutcomes("celestial", 500, best)
		check(#outcomes == best, `planète {best} : {#outcomes} graines possibles`)
		check(math.abs(total(outcomes) - 100) < 1e-6, "chances ≠ 100 %")
		for _, outcome in outcomes do
			check((Loot.tier(outcome.key) :: LootConfig.Tier).Planet <= best, "graine fermée")
		end
	end
	check(#Loot.dropOutcomes("celestial", 500) == #LootConfig.Tiers, "sans planète : tout")
	-- Sans tirage au sort : une rareté qu'aucun tirage ouvert ne donne n'est pas en vente.
	check(Economy.directAnimalPrice("legendary", 1) ~= nil and Economy.directAnimalPrice("mythic", 1) == nil, "planète 1")
	check(Economy.directSeedPrice("celestial", 2) == nil and Economy.directSeedPrice("celestial", 3) ~= nil, "céleste")
	local sim = Helpers.newSim()
	sim.restricted = true
	sim.data.coins = 1e12
	check(not sim:buyAnimal("collector_mythic") and not sim:buySeed("mythic"), "rareté fermée vendue")
	check(sim:buyAnimal("collector_legendary") and sim:buySeed("legendary"), "rareté ouverte refusée")
	return nil
end)

suite:test("ancienne sauvegarde : œufs et graines déjà atteints restent ouverts", function()
	local sim = Helpers.newSim()
	local saved: any = table.clone(sim.data)
	saved.version = 8
	saved.bestPlanet = 0 -- ce que remplit Reconcile
	saved.eggs = { crystal = 2 }
	PlayerData.migrate(saved)
	check(saved.bestPlanet == 3, `planète la plus loin : {saved.bestPlanet}`)
	return nil
end)

return suite
