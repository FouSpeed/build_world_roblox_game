--!strict
-- Les planètes terminées : leurs arbres produisent de la Poussière d'étoile, versée tout de suite
-- au joueur, où qu'il soit. Quand il y retourne, ses arbres peuvent faire tomber des graines.
-- Planter et enlever des arbres : voir TreeRules.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local AnimalRules = require(script.Parent.AnimalRules)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)
local SimCore = require(script.Parent.SimCore)
local TreeRules = require(script.Parent.TreeRules)

type Sim = SimCore.Sim

local Visit = {}

-- Verse au joueur la Poussière d'étoile produite pendant `seconds` secondes par ses planètes
-- terminées ; renvoie la quantité.
function Visit.produce(data: PlayerData.Data, seconds: number, clock: number?): number
	local produced = 0
	for _, past in data.history do
		produced += Economy.resourceRate(data, past.planet, past.trees, clock) * seconds
	end
	data.stardust += produced
	return produced
end

function Visit.step(sim: Sim, dt: number)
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
		treeTimers = {},
	}
	AnimalRules.sync(sim)
	SimCore.emit(sim, { type = "visit" })
	SimCore.notice(sim, "notice.visit")
	return true
end

-- Le joueur quitte la planète terminée.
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
