--!strict
-- Les règles du jeu : ressources, achats, machines, renaissance et sauvegarde.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local CreatureConfig = require(Shared.Config.CreatureConfig)
local BuyMax = require(Shared.Game.BuyMax)
local Creatures = require(Shared.Game.Creatures)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local Unlocks = require(Shared.Game.Unlocks)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Règles du jeu")

local function newSim(): PlanetSim.Sim
	return PlanetSim.new(PlayerData.template(), 1)
end

local function run(sim: PlanetSim.Sim, seconds: number, up: Vector3?)
	for _ = 1, math.round(seconds / 0.1) do
		sim:step(0.1, up)
	end
end

local function count(events: { any }, kind: string): number
	local total = 0
	for _, event in events do
		if event.type == kind then
			total += 1
		end
	end
	return total
end

local function hasNotice(events: { any }, key: string): boolean
	for _, event in events do
		if event.type == "notice" and event.key == key then
			return true
		end
	end
	return false
end

local function composterUp(sim: PlanetSim.Sim): Vector3
	for _, machine in sim.data.machines do
		if machine.kind == "basic" then
			return sim:tileCenter(machine.tile)
		end
	end
	error("pas de composteur")
end

-- Un point de la zone de départ assez loin du composteur et des bords.
local function awayUp(sim: PlanetSim.Sim): Vector3
	local kind = sim:kind()
	return sim:tileCenter(CubeSphere.refId(kind.Spawn, kind.TilesPerEdge))
end

local function freeTile(sim: PlanetSim.Sim, near: Vector3, minimum: number): number
	local best, bestDistance = nil, math.huge
	for _, tile in sim.data.tiles do
		local distance = sim.surface:distance(sim:tileCenter(tile), near)
		if
			distance >= minimum
			and distance < bestDistance
			and PlanetSim.isFree(sim.data.planet, sim.data.trees, sim.data.machines, tile)
		then
			best, bestDistance = tile, distance
		end
	end
	return assert(best, "aucune tuile libre")
end

local function fill(sim: PlanetSim.Sim, leaveOut: number)
	for tile = 1, sim.surface.totalCount - leaveOut do
		if sim.surface:addTile(tile) then
			table.insert(sim.data.tiles, tile)
		end
	end
end

