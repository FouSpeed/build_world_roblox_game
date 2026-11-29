--!strict
-- Gains hors ligne : pendant l'absence (4 h au plus, 12 h avec le pass), arbres, machines et
-- animaux produisent à 50 % (davantage avec l'amélioration de la Perle), planètes terminées
-- comprises. La construction s'arrête à 99 %, aucune graine ne tombe, et les arbres de toutes
-- les planètes montent de niveau. Le boost n'agit pas et son temps ne s'écoule pas. Calculé
-- d'un coup au retour, sans rejouer chaque instant.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local AnimalRules = require(script.Parent.AnimalRules)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)
local Store = require(script.Parent.Store)
local TreeRules = require(script.Parent.TreeRules)
local Visit = require(script.Parent.Visit)

type Sim = SimCore.Sim

export type Summary = {
	seconds: number,
	maxSeconds: number, -- durée comptée au plus pour ce joueur
	efficiency: number, -- part de la production normale gardée
	coins: number,
	leaves: number,
	blocks: number,
	tiles: number,
	resources: { [string]: number }, -- ressource arrivée sur les planètes terminées
}

local Offline = {}

-- Débit de toutes les machines posées d'un rôle.
local function machineRate(sim: Sim, role: string): number
	local total = 0
	for _, machine in sim.data.machines do
		local matches = machine.kind == role or (role == "composter" and SimCore.isComposter(machine.kind))
		if machine.tile ~= 0 and matches then
			total += Economy.machineRate(machine.kind, machine.level)
		end
	end
	return total
end

-- Pose `count` blocs sur les emplacements les plus proches des poseurs.
local function build(sim: Sim, count: number)
	local sources = {}
	for _, machine in sim.data.machines do
		if machine.tile ~= 0 and machine.kind == "placer" then
			table.insert(sources, SimCore.tileCenter(sim, machine.tile))
		end
	end
	for _, worker in sim.workers do
		if worker.role == "placer" then
			table.insert(sources, worker.up)
		end
	end
	for index = 1, count do
		local tile = SimCore.nearestFrontier(sim, sources[(index - 1) % #sources + 1])
		if not tile then
			return
		end
		SimCore.placeTile(sim, tile, "offline")
	end
end

-- `seconds` : durée de l'absence. Renvoie ce qui a été gagné.
function Offline.apply(sim: Sim, seconds: number): Summary
	local rules = GameConfig.Offline
	local data = sim.data
	local maxSeconds = Store.offlineSeconds(data)
	local duration = math.clamp(seconds, 0, maxSeconds)
	-- Le boost est mis de côté le temps du calcul (rien ici ne rend la main).
	local boost = data.boost
	data.boost = 0
	local speed = Economy.speed(data)
	local leafSpeed = Economy.leafSpeed(data)
	local efficiency = Economy.offlineEfficiency(data)
	local growth = Economy.growthSpeed(data)

	-- Arbres : les niveaux montent pendant l'absence, donc on avance par tranches.
	local coins, leaves = 0, 0
	local resources: { [string]: number } = {}
	local chunks = math.max(1, math.ceil(duration / rules.ChunkSeconds))
	local step = duration / chunks
	for index = 1, chunks do
		local clock = data.clock + (index - 0.5) * step * growth
		coins += Economy.income(data, clock) * step * efficiency
		for key, amount in Visit.produce(data, step * efficiency, clock) do
			resources[key] = (resources[key] or 0) + amount
		end
		for _, tree in data.trees do
			local rate = Economy.leafRate(tree.kind, Economy.levelOf(data, tree, clock))
			leaves += rate * leafSpeed * step * efficiency
		end
	end
	data.clock += duration * growth
	data.coins += coins

	-- Temps de travail utile des machines et des animaux.
	local worked = duration * efficiency * speed

	local collectors = (machineRate(sim, "collector") + AnimalRules.roleRate(data, "collector"))
		* Economy.pickupFactor(data)
	local collected = math.floor(math.min(leaves, collectors * worked))
	data.hopper += collected

	local composters = machineRate(sim, "composter")
	if composters > 0 then
		composters = (composters + AnimalRules.roleRate(data, "recycler")) * Economy.recycleFactor(data)
	end
	local processed = math.floor(math.min(data.hopper, composters * worked))
	data.hopper -= processed
	data.compost += processed
	local before = data.blocks
	SimCore.makeBlocks(sim)
	local blocks = data.blocks - before

	local placers = (machineRate(sim, "placer") + AnimalRules.roleRate(data, "placer")) * Economy.buildFactor(data)
	local limit = math.floor(sim.surface.totalCount * rules.BuildLimit)
	local room = math.max(0, limit - sim.surface.placedCount)
	local tiles = math.floor(math.min(data.blocks, placers * worked, room))
	if tiles > 0 then
		build(sim, tiles)
	end

	-- Les feuilles que personne n'a ramassées attendent au sol, dans la limite habituelle.
	local waiting = math.min(math.floor(leaves - collected), Economy.groundLeafCap(#data.trees) - sim.leafCount)
	for index = 1, waiting do
		if #data.trees > 0 then
			TreeRules.dropLeaf(sim, data.trees[(index - 1) % #data.trees + 1])
		end
	end

	for key, amount in resources do
		resources[key] = math.floor(amount)
	end
	data.boost = boost
	return {
		seconds = duration,
		maxSeconds = maxSeconds,
		efficiency = efficiency,
		coins = math.floor(coins),
		leaves = collected,
		blocks = blocks,
		tiles = tiles,
		resources = resources,
	}
end

return Offline
