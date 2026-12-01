--!strict
-- Les planètes terminées : leurs arbres produisent la ressource de la planète, qui attend au
-- sol, sans plafond. Quand le joueur y retourne, elle est répartie dans des sacs qu'il ramasse
-- en marchant, avec l'aide de ses ramasseurs ; ses arbres peuvent aussi faire tomber des
-- graines. Planter et enlever des arbres : voir TreeRules.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local AnimalRules = require(script.Parent.AnimalRules)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)
local SimCore = require(script.Parent.SimCore)
local Store = require(script.Parent.Store)
local TreeRules = require(script.Parent.TreeRules)

type Sim = SimCore.Sim
type Pile = SimCore.Pile

local Visit = {}

-- Fait arriver sur chaque planète terminée la ressource produite pendant `seconds` secondes ;
-- renvoie les quantités par ressource.
function Visit.produce(data: PlayerData.Data, seconds: number, clock: number?): { [string]: number }
	local produced: { [string]: number } = {}
	for _, past in data.history do
		local amount = Economy.resourceRate(data, past.planet, past.trees, clock) * seconds
		if amount > 0 then
			past.waiting += amount
			local key = PlanetCatalog.get(past.planet).Resource
			produced[key] = (produced[key] or 0) + amount
		end
	end
	return produced
end

local function emitPile(sim: Sim, pile: Pile)
	SimCore.emit(sim, { type = "pile", id = pile.id, up = pile.up, amount = pile.amount })
end

-- Un endroit au hasard, sur une tuile libre.
local function randomSpot(sim: Sim, visit: SimCore.Visit, occupied: { [number]: boolean }): Vector3
	local n = visit.surface.tilesPerEdge
	local tile = sim.random:NextInteger(1, visit.surface.totalCount)
	while occupied[tile] do
		tile = tile % visit.surface.totalCount + 1
	end
	local faceIndex, i, j = CubeSphere.fromId(tile, n)
	return CubeSphere.direction(faceIndex, i + sim.random:NextNumber(0.2, 0.8), j + sim.random:NextNumber(0.2, 0.8), n)
end

