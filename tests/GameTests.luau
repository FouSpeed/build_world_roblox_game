--!strict
-- Les règles du jeu : ressources, achats, machines, renaissance et sauvegarde.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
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
			and not PlanetSim.isOccupied(sim.data.planet, sim.data.trees, sim.data.machines, tile)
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
		for _, ref in { kind.Spawn, kind.Tree, kind.Composter, kind.Portal } do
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

suite:test("les arbres rapportent des pièces chaque seconde, les rares davantage", function()
	local sim = newSim()
	local income = GameConfig.Tree.Kinds.basic.CoinsPerSecond
	run(sim, 20)
	check(math.abs(sim.data.coins - 20 * income) < 0.01, `{sim.data.coins} pièces en 20 s`)
	local basic = Economy.treeIncome(sim.data, "basic", 1)
	check(Economy.treeIncome(sim.data, "rare", 1) > basic, "l'arbre rare ne rapporte pas plus")
	sim.data.crystals = 2
	check(Economy.income(sim.data) > income, "les cristaux n'augmentent pas les pièces")
	table.clear(sim.data.trees)
	local before = sim.data.coins
	run(sim, 10)
	check(sim.data.coins == before, "des pièces sans arbre")
	return `{income} pièce(s) par seconde pour l'arbre basique`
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
	local fromTree = Economy.income(sim.data) * ticks * 0.1
	check(sim.data.coins - coins <= fromTree + 0.01, "des pièces en posant des blocs")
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

suite:test("dix planètes, de plus en plus grandes, et pas de décollage après la dixième", function()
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
	check(lastSim:isComplete() and not lastSim:rebirth(), "décollage après la planète 10")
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

return suite