suite:test("une nouvelle partie démarre sur la Terre avec un arbre et un composteur", function()
	local sim = newSim()
	check(sim.data.planet == 1, "pas sur la première planète")
	check(sim.surface.placedCount == 36, `{sim.surface.placedCount} tuiles`)
	check(#sim.data.trees == 1 and sim.data.trees[1].kind == "basic", "arbre manquant")
	check(#sim.data.machines == 1 and sim.data.machines[1].kind == "basic", "composteur manquant")
	return nil
end)

suite:test("chaque planète a un départ cohérent", function()
	for index, kind in PlanetCatalog.Planets do
		local data = PlayerData.template()
		PlayerData.startPlanet(data, index)
		local sim = PlanetSim.new(data, 1)
		local n = kind.TilesPerEdge
		local used = {}
		for _, ref in { kind.Spawn, kind.Tree, kind.Composter, kind.Portal, kind.Board } do
			local tile = CubeSphere.refId(ref, n)
			check(sim.surface.placed[tile], `{kind.Key} : objet hors des tuiles`)
			check(not used[tile], `{kind.Key} : deux objets sur la même tuile`)
			used[tile] = true
		end
		local function center(ref)
			return sim:tileCenter(CubeSphere.refId(ref, n))
		end
		local treeGap = sim.surface:distance(center(kind.Tree), center(kind.Composter))
		check(treeGap > GameConfig.Reach.Composter + 6, `{kind.Key} : composteur trop près de l'arbre ({treeGap})`)
		check(sim.surface:distance(center(kind.Spawn), center(kind.Portal)) > 8, `{kind.Key} : portail sur le départ`)
		check(sim.surface:distance(center(kind.Spawn), center(kind.Composter)) > GameConfig.Reach.Composter, `{kind.Key} : départ dans le composteur`)
	end
	return nil
end)

suite:test("les feuilles tombent près de l'arbre, avec une limite", function()
	local sim = newSim()
	run(sim, 9)
	check(sim.leafCount >= 5, `{sim.leafCount} feuilles après 9 s`)
	run(sim, 120)
	check(sim.leafCount == GameConfig.Tree.MaxGroundLeaves, `{sim.leafCount} feuilles au sol`)
	local tree = sim:tileCenter(sim.data.trees[1].tile)
	for _, leaf in sim.leaves do
		check(sim.surface:isSolid(leaf.up), "feuille dans le vide")
		check(sim.surface:distance(leaf.up, tree) < GameConfig.Tree.Kinds.basic.DropRadius + 6, "feuille trop loin")
	end
	return nil
end)

suite:test("on ramasse en marchant, jusqu'à la capacité du sac", function()
	local sim = newSim()
	run(sim, 60)
	sim:drain()
	local capacity = Economy.bagCapacity(sim.data)
	check(capacity == GameConfig.Bag.BaseCapacity, "capacité de départ")
	local full = false
	local guard = 0
	while sim.data.leaves < capacity and guard < 500 do
		guard += 1
		local _, leaf = next(sim.leaves)
		sim:step(0.1, if leaf then leaf.up else sim:tileCenter(sim.data.trees[1].tile))
	end
	for _ = 1, 20 do
		local _, leaf = next(sim.leaves)
		if leaf then
			sim:step(0.1, leaf.up)
		end
		full = full or hasNotice(sim:drain(), "notice.bagFull")
		check(sim.data.leaves <= capacity, "sac débordé")
	end
	check(sim.data.leaves == capacity or sim.data.hopper > 0, `{sim.data.leaves} feuilles`)
	return nil
end)

suite:test("le composteur transforme les feuilles déposées en blocs", function()
	local sim = newSim()
	sim.data.leaves = 20
	run(sim, 2, awayUp(sim))
	check(sim.data.leaves == 20 and sim.data.hopper == 0, "dépôt à distance")
	run(sim, 1, composterUp(sim))
	check(sim.data.leaves <= 1, "feuilles non déposées")
	local xp = sim.data.xp
	run(sim, 100)
	local made = 20 // PlanetCatalog.Planets[1].LeavesPerBlock
	check(sim.data.blocks >= made, `{sim.data.blocks} blocs`)
	check(sim.data.xp >= xp + made * GameConfig.Rewards.XpPerBlockRecycled - 1, "XP de recyclage")
	return nil
end)

suite:test("les créatures se promènent, réapparaissent et rapportent les pièces", function()
	local sim = newSim()
	sim.data.starterGolden = true -- la dorée garantie fausserait le compte (testée à part)
	local target = Creatures.target(sim)
	check(sim.creatureCount == target and target >= CreatureConfig.MinCount, `{sim.creatureCount} créatures`)
	run(sim, 20) -- joueur absent : personne ne les attrape, les arbres ne rapportent rien
	check(sim.data.coins == 0, `{sim.data.coins} pièces sans rien attraper`)
	local moved = 0
	for _, event in sim:drain() do
		moved += if event.type == "creature" then 1 else 0
	end
	check(moved > target, "elles ne bougent pas")
	for _, creature in sim.creatures do
		check(sim.surface.placed[sim.surface:tileAt(Creatures.position(creature))], "créature dans le vide")
	end
	-- Le joueur passe dessus : attrapée, payée, remplacée peu après.
	local creature = next(sim.creatures) and sim.creatures[next(sim.creatures) :: number]
	local value = Economy.creatureValue(sim.data, creature.variant)
	sim:step(0.1, Creatures.position(creature))
	check(sim.creatures[creature.id] == nil and sim.data.coins >= value, "pas attrapée en passant")
	check(sim.creatureCount < target, "pas retirée")
	run(sim, Creatures.spawnDelay(sim) * 2)
	check(sim.creatureCount == target, "pas remplacée")
	-- Un appui de trop loin est refusé ; de près, accepté.
	local other = sim.creatures[next(sim.creatures) :: number]
	local far = -Creatures.position(other)
	check(not sim:catch(other.id, far), "attrapée de l'autre côté de la planète")
	check(not sim:catch(999999, Creatures.position(other)), "créature inconnue")
	check(sim:catch(other.id, Creatures.position(other)), "appui refusé")
	-- Les bonus de pièces, et les variantes rares.
	local normal = Economy.creatureValue(sim.data)
	check(normal == CreatureConfig.BaseValue, `{normal} pièces sur la Terre`)
	check(Economy.creatureValue(sim.data, "golden") == normal * 10, "dorée")
	check(Economy.creatureValue(sim.data, "rainbow") == normal * 50, "arc-en-ciel")
	sim.data.crystals = 2
	check(Economy.creatureValue(sim.data) > normal, "les cristaux n'augmentent pas les pièces")
	sim.data.crystals = 0
	sim.data.planet = 5
	check(Economy.creatureValue(sim.data) > normal * 4, "pas plus sur la planète 5")
	return `{target} créatures, {normal} pièces chacune sur la Terre`
end)

suite:test("les créatures suivent la part de planète complétée et se répartissent", function()
	local sim = newSim()
	local small, delay = Creatures.target(sim), Creatures.spawnDelay(sim)
	check(small == CreatureConfig.MinCount, `{small} créatures au départ`)
	-- La Terre remplie : plus de créatures, qui reviennent d'autant plus vite.
	local start = sim:tileCenter(sim.data.tiles[1])
	local total = sim.surface.totalCount
	local at: { [number]: number } = {}
	while true do
		local tile = SimCore.nearestFrontier(sim, start)
		if not tile then
			break
		end
		SimCore.placeTile(sim, tile, "test")
		for _, percent in { 20, 60 } do
			if not at[percent] and sim.surface.placedCount >= total * percent / 100 then
				at[percent] = Creatures.target(sim)
			end
		end
	end
	local placed = sim.surface.placedCount
	local big = Creatures.target(sim)
	local full = math.round(math.min(CreatureConfig.MaxCount, total / CreatureConfig.TilesPerCreature))
	check(big == full and big > small, `{big} créatures pour {placed} cases`)
	local ratio = at[60] / at[20]
	check(ratio >= 2.5 and ratio <= 3.5, `{at[20]} créatures à 20 %, {at[60]} à 60 %`)
	check(math.abs(Creatures.spawnDelay(sim) * big - delay * small) < 1e-6, "apparitions pas proportionnelles")
	-- Réparties : des deux côtés de la planète, jamais toutes au même endroit.
	local sides = { 0, 0 }
	for _ = 1, 10 do
		Creatures.reset(sim)
		check(sim.creatureCount == big, "pas toutes là")
		for _, creature in sim.creatures do
			local side = if Creatures.position(creature):Dot(start) > 0 then 1 else 2
			sides[side] += 1
		end
	end
	check(math.min(sides[1], sides[2]) > big * 10 * 0.3, `{sides[1]} d'un côté, {sides[2]} de l'autre`)
	return `{small} → {at[20]} (20 %) → {at[60]} (60 %) → {big} créatures ({placed} cases), délai {math.floor(delay * 100) / 100} → {math.floor(Creatures.spawnDelay(sim) * 100) / 100} s`
end)

suite:test("les variantes rares sortent à peu près aux chances prévues", function()
	local sim = newSim(7)
	local counts: { [string]: number } = {}
	local total = 0
	for _ = 1, 60 do
		for _, creature in sim.creatures do
			counts[creature.variant] = (counts[creature.variant] or 0) + 1
			total += 1
		end
		Creatures.reset(sim)
	end
	local golden = (counts.golden or 0) / total
	check(golden > 0.005 and golden < 0.045, `dorées : {golden}`)
	return `{counts.golden or 0} dorées et {counts.rainbow or 0} arc-en-ciel sur {total}`
end)

suite:test("la première dorée est garantie près du joueur, une seule fois", function()
	local sim = newSim()
	local up = composterUp(sim)
	local settings = CreatureConfig.Starter
	run(sim, settings.Delay - 1, up)
	check(sim.starterId == nil, "dorée garantie trop tôt")
	run(sim, 1.5, up)
	local id = sim.starterId
	local starter = id and sim.creatures[id]
	check(starter and starter.variant == "golden" and starter.starter, "pas de dorée garantie")
	assert(starter)
	local distance = sim.surface:distance(Creatures.position(starter), up)
	check(distance > CreatureConfig.TouchReach and distance < settings.MaxDistance + 3, `à {distance} studs`)
	-- Le joueur s'éloigne : elle s'enfuit au bout de son temps, sans rien rapporter.
	sim:drain()
	local coins = sim.data.coins
	run(sim, settings.Life + 0.5)
	check(sim.creatures[starter.id] == nil and sim.starterId == nil, "elle ne s'enfuit pas")
	check(sim.data.coins == coins and not sim.data.starterGolden, "partie mais comptée")
	local fled = false
	for _, event in sim:drain() do
		fled = fled or (event.type == "creatureGone" and event.id == starter.id and event.by == "flee")
	end
	check(fled, "pas d'annonce de la fuite")
	-- Elle revient, et une fois attrapée, plus jamais.
	run(sim, settings.Retry + 0.5, up)
	local again = sim.starterId and sim.creatures[sim.starterId]
	assert(again, "pas revenue")
	check(sim:catch(again.id, Creatures.position(again)), "appui refusé")
	check(sim.data.coins - coins >= Economy.creatureValue(sim.data, "golden"), "pas payée comme une dorée")
	check(sim.data.starterGolden and sim.starterId == nil, "pas comptée")
	run(sim, 60, up)
	check(sim.starterId == nil, "une deuxième dorée garantie")
	-- Pas ailleurs que sur la Terre, et pas pour les anciennes parties déjà commencées.
	local data = PlayerData.template()
	data.version, data.playTime, data.starterGolden = 6, 500, false
	PlayerData.migrate(data)
	check(data.starterGolden and data.version == PlayerData.VERSION, "ancienne partie")
	data.version, data.playTime, data.starterGolden = 6, 10, false
	PlayerData.migrate(data)
	check(not data.starterGolden, "partie toute neuve privée de sa dorée")
	return `apparue à {math.round(distance)} studs`
end)

suite:test("les créatures rares s'enfuient, les normales restent", function()
	local sim = newSim()
	sim.data.starterGolden = true
	local found: { [string]: boolean } = {}
	for _ = 1, 400 do
		for _, creature in sim.creatures do
			check(creature.life == CreatureConfig.Flee[creature.variant], `{creature.variant} : {creature.life}`)
			found[creature.variant] = true
		end
		if found.golden and found.rainbow then
			break
		end
		Creatures.reset(sim)
	end
	check(found.golden and found.rainbow, "aucune rare tirée")
	-- Une dorée et une arc-en-ciel posées à la main : elles partent à 8 s et 12 s.
	local list = {}
	for _, creature in sim.creatures do
		table.insert(list, creature)
	end
	local golden, rainbow, normal = list[1], list[2], list[3]
	golden.variant, golden.life = "golden", CreatureConfig.Flee.golden
	rainbow.variant, rainbow.life = "rainbow", CreatureConfig.Flee.rainbow
	normal.variant, normal.life = "normal", nil
	run(sim, CreatureConfig.Flee.golden + 0.2)
	check(sim.creatures[golden.id] == nil, "la dorée reste")
	check(sim.creatures[rainbow.id] ~= nil, "l'arc-en-ciel part trop tôt")
	run(sim, CreatureConfig.Flee.rainbow - CreatureConfig.Flee.golden)
	check(sim.creatures[rainbow.id] == nil, "l'arc-en-ciel reste")
	check(sim.creatures[normal.id] ~= nil, "une normale s'enfuit")
	check(sim.data.coins == 0, "une fuite rapporte des pièces")
	local state = sim:creaturesState()
	return `{#state} créatures encore là`
end)

suite:test("créatures : trois sortes, tailles, combos, dorée garantie et créature recherchée", function()
	local sim = newSim(11)
	sim.data.starterGolden = true
	-- Trois sortes sur la Terre, la première plus souvent ; des tailles autour de ×1, sans limite.
	local seen: { [string]: number } = {}
	local logs: { number } = {}
	local biggest = 0
	for _ = 1, 100 do
		for _, creature in sim.creatures do
			seen[creature.species] = (seen[creature.species] or 0) + 1
			table.insert(logs, math.log(creature.size))
			biggest = math.max(biggest, creature.size)
		end
		Creatures.reset(sim)
	end
	local list = Creatures.species(1)
	local first, last = seen[list[1]] or 0, seen[list[3]] or 0
	check(#list == 3 and first > last and last > 0, `{first} {list[1]}, {last} {list[3]}`)
	local mean, spread = 0, 0
	for _, value in logs do
		mean += value / #logs
	end
	for _, value in logs do
		spread += (value - mean) ^ 2 / #logs
	end
	spread = math.sqrt(spread)
	local expected = CreatureConfig.Size.Spread
	check(math.abs(mean) < 0.05 and math.abs(spread - expected) < 0.05, `tailles : moyenne {mean}, écart {spread}`)
	check(Economy.creatureValue(sim.data, nil, 2) == CreatureConfig.BaseValue * 2, "pièces pas selon la taille")

	-- Combos : trois captures enchaînées rapportent de plus en plus, puis le combo retombe.
	local normals = {}
	for _, creature in sim.creatures do
		creature.variant, creature.life, creature.size = "normal", nil, 1
		table.insert(normals, creature)
	end
	sim:drain()
	for index = 1, 3 do
		sim:catch(normals[index].id, Creatures.position(normals[index]))
	end
	local combos, values = {}, {}
	for _, event in sim:drain() do
		if event.type == "creatureGone" then
			table.insert(combos, event.combo)
			table.insert(values, event.value)
		end
	end
	check(combos[1] == 1 and combos[3] == 3 and values[3] > values[2] and values[2] > values[1], `combos {table.concat(combos, ",")}`)
	run(sim, CreatureConfig.Combo.Window + 0.2)
	check(sim.combo == 0, "le combo ne retombe pas")

	-- Les plus grosses du joueur : de tous les temps et de la semaine ; un gros record annoncé.
	local species = normals[1].species
	check(sim.data.creatureBiggest[species] == 1, "plus grosse pas notée")
	check(sim.data.weekBiggest.week == Creatures.week(os.time()) and sim.data.weekBiggest.sizes[species] == 1, "semaine")
	check(Creatures.spawnNear(sim, composterUp(sim), "normal", 3.5), "pas de grosse créature")
	local huge: any = nil
	for _, creature in sim.creatures do
		huge = if creature.size == 3.5 then creature else huge
	end
	assert(huge, "grosse créature introuvable")
	sim:drain()
	sim:catch(huge.id, Creatures.position(huge))
	local announced = false
	for _, event in sim:drain() do
		announced = announced or (event.type == "notice" and event.key == "creature.record")
	end
	check(announced and sim.data.creatureBiggest[huge.species] == 3.5, "gros record pas annoncé")

	-- Dorée garantie : trop longtemps sans rare, une dorée apparaît ; l'attraper remet à zéro.
	sim.data.creatureLuck = CreatureConfig.GoldenPity
	Creatures.reset(sim)
	local golden = nil
	for _, creature in sim.creatures do
		golden = if creature.variant == "golden" then creature else golden
	end
	assert(golden, "pas de dorée garantie")
	check(sim:catch(golden.id, Creatures.position(golden)), "appui refusé")
	check(sim.data.creatureLuck == 0, "compteur pas remis à zéro")
	check((sim.data.creatureCatches[`{golden.species}/golden`] or 0) >= 1, "dorée pas notée")
	check((sim.data.creatureCatches[golden.species] or 0) >= 1, "sorte pas notée")

	-- Créature recherchée : elle arrive, et en attraper assez rapporte la récompense.
	local up = composterUp(sim)
	run(sim, CreatureConfig.Wanted.Pause, up)
	check(sim.wanted == nil, "créature recherchée avant le premier décollage")
	sim.data.bestPlanet = 2
	run(sim, CreatureConfig.Wanted.Pause, up)
	check(sim.wanted ~= nil, "pas de créature recherchée")
	local wantedSpecies = list[2]
	sim.wanted = { species = wantedSpecies, count = 0, goal = 2 }
	local targets = {}
	for _, creature in sim.creatures do
		if #targets < 2 then
			creature.species, creature.variant, creature.life = wantedSpecies, "normal", nil
			table.insert(targets, creature)
		end
	end
	sim:drain()
	local coins = sim.data.coins
	for _, creature in targets do
		sim:catch(creature.id, Creatures.position(creature))
	end
	local reward = Economy.creatureValue(sim.data) * CreatureConfig.Wanted.Reward
	check(sim.wanted == nil and sim.data.coins - coins >= reward, `+{sim.data.coins - coins} pièces`)
	local done = false
	for _, event in sim:drain() do
		done = done or event.type == "wantedDone"
	end
	check(done, "pas d'annonce de la chasse réussie")

	-- « +1 créature » fait aussi arriver les créatures plus vite.
	local before = Creatures.spawnDelay(sim)
	sim.data.creatureUpgrades.creatureCount = 3
	check(Creatures.spawnDelay(sim) < before, "« +1 créature » n'accélère pas")

	-- Une partie en version 13 reçoit les nouveaux champs.
	local data = PlayerData.template()
	local old = data :: any
	old.version, old.creatureLuck, old.creatureCatches = 13, nil, nil
	PlayerData.migrate(data)
	check(data.creatureLuck == 0 and data.creatureCatches ~= nil and data.version == 14, "migration v14")
	return `{first} {list[1]} pour {last} {list[3]}, la plus grosse ×{math.floor(biggest * 100) / 100}`
end)

suite:test("les animaux ramasseurs attrapent des créatures, en jeu comme hors ligne", function()
	local sim = newSim()
	sim.data.animals["collector_epic:0"] = 1
	sim:equip("collector_epic:0")
	run(sim, 120)
	check(sim.data.coins > 0, "aucune créature attrapée par l'animal")
	check(Economy.income(sim.data) > 0, "pas de revenu hors ligne")
	local played = sim.data.coins / 120
	local expected = Economy.income(sim.data)
	check(played > expected * 0.4 and played < expected * 2.5, `{played} pièces/s en jeu, {expected} prévues`)
	return string.format("%.1f pièces/s avec un ramasseur épique", played)
end)

suite:test("poser un bloc rapporte de l'XP, pas de pièces", function()
	local sim = newSim()
	sim.data.blocks = 3
	local before = sim.surface.placedCount
	local xp, coins, ticks = sim.data.xp, sim.data.coins, 20
	for _ = 1, ticks do
		-- Se tenir sur une tuile posée à côté d'un emplacement.
		local tile = next(sim.surface.frontier) :: number
		for _, other in CubeSphere.neighbors(sim.surface.tilesPerEdge)[tile] do
			if sim.surface.placed[other] then
				sim:step(0.1, sim:tileCenter(other))
				break
			end
		end
	end
	local placed = sim.surface.placedCount - before
	check(placed == 3, `{placed} tuiles posées`)
	check(sim.data.blocks == 0, "blocs non dépensés")
	check(sim.data.xp == xp + 3 * GameConfig.Rewards.XpPerTile, `{sim.data.xp} XP`)
	check(sim.data.coins - coins <= Economy.creatureValue(sim.data, "rainbow") * 3, "des pièces en posant des blocs")
	check(#sim.data.tiles == sim.surface.placedCount, "sauvegarde incohérente")
	return nil
end)

suite:test("les améliorations vérifient le solde et le maximum", function()
	local sim = newSim()
	check(not sim:buy("basic"), "composteur en vente")
	check(not sim:buy("collector"), "machine retirée en vente")
	local machine = sim.data.machines[1]
	check(machine.kind == "basic", "pas de composteur au départ")
	check(not sim:upgradeMachine(machine.id), "amélioration sans argent")
	check(hasNotice(sim:drain(), "notice.coins"), "message manquant")
	sim.data.coins = 1e12
	local spent = 0
	for level = 2, GameConfig.Machines.basic.MaxLevel do
		spent += Economy.upgradePrice("basic", level - 1) :: number
		check(sim:upgradeMachine(machine.id) and machine.level == level, "amélioration")
	end
	check(sim.data.coins == 1e12 - spent, "montant débité")
	check(not sim:upgradeMachine(machine.id), "niveau maximal dépassé")
	for _ = 1, GameConfig.Bag.MaxLevel do
		check(sim:upgradeBag(), "sac")
	end
	check(not sim:upgradeBag(), "sac au-delà du maximum")
	check(sim.data.coins >= 0, "solde négatif")
	return nil
end)

suite:test("le composteur se reprend puis se pose sur une tuile libre et proche", function()
	local sim = newSim()
	local id = sim.data.machines[1].id
	check(sim:pickUpMachine(id) and sim.data.machines[1].tile == 0, "reprise")
	check(not sim:pickUpMachine(id), "reprise deux fois")
	local player = awayUp(sim)
	local tile = freeTile(sim, player, 5)
	check(not sim:placeMachine(id, sim.data.trees[1].tile, player), "posé sur l'arbre")
	local missing = next(sim.surface.frontier) :: number
	check(not sim:placeMachine(id, missing, player), "posé dans le vide")
	check(not sim:placeMachine(id, tile, -player), "posé de très loin")
	check(not sim:placeMachine(id, tile, nil), "posé sans être sur la planète")
	check(not sim:placeMachine(id, tile, sim:tileCenter(tile)), "posé sous les pieds")
	check(not sim:placeMachine(999, tile, player), "machine inconnue")
	check(sim:placeMachine(id, tile, player), "pose refusée")
	check(not sim:placeMachine(id, freeTile(sim, player, 5), player), "posé deux fois")
	return nil
end)

suite:test("« Poser auto » met la machine sur une tuile libre, près des arbres", function()
	local sim = newSim()
	local machine = sim.data.machines[1]
	local id = machine.id
	check(sim:autoPlaceMachine(id, nil) == nil, "machine déjà posée reposée")
	sim:pickUpMachine(id)
	check(sim:autoPlaceMachine(999, nil) == nil, "machine inconnue")
	local n = sim.surface.tilesPerEdge
	local tree = CubeSphere.center(sim.data.trees[1].tile, n)
	-- Le joueur se tient sur la meilleure tuile possible : elle doit être évitée.
	local best: number? = nil
	for _, tile in sim:tilesNearTrees() do
		if not SimCore.crowded(n, sim.data.trees, sim.data.machines, tile) then
			best = tile
			break
		end
	end
	check(best ~= nil, "aucune tuile libre")
	local player = sim:tileCenter(best :: number)
	local tile = sim:autoPlaceMachine(id, player)
	check(tile ~= nil and machine.tile == tile, "pose refusée")
	check(tile ~= best, "posé sous les pieds")
	check(not SimCore.crowded(n, sim.data.trees, {}, tile :: number), "posé contre un arbre")
	-- Près des arbres : pas plus loin que la tuile libre la plus éloignée de l'arbre.
	local far = math.huge
	for other in sim.surface.placed do
		far = math.min(far, CubeSphere.center(other, n):Dot(tree))
	end
	check(CubeSphere.center(tile :: number, n):Dot(tree) > (far + 1) / 2, "posé loin des arbres")
	check(sim:autoPlaceMachine(id, player) == nil, "posé deux fois")
	return nil
end)

suite:test("le composteur transforme vite, et plus vite à chaque niveau", function()
	local function blocksMade(level: number): number
		local sim = newSim()
		sim.data.machines[1].level = level
		sim.data.hopper = 1000
		run(sim, 10) -- joueur absent de la planète
		return sim.data.blocks
	end
	local first, fifth = blocksMade(1), blocksMade(5)
	local cost = PlanetCatalog.get(1).LeavesPerBlock
	check(first >= math.floor(10 * GameConfig.Machines.basic.Rate / cost) - 1, `{first} blocs en 10 s`)
	check(fifth > first * 2, `niveau 5 : {fifth} blocs contre {first}`)
	return `{first} blocs en 10 s au niveau 1, {fifth} au niveau 5`
end)

suite:test("le décollage attend 100 % et ne remet à zéro que les feuilles et les blocs", function()
	local sim = newSim()
	sim.data.coins = 5000
	sim:upgradeMachine(sim.data.machines[1].id)
	sim:upgradeBag()
	sim:upgradeBag()
	local coins = sim.data.coins
	sim.data.xp = 500
	sim.data.leaves = 12
	check(not sim:rebirth(), "décollage avant la fin")
	fill(sim, 1)
	check(not sim:rebirth(), "décollage à une tuile de la fin")
	sim.data.blocks = 4
	fill(sim, 0)
	check(sim:isComplete(), "planète incomplète")
	local xp = sim.data.xp
	local trees = table.clone(sim.data.trees)
	coins = sim.data.coins
	sim:drain()
	check(sim:rebirth(), "décollage refusé")
	local data = sim.data
	check(data.planet == 2 and sim:kind().Key == "rock", "pas sur la Roche")
	check(data.blocks == 0 and data.leaves == 0 and data.hopper == 0, "feuilles ou blocs conservés")
	check(data.coins == coins, "pièces perdues")
	check(#data.machines == 1 and data.machines[1].kind == "basic" and data.machines[1].level == 2, "composteur perdu")
	check(data.machines[1].tile ~= 0, "composteur pas posé")
	check(data.bagLevel == 2, "sac perdu")
	local bag = GameConfig.Bag
	check(
		Economy.bagCapacity(data) == math.floor((bag.BaseCapacity + 2 * bag.CapacityPerLevel) * 1.25 + 0.5),
		"bonus de sac"
	)
	check(data.xp == xp and data.crystals == 1 and data.rebirths == 1, "progression perdue")
	check(#data.history == 1 and data.history[1].planet == 1 and #data.history[1].trees == #trees, "arbres oubliés")
	check(#data.trees == 1, "pas d'arbre sur la nouvelle planète")
	check(Economy.coinMultiplier(data) > 1 and Economy.speed(data) > 1, "cristal sans effet")
	check(count(sim:drain(), "rebirth") == 1, "événement manquant")
	return nil
end)

suite:test("dix planètes, de plus en plus grandes, puis Nexus après la dixième", function()
	local previous = 0
	for index = 1, PlanetCatalog.Count do
		local tiles = CubeSphere.tileCount(PlanetCatalog.get(index).TilesPerEdge)
		check(tiles > previous and tiles <= 2000, `planète {index} : {tiles} tuiles`)
		previous = tiles
	end
	local data = PlayerData.template()
	PlayerData.startPlanet(data, #PlanetCatalog.Planets)
	local sim = PlanetSim.new(data, 1)
	fill(sim, 0)
	sim:drain()
	check(sim:rebirth(), "décollage refusé")
	check(sim.data.planet == #PlanetCatalog.Planets + 1 and sim:kind().Key == "generated", "planète non générée")
	local last = PlayerData.template()
	PlayerData.startPlanet(last, PlanetCatalog.Count)
	local lastSim = PlanetSim.new(last, 1)
	fill(lastSim, 0)
	check(lastSim:isComplete() and lastSim:rebirth(), "pas de décollage après la planète 10")
	check(PlanetCatalog.coreLevel(lastSim.data.planet) == 1, "pas sur Nexus")
	return `de {CubeSphere.tileCount(PlanetCatalog.get(1).TilesPerEdge)} à {previous} tuiles`
end)

suite:test("une partie sauvegardée reprend à l'identique", function()
	local sim = newSim()
	sim.data.coins = 800
	local composter = sim.data.machines[1]
	sim:upgradeMachine(composter.id)
	sim:pickUpMachine(composter.id)
	sim:placeMachine(composter.id, freeTile(sim, awayUp(sim), 5), awayUp(sim))
	sim.data.blocks = 7
	run(sim, 20, composterUp(sim))
	fill(sim, 200)
	local saved = HttpService:JSONEncode(sim.data)
	local restored = PlanetSim.new(HttpService:JSONDecode(saved), 1)
	for key, value in sim.data :: any do
		if type(value) ~= "table" then
			check((restored.data :: any)[key] == value, `champ {key} différent`)
		end
	end
	check(restored.surface.placedCount == sim.surface.placedCount, "tuiles différentes")
	check(#restored.data.machines == #sim.data.machines, "machines différentes")
	check(restored.data.machines[1].tile == sim.data.machines[1].tile, "machine déplacée")
	check(#saved < 60000, `sauvegarde de {#saved} octets`)
	return `{#saved} octets`
end)

suite:test("le niveau monte avec l'XP", function()
	local level = Economy.level(0)
	check(level == 1, "niveau de départ")
	local previous = 1
	for xp = 0, 3000, 50 do
		local current, inside, needed = Economy.level(xp)
		check(current >= previous and inside >= 0 and inside < needed, "niveau incohérent")
		previous = current
	end
	return `niveau {previous} pour 3000 XP`
end)

suite:test("tous les textes existent en français et en anglais", function()
	for key in Locale.tables.fr do
		check(Locale.tables.en[key], `anglais manquant : {key}`)
	end
	for key in Locale.tables.en do
		check(Locale.tables.fr[key], `français manquant : {key}`)
	end
	for _, rarity in LootConfig.Rarities do
		for _, key in { `rarity.{rarity}`, `tree.{rarity}`, `seed.{rarity}` } do
			check(Locale.tables.en[key], `texte manquant : {key}`)
		end
		for _, role in AnimalConfig.Roles do
			check(Locale.tables.en[`animal.{role}_{rarity}`], `nom d'animal {role}_{rarity}`)
			check(AnimalConfig.Looks[`{role}_{rarity}`], `apparence {role}_{rarity}`)
		end
	end
	for _, tier in LootConfig.Tiers do
		check(Locale.tables.en[`egg.{tier.Key}`] and Locale.tables.en[`seed.{tier.Key}`], `noms {tier.Key}`)
	end
	for _, planet in PlanetCatalog.Planets do
		check(Locale.tables.en[`planet.{planet.Key}`], `nom de planète {planet.Key}`)
		for kind in GameConfig.Machines do
			check(not string.find(Locale.machineName(kind, planet.Key), "machine%."), `nom de machine {kind}`)
		end
	end
	return nil
end)

suite:test("les systèmes apparaissent quand ils deviennent utiles", function()
	local data = PlayerData.template()
	PlayerData.startPlanet(data, 1)
	check(not Unlocks.planetShop(data) and not Unlocks.observatory(data), "marchand ou observatoire trop tôt")
	check(not Unlocks.altar(data) and not Unlocks.skills(data) and not Unlocks.animals(data), "trop tôt")
	data.xp = 1000
	data.eggsTotal = 1
	check(Unlocks.skills(data) and Unlocks.animals(data), "compétences ou animaux pas ouverts")
	PlayerData.startPlanet(data, 2)
	check(Unlocks.planetShop(data) and Unlocks.observatory(data), "pas ouverts au premier décollage")
	check(not Unlocks.altar(data), "autel avant Nexus")
	PlayerData.startPlanet(data, PlanetCatalog.Count + 1)
	check(Unlocks.altar(data), "autel fermé sur Nexus")
	local reborn = PlayerData.template()
	reborn.reborn = 1
	check(Unlocks.altar(reborn) and Unlocks.planetShop(reborn), "fermés après un rebirth")
	return nil
end)

suite:test("la poussière d'étoile est expliquée puis guidée jusqu'au premier achat", function()
	local data = PlayerData.template()
	PlayerData.startPlanet(data, 2)
	table.insert(data.history, { planet = 1, tilesPerEdge = data.tilesPerEdge, trees = {} })
	check(Unlocks.stardustCard(data), "pas de carte au premier décollage")
	data.stardust = 89
	check(not Unlocks.stardustGuide(data), "guidé sans pouvoir payer")
	data.stardust = 90
	check(Unlocks.stardustGuide(data), "pas guidé avec de quoi payer")
	data.upgrades.humusCoins = 1
	data.stardust = 1000
	check(not Unlocks.stardustGuide(data) and not Unlocks.stardustCard(data), "encore guidé après un achat")
	local reborn = PlayerData.template()
	reborn.reborn = 1
	PlayerData.startPlanet(reborn, 2)
	check(not Unlocks.stardustCard(reborn), "carte revue après un rebirth")
	return nil
end)

suite:test("les gros chiffres sont abrégés, arrondis vers le bas", function()
	local before = Locale.language
	Locale.language = "en"
	local cases = {
		{ 0, "0" },
		{ 9999, "9,999" },
		{ 10000, "10K" },
		{ 12345, "12.3K" },
		{ 999999, "999K" },
		{ 1000000, "1M" },
		{ 4567890, "4.56M" },
		{ 2.5e12, "2.5T" },
		{ -12345, "-12.3K" },
	}
	for _, case in cases do
		local got = Locale.number(case[1])
		Locale.language = before
		check(got == case[2], `{case[1]} donne {got}, attendu {case[2]}`)
		Locale.language = "en"
	end
	Locale.language = "fr"
	local french = Locale.number(12345)
	Locale.language = before
	check(french == "12,3 K", `en français : {french}`)
	return nil
end)

suite:test("les structures des œufs et des graines ont leur place sur l'île", function()
	local island = WorldConfig.Island
	local others = {
		island.SpawnPosition,
		island.MerchantPosition,
		island.PlanetMerchantPosition,
		island.AltarPosition,
		island.ObservatoryPortal,
	}
	for slot = 1, WorldConfig.SlotCount do
		table.insert(others, WorldConfig.portalCFrame(slot).Position)
	end
	local kinds: { [string]: number } = {}
	for index, stand in island.Stands do
		kinds[stand.Kind] = (kinds[stand.Kind] or 0) + 1
		local here = WorldConfig.standCFrame(index).Position
		check(here.Magnitude + 4 < island.Radius, "hors de l'île")
		-- Deux quartiers : les œufs d'un côté, les graines de l'autre, une allée au milieu.
		if stand.Kind == "egg" then
			check(here.X >= 10, "œuf hors de son quartier")
		elseif stand.Kind == "seed" then
			check(here.X <= -10, "graine hors de son quartier")
		else
			check(math.abs(here.X) < 0.01, "graine du vide pas au bout de l'allée")
		end
		for other = index + 1, #island.Stands do
			check((WorldConfig.standCFrame(other).Position - here).Magnitude >= 14, "structures collées")
		end
		for _, place in others do
			check((place - here).Magnitude >= 12, `structure {index} trop près d'un marchand ou d'un portail`)
		end
	end
	check(kinds.egg == 4 and kinds.seed == 4 and kinds.void == 1, "structures manquantes")
	return nil
end)

suite:test("la petite île des records tient ses statues, à l'écart de l'île principale", function()
	local island, records = WorldConfig.Island, WorldConfig.Records
	local center = WorldConfig.recordsCFrame().Position
	check(math.abs(center.Magnitude - records.Radius - island.Radius - records.BridgeLength) < 0.01, "pont de la mauvaise longueur")
	-- Les créatures d'aujourd'hui, et les 27 prévues après la planète 10.
	for _, count in { #CreatureConfig.All, 27 } do
		for index = 1, count do
			local here = WorldConfig.statueCFrame(index, count).Position
			check((here - center).Magnitude + 4 < records.Radius, "statue hors de la petite île")
			for other = index + 1, count do
				check((WorldConfig.statueCFrame(other, count).Position - here).Magnitude >= 6, `statues collées ({count})`)
			end
		end
	end
	-- Le pont passe entre les portails.
	local direction = center.Unit
	for slot = 1, WorldConfig.SlotCount do
		local portal = WorldConfig.portalCFrame(slot).Position
		local aside = (portal - direction * portal:Dot(direction)).Magnitude
		check(portal:Dot(direction) < 0 or aside > records.BridgeWidth / 2 + 10, "pont devant un portail")
	end
	return nil
end)

suite:test("les améliorations des créatures : plus nombreuses, plus rapides, plus rares", function()
	local sim = newSim()
	local data = sim.data
	local target, delay, rare = Creatures.target(sim), Economy.spawnDelay(data), Economy.rareFactor(data)
	check(not sim:upgradeCreature("creatureCount"), "achat sans argent")
	data.coins = 1e9
	local previous = 0
	for level = 1, 10 do
		local price = Economy.creatureUpgradePrice(data, "creatureCount") :: number
		check(price > previous, `prix du niveau {level}`)
		previous = price
		check(sim:upgradeCreature("creatureCount"), `niveau {level}`)
	end
	check(not sim:upgradeCreature("creatureCount"), "au-delà du maximum")
	check(Creatures.target(sim) == target + 10, `{Creatures.target(sim)} créatures`)
	run(sim, Creatures.spawnDelay(sim) * 13) -- elles arrivent, une à une
	check(sim.creatureCount == target + 10, "les créatures en plus n'apparaissent pas")
	for _ = 1, 5 do
		sim:upgradeCreature("creatureSpawn")
		sim:upgradeCreature("creatureRare")
	end
	check(Economy.spawnDelay(data) < delay * 0.5, "apparition pas plus rapide")
	check(math.abs(Economy.rareFactor(data) - rare * 2) < 1e-6, "rares pas plus fréquentes")
	check(Economy.averageVariant(data) > Economy.averageVariant(), "revenu moyen inchangé")
	check(not sim:upgradeCreature("inconnue"), "amélioration inconnue")
	return `{target} → {Creatures.target(sim)} créatures, délai {delay} → {math.floor(Economy.spawnDelay(data) * 100) / 100} s`
end)

suite:test("le mode turbo (aide de test) accélère tout, la marche un peu moins", function()
	local Turbo = require(Shared.Game.Turbo)
	local Skills = require(Shared.Game.Skills)
	local data = newSim().data
	local speed, coins, growth = Economy.speed(data), Economy.coinFactor(data), Economy.growthSpeed(data)
	local spawn, walk, xp = Economy.spawnDelay(data), Economy.walkFactor(data), data.xp
	Turbo.set(10)
	local ok, problem = pcall(function()
		check(math.abs(Economy.speed(data) - speed * 10) < 1e-9, "vitesse")
		check(math.abs(Economy.coinFactor(data) - coins * 10) < 1e-9, "pièces")
		check(math.abs(Economy.growthSpeed(data) - growth * 10) < 1e-9, "pousse des arbres")
		check(math.abs(Economy.spawnDelay(data) - spawn / 10) < 1e-9, "retour des créatures")
		check(math.abs(Economy.walkFactor(data) - walk * Turbo.MaxWalk) < 1e-9, "marche")
		Skills.addXp(data, 2)
		check(data.xp - xp >= 20, `XP : {data.xp - xp}`)
	end)
	Turbo.set(nil)
	check(ok, tostring(problem))
	check(Turbo.value == 1 and Economy.speed(data) == speed, "turbo pas coupé")
	Turbo.set(0.5)
	check(Turbo.value == 1, "turbo plus lent que la normale")
	return nil
end)

suite:test("« Max » achète tant que possible, avec un seul message", function()
	local sim = Helpers.newSim()
	local data = sim.data
	local function notices(key: string): number
		local n = 0
		for _, event: any in sim:drain() do
			if event.type == "notice" and event.key == key then
				n += 1
			end
		end
		return n
	end
	-- Sans pièces : rien, et le message habituel.
	data.coins = 0
	sim:drain()
	check(BuyMax.run(sim, function()
		return sim:upgradeBag()
	end) == 0, "achat sans pièces")
	check(notices("notice.coins") == 1, "message des pièces manquantes")
	-- Trois niveaux de sac payables, pas un de plus.
	local total, level = 0, data.bagLevel
	for _ = 1, 3 do
		total += assert(Economy.bagPrice(data))
		data.bagLevel += 1
	end
	data.bagLevel, data.coins = level, total
	check(BuyMax.run(sim, function()
		return sim:upgradeBag()
	end) == 3 and data.bagLevel == level + 3 and data.coins == 0, "trois niveaux")
	local events = sim:drain()
	local coins, many = 0, 0
	for _, event: any in events do
		coins += if event.type == "notice" and event.key == "notice.coins" then 1 else 0
		many += if event.type == "notice" and event.key == "notice.boughtMany" then 1 else 0
	end
	check(coins == 0 and many == 1, "messages non regroupés")
	-- Des œufs : un seul éclate à l'écran, le plus rare.
	local tier = LootConfig.Tiers[1]
	data.coins = tier.EggPrice * 5
	check(BuyMax.run(sim, function()
		return sim:buyEgg(tier.Key)
	end) == 5 and data.eggsTotal == 5, "cinq œufs")
	local hatched = 0
	for _, event: any in sim:drain() do
		hatched += if event.type == "hatched" then 1 else 0
	end
	check(hatched == 1, `{hatched} œufs qui éclatent`)
	-- Jamais plus de `Limit` achats d'un coup.
	local calls = 0
	check(BuyMax.run(sim, function()
		calls += 1
		return true
	end) == BuyMax.Limit and calls == BuyMax.Limit, "limite")
	return nil
end)

return suite
