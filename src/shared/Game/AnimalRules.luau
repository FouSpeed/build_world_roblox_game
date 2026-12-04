--!strict
-- Les animaux : œufs, achat direct, animaux actifs, fusion, et leur travail sur la planète.
-- Ils choisissent seuls leur tâche et s'y rendent à pied. Ils restent sur la planète en cours,
-- même quand le joueur visite une planète terminée.

local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local Economy = require(script.Parent.Economy)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local Loot = require(script.Parent.Loot)
local PlayerData = require(script.Parent.PlayerData)
local SimCore = require(script.Parent.SimCore)
local Store = require(script.Parent.Store)

type Sim = SimCore.Sim
type Worker = SimCore.Worker

-- Ce que font les animaux d'une planète.
export type Duties = {
	find: (index: number, worker: Worker) -> boolean, -- choisit un travail et s'y rend
	arrive: (worker: Worker) -> (), -- sur place
	wander: (index: number, worker: Worker) -> (),
}

local MAX_CHARGE = 1.5 -- actions mises de côté pendant la marche

local AnimalRules = {}

local function activeCount(data: PlayerData.Data, key: string): number
	local count = 0
	for _, active in data.active do
		if active == key then
			count += 1
		end
	end
	return count
end

local function owned(data: PlayerData.Data, key: string): number
	return data.animals[key] or 0
end

-- Ce que le client doit savoir pour montrer les animaux de la planète où est le joueur (aucun
-- sur une planète terminée).
function AnimalRules.state(sim: Sim): { { [string]: any } }
	local list = {}
	if sim.visit then
		return list
	end
	for _, worker in sim.workers do
		table.insert(list, {
			key = worker.key,
			from = worker.up,
			to = worker.to,
			duration = math.max(0, worker.duration - worker.elapsed),
			load = worker.load, -- les feuilles que porte un ramasseur, montrées sur son dos
		})
	end
	return list
end

-- Une place d'arrivée près du départ, différente pour chaque animal.
local function home(planet: number, radius: number, index: number): Vector3
	local kind = PlanetCatalog.get(planet)
	local up = CubeSphere.center(CubeSphere.refId(kind.Spawn, kind.TilesPerEdge), kind.TilesPerEdge)
	local side = up:Cross(Vector3.xAxis).Unit
	local turn = CFrame.fromAxisAngle(up, index * 2.1):VectorToWorldSpace(side)
	return (up + turn * (4 / radius)).Unit
end

-- Les animaux actifs, en gardant les positions de ceux qui étaient déjà au travail.
local function crew(sim: Sim, current: { Worker }, planet: number, radius: number): { Worker }
	local previous = table.clone(current)
	local workers: { Worker } = {}
	local places = Store.maxActive(sim.data)
	for index, key in sim.data.active do
		-- Sans le pass des animaux, les places en plus sont gardées mais ne travaillent pas.
		if index > places then
			break
		end
		local species = PlayerData.parseAnimal(key)
		local role = Loot.parseSpecies(species)
		if not role then
			continue
		end
		local kept: Worker? = nil
		for position, worker in previous do
			if worker.key == key then
				kept = table.remove(previous, position)
				break
			end
		end
		if not kept then
			local up = home(planet, radius, index)
			kept = {
				key = key,
				role = role,
				up = up,
				from = up,
				to = up,
				duration = 0,
				elapsed = 0,
				task = "idle",
				target = nil,
				charge = 0,
				load = 0,
				pause = 0,
			}
		end
		table.insert(workers, kept :: Worker)
	end
	-- Un ramasseur qui s'arrête de travailler vide ce qu'il porte au composteur.
	for _, worker in previous do
		sim.data.hopper += worker.load
	end
	return workers
end

-- Aligne les animaux au travail sur la liste des animaux actifs.
function AnimalRules.sync(sim: Sim)
	sim.workers = crew(sim, sim.workers, sim.data.planet, sim.surface.radius)
	SimCore.emit(sim, { type = "animals" })
end