-- Met dans des sacs la ressource arrivée au sol : de nouveaux sacs tant qu'il y a de la
-- place, sinon un sac existant grossit.
function Visit.sync(sim: Sim)
	local visit = sim.visit
	if not visit then
		return
	end
	local missing = math.floor(visit.past.waiting + 1e-6) - visit.shown
	if missing <= 0 then
		return
	end
	visit.shown += missing
	local room = GameConfig.Resource.MaxPiles - visit.pileCount
	if room > 0 then
		local count = math.min(room, missing)
		local occupied = SimCore.builtTiles(visit.past.planet, visit.past.trees, {})
		for index = 1, count do
			local amount = missing // count + (if index <= missing % count then 1 else 0)
			local pile = { id = visit.nextPileId, up = randomSpot(sim, visit, occupied), amount = amount }
			visit.nextPileId += 1
			visit.piles[pile.id] = pile
			visit.pileCount += 1
			emitPile(sim, pile)
		end
	else
		local list = {}
		for _, pile in visit.piles do
			table.insert(list, pile)
		end
		local pile = list[sim.random:NextInteger(1, #list)]
		pile.amount += missing
		emitPile(sim, pile)
	end
end

-- Ramasse `amount` unités d'un sac. `by` : "player" quand c'est le joueur.
local function take(sim: Sim, visit: SimCore.Visit, pile: Pile, amount: number, by: string?)
	local data = sim.data
	local key = PlanetCatalog.get(visit.past.planet).Resource
	pile.amount -= amount
	visit.shown -= amount
	visit.past.waiting = math.max(0, visit.past.waiting - amount)
	data.resources[key] = (data.resources[key] or 0) + amount
	if pile.amount <= 0 then
		visit.piles[pile.id] = nil
		visit.pileCount -= 1
		SimCore.emit(sim, { type = "pileGone", id = pile.id, by = by })
	else
		emitPile(sim, pile)
	end
end

local function nearestPile(visit: SimCore.Visit, up: Vector3, skip: { [number]: boolean }): Pile?
	local best, bestDot = nil :: Pile?, -2
	for _, pile in visit.piles do
		local dot = pile.up:Dot(up)
		if dot > bestDot and not skip[pile.id] then
			best, bestDot = pile, dot
		end
	end
	return best
end

-- Les ramasseurs vont de sac en sac, une unité par action.
local function stepAnimals(sim: Sim, visit: SimCore.Visit, dt: number)
	AnimalRules.advance(sim, visit.workers, dt, {
		find = function(index, worker)
			local pile = nearestPile(visit, worker.up, AnimalRules.taken(visit.workers, worker, "pile"))
			if not pile then
				return false
			end
			AnimalRules.walk(sim, visit.surface, "visitAnimal", index, worker, "pile", pile.id, pile.up)
			return true
		end,
		arrive = function(worker)
			local pile = worker.target and visit.piles[worker.target]
			if not pile then
				worker.task = "idle"
			elseif worker.charge >= 1 then
				take(sim, visit, pile, 1)
				worker.charge -= 1
				worker.task = "idle"
			end
		end,
		wander = function(index, worker)
			local occupied = SimCore.builtTiles(visit.past.planet, visit.past.trees, {})
			AnimalRules.wander(sim, visit.surface, visit.tiles, occupied, "visitAnimal", index, worker)
		end,
	})
end

function Visit.step(sim: Sim, dt: number, playerUp: Vector3?)
	local visit = sim.visit
	if not visit then
		return
	end
	local data = sim.data

	-- Graines : mêmes chances qu'ailleurs, au rythme des feuilles (qui ne tombent pas ici).
	local speed = Economy.leafSpeed(data)
	for _, tree in visit.past.trees do
		local rate = speed * Economy.leafRate(tree.kind, Economy.levelOf(data, tree))
		local value = TreeRules.pieceValue(rate)
		local work = (visit.treeTimers[tree.id] or 0) + dt * rate / value
		while work >= 1 - 1e-9 do
			work -= 1
			TreeRules.rollSeed(sim, tree, visit.past.planet, value)
		end
		visit.treeTimers[tree.id] = work
	end

	Visit.sync(sim)

	if playerUp then
		local near = {}
		local reach = Store.pickupReach(data)
		for _, pile in visit.piles do
			if visit.surface:distance(pile.up, playerUp) <= reach then
				table.insert(near, pile)
			end
		end
		for _, pile in near do
			take(sim, visit, pile, pile.amount, "player")
		end
	end

	stepAnimals(sim, visit, dt)
end

-- Emmène le joueur sur une planète qu'il a terminée.
function Visit.enter(sim: Sim, planet: number): boolean
	local found: PlayerData.PastPlanet? = nil
	for _, candidate in sim.data.history do
		if candidate.planet == planet then
			found = candidate
		end
	end
	if not found or (sim.visit and sim.visit.past == found) then
		return false
	end
	local past = found :: PlayerData.PastPlanet
	local kind = PlanetCatalog.get(planet)
	local n = kind.TilesPerEdge
	local tiles = table.create(CubeSphere.tileCount(n))
	for tile = 1, CubeSphere.tileCount(n) do
		tiles[tile] = tile
	end
	sim.visit = {
		past = past,
		surface = PlanetSurface.new(kind.Radius, n, tiles),
		tiles = tiles,
		piles = {},
		pileCount = 0,
		shown = 0,
		nextPileId = 1,
		workers = {},
		treeTimers = {},
	}
	AnimalRules.sync(sim)
	Visit.sync(sim)
	SimCore.emit(sim, { type = "visit" })
	SimCore.notice(sim, "notice.visit", { resource = kind.Resource })
	return true
end

-- Le joueur quitte la planète terminée : ce qu'il n'a pas ramassé y reste.
function Visit.leave(sim: Sim): boolean
	if not sim.visit then
		return false
	end
	sim.visit = nil
	AnimalRules.sync(sim)
	SimCore.emit(sim, { type = "visit" })
	return true
end

return Visit
