--!strict
-- Les arbres : chute des feuilles et des graines, plantation, retrait, achat de graines et
-- arbre basique offert quand le joueur n'a plus rien à faire pousser.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local Economy = require(script.Parent.Economy)
local Loot = require(script.Parent.Loot)
local PlayerData = require(script.Parent.PlayerData)
local SimCore = require(script.Parent.SimCore)
local Store = require(script.Parent.Store)
local StoreConfig = require(script.Parent.Parent.Config.StoreConfig)

type Sim = SimCore.Sim

local TreeRules = {}

-- La planète où le joueur plante : la planète terminée qu'il visite, sinon celle en cours.
local function plot(sim: Sim): (number, { PlayerData.Tree })
	local visit = sim.visit
	if visit then
		return visit.past.planet, visit.past.trees
	end
	return sim.data.planet, sim.data.trees
end

local function changed(sim: Sim)
	sim.occupied = nil
	SimCore.emit(sim, { type = "trees" })
	SimCore.emit(sim, { type = "inventory" })
end

-- Les tuiles de la planète à portée d'un arbre, posées ou non (calculées une fois par place).
local function reach(sim: Sim, tree: PlayerData.Tree): { number }
	local list = sim.reach[tree.tile]
	if not list then
		list = {}
		local center = SimCore.tileCenter(sim, tree.tile)
		local radius = GameConfig.Tree.Kinds[tree.kind].DropRadius * PlanetCatalog.stretch(sim.surface.tilesPerEdge)
		local limit = math.cos(radius / sim.surface.radius)
		for tile = 1, sim.surface.totalCount do
			if SimCore.tileCenter(sim, tile):Dot(center) >= limit then
				table.insert(list, tile)
			end
		end
		sim.reach[tree.tile] = list
	end
	return list
end