local function changed(sim: Sim)
	SimCore.emit(sim, { type = "inventory" })
	AnimalRules.sync(sim)
end

-- Le meilleur animal du joueur (le plus rapide), celui qui le suit sur l'île ; nil s'il n'en a
-- aucun. À égalité, toujours le même.
function AnimalRules.best(data: PlayerData.Data): string?
	local best: string? = nil
	local bestRate = -math.huge
	for key, count in data.animals do
		if count > 0 then
			local rate = Economy.animalRate(key)
			if rate > bestRate or (rate == bestRate and best and key < best) then
				best, bestRate = key, rate
			end
		end
	end
	return best
end

-- Les meilleurs animaux à mettre au travail : le plus fort de chaque rôle d'abord (ramasser,
-- poser), puis les plus forts qui restent.
function AnimalRules.bestTeam(data: PlayerData.Data): { string }
	local keys = {}
	for key, count in data.animals do
		for _ = 1, count do
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		local first, second = Economy.animalRate(a), Economy.animalRate(b)
		return if first ~= second then first > second else a < b
	end)
	local places = Store.maxActive(data)
	local team, used, taken = {}, {}, {}
	for index, key in keys do
		local role = Loot.parseSpecies((PlayerData.parseAnimal(key)))
		if role and not used[role] and #team < places then
			used[role] = true
			taken[index] = true
			table.insert(team, key)
		end
	end
	for index, key in keys do
		if not taken[index] and #team < places then
			table.insert(team, key)
		end
	end
	table.sort(team, function(a, b)
		local first, second = Economy.animalRate(a), Economy.animalRate(b)
		return if first ~= second then first > second else a < b
	end)
	return team
end

-- Met au travail les meilleurs animaux. Faux si rien n'a changé.
function AnimalRules.equipBest(sim: Sim): boolean
	local data = sim.data
	local team = AnimalRules.bestTeam(data)
	local current = {}
	for index = 1, math.min(#data.active, Store.maxActive(data)) do
		table.insert(current, data.active[index])
	end
	table.sort(current)
	local wanted = table.clone(team)
	table.sort(wanted)
	if table.concat(current, ",") == table.concat(wanted, ",") then
		return false
	end
	data.active = team
	changed(sim)
	return true
end

-- Fusionne tout ce qui peut l'être, puis remet les meilleurs au travail. Renvoie le nombre de
-- fusions.
function AnimalRules.fuseAll(sim: Sim): number
	local total = 0
	local merged = true
	while merged do
		merged = false
		local keys = {}
		for key in sim.data.animals do
			table.insert(keys, key)
		end
		table.sort(keys)
		for _, key in keys do
			if AnimalRules.fuse(sim, key) then
				total += 1
				merged = true
			end
		end
	end
	if total > 0 then
		AnimalRules.equipBest(sim)
	end
	return total
end

local function add(sim: Sim, species: string)
	local data = sim.data
	local key = PlayerData.animalKey(species, 0)
	data.animals[key] = owned(data, key) + 1
	-- Un nouvel animal se met au travail tout seul s'il fait partie des meilleurs.
	if not AnimalRules.equipBest(sim) then
		changed(sim)
	end
end

local function pay(sim: Sim, price: number): boolean
	if sim.data.coins < price then
		SimCore.notice(sim, "notice.coins")
		return false
	end
	sim.data.coins -= price
	return true
end

local function speciesRank(species: string): number
	local _, rarity = Loot.parseSpecies(species)
	return if rarity then Loot.rank(rarity) else 0
end

-- Ouvre `count` œufs (1 ou `LootConfig.Batch`), payés ensemble : tous ou aucun. Refusé aux
-- joueurs sans tirage au sort. Un seul événement : `species` est le plus rare, `all` la liste.
function AnimalRules.buyEgg(sim: Sim, tierKey: string, count: number?): boolean
	local amount = count or 1
	local tier = Loot.tier(tierKey)
	if tier and not Loot.unlocked(tierKey, sim.data.bestPlanet) then
		SimCore.notice(sim, "notice.tierLocked", { n = tier.Planet })
		return false
	end
	if
		not tier
		or sim.restricted
		or (amount ~= 1 and amount ~= LootConfig.Batch)
		or not pay(sim, tier.EggPrice * amount)
	then
		return false
	end
	local data = sim.data
	local all: { string } = {}
	local best: string? = nil
	local anyGuaranteed = false
	for _ = 1, amount do
		local opened = data.eggs[tierKey] or 0
		local guaranteed = Loot.isGuaranteed(opened)
		local outcome = Loot.pick(Loot.eggOutcomes(tierKey, guaranteed, data.eggsTotal == 0), sim.random)
		data.eggs[tierKey] = opened + 1
		data.eggsTotal += 1
		add(sim, outcome.key)
		table.insert(all, outcome.key)
		anyGuaranteed = anyGuaranteed or guaranteed
		if not best or speciesRank(outcome.key) > speciesRank(best) then
			best = outcome.key
		end
	end
	SimCore.emit(sim, {
		type = "hatched",
		species = best,
		all = if amount > 1 then all else nil,
		guaranteed = anyGuaranteed,
		tier = tierKey,
	})
	return true
end

-- Ouverture demandée par le joueur : refusée tant que les œufs précédents n'ont pas éclos.
function AnimalRules.openEggs(sim: Sim, tierKey: string, count: number?): boolean
	if sim.eggCooldown > 0 or not AnimalRules.buyEgg(sim, tierKey, count) then
		return false
	end
	sim.eggCooldown = LootConfig.HatchSeconds
	return true
end

-- Achat direct d'un animal choisi, pour les joueurs sans tirage au sort.
function AnimalRules.buyDirect(sim: Sim, species: string): boolean
	local _, rarity = Loot.parseSpecies(species)
	if not rarity or not sim.restricted then
		return false
	end
	local price = Economy.directAnimalPrice(rarity, sim.data.bestPlanet)
	if not price or not pay(sim, price) then
		return false
	end
	add(sim, species)
	SimCore.emit(sim, { type = "hatched", species = species, direct = true })
	return true
end

function AnimalRules.equip(sim: Sim, key: string): boolean
	local data = sim.data
	if activeCount(data, key) >= owned(data, key) then
		return false
	end
	local places = Store.maxActive(data)
	if #data.active >= places then
		SimCore.notice(sim, "notice.activeFull", { max = places })
		return false
	end
	table.insert(data.active, key)
	changed(sim)
	return true
end

function AnimalRules.unequip(sim: Sim, index: number): boolean
	if not sim.data.active[index] then
		return false
	end
	table.remove(sim.data.active, index)
	changed(sim)
	return true
end

-- Trois animaux identiques avec autant d'étoiles en deviennent un avec une étoile de plus.
function AnimalRules.fuse(sim: Sim, key: string): boolean
	local data = sim.data
	local species, stars = PlayerData.parseAnimal(key)
	local count = owned(data, key)
	if stars >= AnimalConfig.MaxStars or count < AnimalConfig.FusionCount then
		return false
	end
	local left = count - AnimalConfig.FusionCount
	data.animals[key] = if left > 0 then left else nil
	local better = PlayerData.animalKey(species, stars + 1)
	data.animals[better] = owned(data, better) + 1
	-- Les animaux fusionnés qui travaillaient laissent leur place au nouveau.
	for index = #data.active, 1, -1 do
		if data.active[index] == key and activeCount(data, key) > left then
			if activeCount(data, better) < owned(data, better) then
				data.active[index] = better
			else
				table.remove(data.active, index)
			end
		end
	end
	changed(sim)
	SimCore.emit(sim, { type = "fused", species = species, stars = stars + 1 })
	return true
end

-- Envoie un animal vers `to` et prévient le client par l'événement `event`.
function AnimalRules.walk(
	sim: Sim,
	surface: PlanetSurface.Surface,
	event: string,
	index: number,
	worker: Worker,
	task: string,
	target: number?,
	to: Vector3
)
	worker.task = task
	worker.target = target
	worker.from = worker.up
	worker.to = to
	worker.elapsed = 0
	-- Le boost les fait aussi marcher plus vite, sinon le trajet annulerait son effet.
	local speed = AnimalConfig.WalkSpeed * PlanetCatalog.stretch(surface.tilesPerEdge) * Store.boostFactor(sim.data)
	worker.duration = surface:distance(worker.up, to) / speed
	SimCore.emit(sim, {
		type = event,
		index = index,
		from = worker.from,
		to = to,
		duration = worker.duration,
		load = (worker :: any).load, -- feuilles portées (ramasseur), nil pour une créature
	})
end

-- Les cibles déjà choisies par les autres animaux.
function AnimalRules.taken(workers: { Worker }, worker: Worker, task: string): { [number]: boolean }
	local set: { [number]: boolean } = {}
	for _, other in workers do
		if other ~= worker and other.task == task and other.target then
			set[other.target] = true
		end
	end
	return set
end

local function walk(sim: Sim, index: number, worker: Worker, task: string, target: number?, to: Vector3)
	AnimalRules.walk(sim, sim.surface, "animal", index, worker, task, target, to)
end

-- Le ramasseur retourne vider ses feuilles au composteur posé le plus proche. Sans composteur
-- posé, elles y vont directement.
local function deliver(sim: Sim, index: number, worker: Worker)
	local best, bestDot = nil :: PlayerData.Machine?, -2
	for _, machine in sim.data.machines do
		if machine.tile ~= 0 and SimCore.isComposter(machine.kind) then
			local dot = SimCore.tileCenter(sim, machine.tile):Dot(worker.up)
			if dot > bestDot then
				best, bestDot = machine, dot
			end
		end
	end
	if not best then
		sim.data.hopper += worker.load
		worker.load = 0
		return
	end
	-- À côté du composteur, chacun de son côté.
	local center = SimCore.tileCenter(sim, best.tile)
	local side = center:Cross(Vector3.yAxis + Vector3.zAxis * 0.3).Unit
	local offset = CFrame.fromAxisAngle(center, index * 2.1):VectorToWorldSpace(side)
	walk(sim, index, worker, "deliver", best.id, (center + offset * (3.2 / sim.surface.radius)).Unit)
end

-- Choisit un travail ; renvoie faux s'il n'y en a pas.
local function findWork(sim: Sim, index: number, worker: Worker): boolean
	local data = sim.data
	if worker.role == "collector" then
		-- Sac plein : retour au composteur. Sinon la feuille la plus proche, et s'il n'y en a
		-- plus, il rapporte ce qu'il porte déjà.
		if worker.load >= AnimalConfig.CarryLeaves then
			deliver(sim, index, worker)
			return true
		end
		local leaf = SimCore.nearestLeaf(sim, worker.up, math.huge, AnimalRules.taken(sim.workers, worker, "leaf"))
		if leaf then
			walk(sim, index, worker, "leaf", leaf.id, leaf.up)
			return true
		end
		if worker.load > 0 then
			deliver(sim, index, worker)
			return true
		end
	elseif worker.role == "placer" then
		if data.blocks >= 1 then
			local tile = SimCore.nearestFrontier(sim, worker.up, AnimalRules.taken(sim.workers, worker, "tile"))
			if tile then
				-- Il s'arrête au bord, juste avant l'emplacement vide.
				local center = SimCore.tileCenter(sim, tile)
				walk(sim, index, worker, "tile", tile, worker.up:Lerp(center, 0.9).Unit)
				return true
			end
		end
	end
	return false
end

-- Une promenade jusqu'à une tuile libre voisine.
function AnimalRules.wander(
	sim: Sim,
	surface: PlanetSurface.Surface,
	tiles: { number },
	occupied: { [number]: boolean },
	event: string,
	index: number,
	worker: Worker
)
	local near = {}
	local limit = math.cos(AnimalConfig.WanderRadius / surface.radius)
	for _, tile in tiles do
		if not occupied[tile] then
			local center = CubeSphere.center(tile, surface.tilesPerEdge)
			if center:Dot(worker.up) >= limit then
				table.insert(near, center)
			end
		end
	end
	if #near > 0 then
		local goal = near[sim.random:NextInteger(1, #near)]
		AnimalRules.walk(sim, surface, event, index, worker, "wander", nil, goal)
	end
end

-- Un animal arrivé fait son travail dès qu'une action est prête.
local function work(sim: Sim, worker: Worker)
	local data = sim.data
	if worker.task == "leaf" then
		local leaf = worker.target and sim.leaves[worker.target]
		if not leaf then
			worker.task = "idle"
		elseif worker.charge >= 1 then
			-- Une feuille à la fois, même quand elle en vaut plusieurs (le reste attend au sol).
			worker.load += SimCore.takeLeaf(sim, leaf, 1)
			worker.charge -= 1
			worker.task = "idle"
		end
	elseif worker.task == "tile" then
		local tile = worker.target
		if not tile or not sim.surface.frontier[tile] or data.blocks < 1 then
			worker.task = "idle"
		elseif worker.charge >= 1 then
			SimCore.placeTile(sim, tile, "animal")
			worker.charge -= 1
			worker.task = "idle"
		end
	elseif worker.task == "deliver" then
		-- Il vide son sac au composteur, même si celui-ci a été rangé entre-temps.
		data.hopper += worker.load
		worker.load = 0
		worker.task = "idle"
	end
end

-- Fait avancer des animaux : leurs actions se rechargent, ils marchent, travaillent ou se
-- promènent. Sur le chemin du composteur, un ramasseur garde son élan pour tout son sac :
-- les allers-retours ne le ralentissent pas.
function AnimalRules.advance(sim: Sim, workers: { Worker }, dt: number, duties: Duties)
	local speed = Economy.speed(sim.data)
	for index, worker in workers do
		local power = Economy.animalPower(sim.data, worker.key)
		local cap = if worker.task == "deliver" then math.max(MAX_CHARGE, AnimalConfig.CarryLeaves) else MAX_CHARGE
		worker.charge = math.min(math.max(cap, worker.charge), worker.charge + dt * speed * power)
		if worker.elapsed < worker.duration then
			worker.elapsed = math.min(worker.duration, worker.elapsed + dt)
			local alpha = worker.elapsed / worker.duration
			worker.up = worker.from:Lerp(worker.to, alpha).Unit
		end
		if worker.task == "wander" or worker.task == "idle" then
			if duties.find(index, worker) then
				continue
			end
			if worker.elapsed >= worker.duration then
				worker.task = "idle"
				worker.pause += dt
				if worker.pause >= AnimalConfig.WanderPause then
					worker.pause = 0
					duties.wander(index, worker)
				end
			end
		elseif worker.elapsed >= worker.duration then
			duties.arrive(worker)
		end
	end
end

-- Les animaux de la planète en cours.
function AnimalRules.step(sim: Sim, dt: number)
	sim.eggCooldown = math.max(0, sim.eggCooldown - dt)
	AnimalRules.advance(sim, sim.workers, dt, {
		find = function(index, worker)
			return findWork(sim, index, worker)
		end,
		arrive = function(worker)
			work(sim, worker)
		end,
		wander = function(index, worker)
			AnimalRules.wander(sim, sim.surface, sim.data.tiles, SimCore.occupied(sim), "animal", index, worker)
		end,
	})
end

-- Puissance totale des animaux actifs d'un rôle.
function AnimalRules.roleRate(data: PlayerData.Data, role: string): number
	local total = 0
	local places = Store.maxActive(data)
	for index, key in data.active do
		if index > places then
			break
		end
		local species = PlayerData.parseAnimal(key)
		if Loot.parseSpecies(species) == role then
			total += Economy.animalRate(key)
		end
	end
	return total
end

return AnimalRules