-- Fait tomber une feuille sous un arbre, s'il y a de la place autour de lui. `value` : feuilles
-- qu'elle représente (1 par défaut).
function TreeRules.dropLeaf(sim: Sim, tree: PlayerData.Tree, value: number?): boolean
	local occupied = SimCore.occupied(sim)
	local candidates = {}
	for _, tile in reach(sim, tree) do
		if sim.surface.placed[tile] and not occupied[tile] then
			table.insert(candidates, tile)
		end
	end
	if #candidates == 0 then
		return false
	end
	local tile = candidates[sim.random:NextInteger(1, #candidates)]
	local n = sim.surface.tilesPerEdge
	local faceIndex, i, j = CubeSphere.fromId(tile, n)
	local up = CubeSphere.direction(faceIndex, i + sim.random:NextNumber(0.2, 0.8), j + sim.random:NextNumber(0.2, 0.8), n)
	local leaf = { id = sim.nextLeafId, up = up, value = value or 1 }
	sim.nextLeafId += 1
	sim.leaves[leaf.id] = leaf
	sim.leafCount += leaf.value -- le maximum au sol se compte en feuilles, pas en objets
	SimCore.emit(sim, { type = "leaf", id = leaf.id, up = up, value = leaf.value })
	return true
end

-- Combien de feuilles vaut chacune de celles qui tombent d'un arbre qui en donne `rate` par
-- seconde : assez pour qu'il n'en tombe pas plus de `LeavesPerSecond` par seconde.
function TreeRules.pieceValue(rate: number): number
	return math.max(1, math.ceil(rate / GameConfig.Tree.LeavesPerSecond - 1e-9))
end

-- Les graines ne sont liées à aucune planète : on les plante où l'on veut.
function TreeRules.addSeeds(data: PlayerData.Data, seed: string, count: number)
	local total = (data.seeds[seed] or 0) + count
	data.seeds[seed] = if total > 0 then total else nil
end

function TreeRules.seedCount(data: PlayerData.Data, seed: string): number
	return data.seeds[seed] or 0
end

-- Chaque feuille tombée peut faire tomber une graine, qui va dans l'inventaire. Une feuille qui
-- en vaut `value` a les chances de `value` feuilles (une graine au plus).
function TreeRules.rollSeed(sim: Sim, tree: PlayerData.Tree, planet: number, value: number?)
	local chance = LootConfig.Drop.Chance
		* PlanetCatalog.boost(planet, "seeds")
	chance = 1 - (1 - math.min(chance, 1)) ^ (value or 1)
	if sim.random:NextNumber() >= chance then
		return
	end
	local level = Economy.levelOf(sim.data, tree)
	local seed = Loot.pick(Loot.dropOutcomes(tree.kind, level, sim.data.bestPlanet), sim.random).key
	TreeRules.addSeeds(sim.data, seed, 1)
	SimCore.emit(sim, { type = "seed", seed = seed, tile = tree.tile, visit = planet ~= sim.data.planet })
	SimCore.emit(sim, { type = "inventory" })
end

function TreeRules.step(sim: Sim, dt: number)
	local data = sim.data
	local speed = Economy.leafSpeed(data)
	local cap = Economy.groundLeafCap(#data.trees)
	local ready: { PlayerData.Tree } = {}
	local values: { number } = {}
	for _, tree in data.trees do
		local rate = speed * Economy.leafRate(tree.kind, Economy.levelOf(data, tree))
		local value = TreeRules.pieceValue(rate)
		local work = (sim.treeTimers[tree.id] or 0) + dt * rate / value
		sim.treeTimers[tree.id] = work
		if work >= 1 - 1e-9 then
			table.insert(ready, tree)
			table.insert(values, value)
		end
	end
	-- Les arbres prêts font tomber leurs feuilles chacun à son tour, en commençant par un autre
	-- à chaque pas : les places libres au sol sont partagées (sinon le premier arbre de la liste
	-- les prendrait toutes). Une feuille qui ne trouve pas de place est perdue, comme avant.
	local count = #ready
	if count == 0 then
		return
	end
	sim.treeTurn += 1
	local dropped = true
	while dropped do
		dropped = false
		for k = 0, count - 1 do
			local index = (sim.treeTurn + k) % count + 1
			local tree = ready[index]
			local work = sim.treeTimers[tree.id]
			if work >= 1 - 1e-9 then
				sim.treeTimers[tree.id] = work - 1
				dropped = true
				if sim.leafCount < cap and TreeRules.dropLeaf(sim, tree, values[index]) then
					TreeRules.rollSeed(sim, tree, data.planet, values[index])
				end
			end
		end
	end
end

-- Un joueur qui n'a plus rien à faire pousser sur sa planète reçoit un arbre basique.
function TreeRules.ensureTree(sim: Sim)
	local data = sim.data
	if #data.trees > 0 then
		return
	end
	for _, stored in data.storedTrees do
		-- L'arbre unique se replante partout.
		if PlayerData.sameHome(stored.planet, data.planet) or stored.kind == "unique" then
			return
		end
	end
	if data.voidSeeds > 0 and not sim.restricted then
		return
	end
	for _, count in data.seeds do
		if count > 0 then
			return
		end
	end
	table.insert(data.storedTrees, { id = data.nextTreeId, kind = "basic", planet = data.planet, growth = 0 })
	data.nextTreeId += 1
	SimCore.notice(sim, "notice.freeTree")
	SimCore.emit(sim, { type = "inventory" })
end

local function pay(sim: Sim, price: number): boolean
	if sim.data.coins < price then
		SimCore.notice(sim, "notice.coins")
		return false
	end
	sim.data.coins -= price
	return true
end

-- Achat d'une graine, plantable partout : au hasard (`seed` est un type de graine), ou,
-- pour les joueurs sans tirage au sort, d'une rareté choisie (`seed` est une rareté).
-- `count` : 1 ou `LootConfig.Batch` graines, payées ensemble (toutes ou aucune).
function TreeRules.buy(sim: Sim, seed: string, count: number?): boolean
	local amount = count or 1
	if amount ~= 1 and amount ~= LootConfig.Batch then
		return false
	end
	local price: number? = nil
	if sim.restricted then
		price = if Loot.rank(seed) > 0 then Economy.directSeedPrice(seed, sim.data.bestPlanet) else nil
	else
		local tier = Loot.tier(seed)
		if tier and not Loot.unlocked(seed, sim.data.bestPlanet) then
			SimCore.notice(sim, "notice.tierLocked", { n = tier.Planet })
			return false
		end
		price = if tier then tier.SeedPrice else nil
	end
	if not price or not pay(sim, price * amount) then
		return false
	end
	TreeRules.addSeeds(sim.data, seed, amount)
	if amount == 1 then
		SimCore.notice(sim, "notice.seedBought", { seed = seed })
	else
		SimCore.notice(sim, "notice.seedsBought", { seed = seed, n = amount })
	end
	SimCore.emit(sim, { type = "seedBought", seed = seed }) -- la graine germe sur sa structure
	SimCore.emit(sim, { type = "inventory" })
	return true
end

local function limitReached(sim: Sim): boolean
	local _, trees = plot(sim)
	if #trees >= Economy.treeLimit(sim.data) then
		SimCore.notice(sim, "notice.treeLimit", { max = Economy.treeLimit(sim.data) })
		return true
	end
	return false
end

local function plant(sim: Sim, id: number, tile: number, kind: string, growth: number)
	local _, trees = plot(sim)
	table.insert(trees, { id = id, tile = tile, kind = kind, birth = sim.data.clock - growth })
	changed(sim)
end

-- Dépense la graine (déjà vérifiée) et tire la sorte de l'arbre : c'est ici que se décide sa
-- rareté.
local function roll(sim: Sim, seed: string): string
	local data = sim.data
	if seed == StoreConfig.VoidSeed.Key then
		data.voidSeeds -= 1
		return Loot.pick(Store.voidOutcomes(), sim.random).key
	end
	TreeRules.addSeeds(data, seed, -1)
	if Loot.rank(seed) > 0 then
		return seed -- graine d'une rareté choisie
	end
	return Loot.pick(Loot.rarityOutcomes(seed), sim.random).key
end

-- Vrai si le joueur a cette graine et qu'elle peut être plantée.
local function hasSeed(sim: Sim, seed: string): boolean
	local data = sim.data
	if seed == StoreConfig.VoidSeed.Key then
		if sim.restricted then
			SimCore.notice(sim, "notice.voidBlocked") -- gardée, mais pas plantable
			return false
		end
		return data.voidSeeds >= 1
	end
	return TreeRules.seedCount(data, seed) >= 1 and (Loot.rank(seed) > 0 or Loot.tier(seed) ~= nil)
end

-- Plante une graine (sur n'importe quelle planète), ou une graine du vide : c'est ici que se
-- décide la rareté de l'arbre.
function TreeRules.plantSeed(sim: Sim, seed: string, tile: number, playerUp: Vector3?, anywhere: boolean?): boolean
	local data = sim.data
	if not hasSeed(sim, seed) or limitReached(sim) then
		return false
	end
	if not SimCore.canPlaceAt(sim, tile, GameConfig.Tree.Kinds.basic.Obstacle, playerUp, anywhere) then
		return false
	end
	local kind = roll(sim, seed)
	local id = data.nextTreeId
	data.nextTreeId += 1
	plant(sim, id, tile, kind, 0)
	SimCore.emit(sim, { type = "planted", kind = kind, tile = tile })
	return true
end

-- Rang d'un arbre : basique 0, puis de commun à céleste, l'arbre unique au-dessus de tout.
function TreeRules.rank(kind: string): number
	if kind == "unique" then
		return #LootConfig.Rarities + 1
	end
	return Loot.rank(kind)
end

-- L'arbre le plus faible d'une liste : le moins rare, et à rareté égale le plus jeune.
function TreeRules.weakestOf(trees: { PlayerData.Tree }): PlayerData.Tree?
	local worst: PlayerData.Tree? = nil
	for _, tree in trees do
		local current = worst
		if not current then
			worst = tree
		else
			local mine, theirs = TreeRules.rank(tree.kind), TreeRules.rank(current.kind)
			if mine < theirs or (mine == theirs and tree.birth > current.birth) then
				worst = tree
			end
		end
	end
	return worst
end

-- L'arbre le plus faible là où est le joueur.
function TreeRules.weakest(sim: Sim): PlayerData.Tree?
	local _, trees = plot(sim)
	return TreeRules.weakestOf(trees)
end

-- Remplace l'arbre `target`, à sa place, par un jeune arbre `kind`. L'ancien est détruit.
local function swap(sim: Sim, target: number, kind: string): boolean
	local data = sim.data
	local _, trees = plot(sim)
	local timers = if sim.visit then sim.visit.treeTimers else sim.treeTimers
	for index, tree in trees do
		if tree.id == target then
			local id = data.nextTreeId
			data.nextTreeId += 1
			trees[index] = { id = id, tile = tree.tile, kind = kind, birth = data.clock }
			timers[target] = nil
			if not sim.visit then
				sim.reach[tree.tile] = nil
			end
			changed(sim)
			SimCore.emit(sim, { type = "planted", kind = kind, tile = tree.tile })
			SimCore.notice(sim, "notice.swapped", { kind = kind, old = tree.kind })
			return true
		end
	end
	return false
end

-- Planter alors qu'il n'y a plus de place : la graine est tirée. Plus rare que l'arbre le plus
-- faible, le nouvel arbre peut prendre sa place (tout de suite avec le réglage « échange
-- automatique », sinon le joueur choisit) ; sinon il est perdu.
function TreeRules.plantExtra(sim: Sim, seed: string): boolean
	local data = sim.data
	local _, trees = plot(sim)
	if #trees < Economy.treeLimit(data) or not hasSeed(sim, seed) then
		return false
	end
	local weakest = TreeRules.weakest(sim)
	if not weakest then
		return false
	end
	local kind = roll(sim, seed)
	sim.swapOffer = nil
	SimCore.emit(sim, { type = "inventory" })
	if TreeRules.rank(kind) <= TreeRules.rank(weakest.kind) then
		SimCore.notice(sim, "notice.extraLost", { kind = kind })
		return true
	end
	if data.autoSwap then
		return swap(sim, weakest.id, kind)
	end
	sim.swapOffer = { kind = kind, target = weakest.id }
	SimCore.emit(sim, {
		type = "swapOffer",
		kind = kind,
		old = weakest.kind,
		level = Economy.levelOf(data, weakest),
	})
	return true
end

-- Réponse du joueur à l'échange proposé : oui, l'arbre le plus faible est remplacé ; non, le
-- nouvel arbre est perdu.
function TreeRules.answerSwap(sim: Sim, accept: boolean): boolean
	local offer = sim.swapOffer
	if not offer then
		return false
	end
	sim.swapOffer = nil
	if accept and swap(sim, offer.target, offer.kind) then
		return true
	end
	SimCore.notice(sim, "notice.extraLost", { kind = offer.kind })
	return false
end

-- Replante un arbre de l'inventaire, avec son niveau.
function TreeRules.plantStored(sim: Sim, id: number, tile: number, playerUp: Vector3?, anywhere: boolean?): boolean
	local data = sim.data
	local planet = plot(sim)
	for index, stored in data.storedTrees do
		if stored.id == id then
			if (not PlayerData.sameHome(stored.planet, planet) and stored.kind ~= "unique") or limitReached(sim) then
				return false
			end
			if not SimCore.canPlaceAt(sim, tile, GameConfig.Tree.Kinds[stored.kind].Obstacle, playerUp, anywhere) then
				return false
			end
			table.remove(data.storedTrees, index)
			plant(sim, stored.id, tile, stored.kind, stored.growth)
			return true
		end
	end
	return false
end

-- Les tuiles où un arbre peut pousser sur la planète où est le joueur, les plus proches du
-- composteur d'abord (sur une planète terminée : du départ).
function TreeRules.freeTiles(sim: Sim): { number }
	local visit = sim.visit
	local planet, trees = plot(sim)
	local surface = if visit then visit.surface else sim.surface
	local machines = if visit then {} else sim.data.machines
	local occupied = SimCore.builtTiles(planet, trees, machines)
	local n = surface.tilesPerEdge
	local kind = PlanetCatalog.get(planet)
	local anchor = CubeSphere.refId(kind.Spawn, n)
	for _, machine in machines do
		if machine.tile ~= 0 and SimCore.isComposter(machine.kind) then
			anchor = machine.tile
		end
	end
	local near = CubeSphere.center(anchor, n)
	local list, score = {}, {}
	for tile in surface.placed do
		if not occupied[tile] then
			table.insert(list, tile)
			score[tile] = CubeSphere.center(tile, n):Dot(near)
		end
	end
	table.sort(list, function(a, b)
		return if score[a] ~= score[b] then score[a] > score[b] else a < b
	end)
	return list
end

-- Ce qui reste à planter sur la planète où est le joueur : arbres rangés les plus rares d'abord,
-- puis graines les meilleures d'abord (sans les graines du vide, qu'on plante où l'on veut).
local function toPlant(sim: Sim): { { stored: number?, seed: string? } }
	local data = sim.data
	local planet = plot(sim)
	local stored = {}
	for _, tree in data.storedTrees do
		if PlayerData.sameHome(tree.planet, planet) then
			table.insert(stored, tree)
		end
	end
	table.sort(stored, function(a, b)
		return if Loot.rank(a.kind) ~= Loot.rank(b.kind) then Loot.rank(a.kind) > Loot.rank(b.kind) else a.id < b.id
	end)
	local list = {}
	for _, tree in stored do
		table.insert(list, { stored = tree.id })
	end
	local seeds = {}
	for seed, count in data.seeds do
		if count > 0 then
			table.insert(seeds, seed)
		end
	end
	local function quality(seed: string): number
		for index, tier in LootConfig.Tiers do
			if tier.Key == seed then
				return index
			end
		end
		return 10 + Loot.rank(seed)
	end
	table.sort(seeds, function(a, b)
		return quality(a) > quality(b)
	end)
	for _, seed in seeds do
		for _ = 1, TreeRules.seedCount(data, seed) do
			table.insert(list, { seed = seed })
		end
	end
	return list
end

-- La meilleure graine qu'on peut tirer sans place (pas les graines du vide).
local function nextExtraSeed(sim: Sim): string?
	for _, item in toPlant(sim) do
		local seed = item.seed
		if seed and (Loot.rank(seed) > 0 or Loot.tier(seed) ~= nil) then
			return seed
		end
	end
	return nil
end

local function stopExtra(sim: Sim, tell: boolean)
	local run = sim.extraRun
	if not run then
		return
	end
	sim.extraRun = nil
	SimCore.emit(sim, { type = "extraRun", on = false })
	if tell then
		SimCore.notice(sim, "notice.extraDone", { n = run.done })
	end
end

-- Planète pleine : les graines sont tirées une par une, les meilleures d'abord (voir
-- `stepExtra`). Chacune passe par `plantExtra` : échange automatique s'il est activé, sinon
-- l'échange est proposé et la suite attend la réponse.
function TreeRules.startExtra(sim: Sim): boolean
	local planet, trees = plot(sim)
	if sim.extraRun or #trees < Economy.treeLimit(sim.data) or not nextExtraSeed(sim) then
		return false
	end
	sim.extraRun = { wait = 0, planet = planet, visit = sim.visit ~= nil, done = 0 }
	SimCore.emit(sim, { type = "extraRun", on = true })
	SimCore.notice(sim, "notice.extraStart")
	return true
end

-- Une graine tirée toutes les `GameConfig.Tree.ExtraDelay` secondes. S'arrête quand il n'y a
-- plus de graine, qu'une place s'est libérée ou que le joueur a changé de planète.
function TreeRules.stepExtra(sim: Sim, dt: number)
	local run = sim.extraRun
	if not run then
		return
	end
	local planet, trees = plot(sim)
	if run.planet ~= planet or run.visit ~= (sim.visit ~= nil) then
		stopExtra(sim, false)
		return
	end
	if sim.swapOffer then
		return -- en attente de la réponse du joueur
	end
	run.wait -= dt
	if run.wait > 0 then
		return
	end
	run.wait = GameConfig.Tree.ExtraDelay
	local seed = nextExtraSeed(sim)
	if not seed or #trees < Economy.treeLimit(sim.data) or not TreeRules.plantExtra(sim, seed) then
		stopExtra(sim, true)
		return
	end
	run.done += 1
end

-- « Planter tout » : plante tout ce qui peut l'être, jusqu'à la limite d'arbres, sur les
-- meilleures cases libres. Renvoie le nombre d'arbres plantés. Planète pleine avec des graines
-- en trop : elles sont tirées une par une (tout de suite avec l'échange automatique, sinon après
-- l'accord du joueur, événement « extraAsk »). Pendant ce temps, le bouton arrête.
function TreeRules.plantAll(sim: Sim): number
	if sim.extraRun then
		stopExtra(sim, true)
		return 0
	end
	local planted = 0
	local _, trees = plot(sim)
	local n = (if sim.visit then sim.visit.surface else sim.surface).tilesPerEdge
	local machines = if sim.visit then {} else sim.data.machines
	for _, item in toPlant(sim) do
		if #trees >= Economy.treeLimit(sim.data) then
			if not nextExtraSeed(sim) then
				if planted == 0 then
					SimCore.notice(sim, "notice.treeLimit", { max = Economy.treeLimit(sim.data) })
				end
			elseif sim.data.autoSwap then
				TreeRules.startExtra(sim)
			else
				SimCore.emit(sim, { type = "extraAsk" })
			end
			break
		end
		local done = false
		for _, tile in TreeRules.freeTiles(sim) do
			if not SimCore.crowded(n, trees, machines, tile) then
				done = if item.stored
					then TreeRules.plantStored(sim, item.stored, tile, nil, true)
					else TreeRules.plantSeed(sim, item.seed :: string, tile, nil, true)
				break
			end
		end
		if not done then
			if planted == 0 then
				SimCore.notice(sim, "notice.noRoom")
			end
			break
		end
		planted += 1
	end
	if planted > 0 then
		SimCore.notice(sim, "notice.plantedAll", { n = planted })
	end
	return planted
end

-- Enlève un arbre : un arbre basique est détruit, les autres vont dans l'inventaire.
function TreeRules.remove(sim: Sim, id: number): boolean
	local data = sim.data
	local planet, trees = plot(sim)
	local timers = if sim.visit then sim.visit.treeTimers else sim.treeTimers
	for index, tree in trees do
		if tree.id == id then
			table.remove(trees, index)
			timers[id] = nil
			if tree.kind ~= "basic" then
				table.insert(data.storedTrees, {
					id = tree.id,
					kind = tree.kind,
					planet = planet,
					growth = data.clock - tree.birth,
				})
			end
			changed(sim)
			TreeRules.ensureTree(sim)
			return true
		end
	end
	return false
end

return TreeRules
