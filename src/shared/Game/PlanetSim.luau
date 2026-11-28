--!strict
-- Les règles du jeu pour un joueur : arbres, feuilles, sac, composteurs, machines, tuiles,
-- achats et renaissance. Le serveur l'exécute et décide ; module sans accès au jeu, donc
-- testable seul. La position du joueur est la direction `up` depuis le centre de sa planète
-- (nil s'il n'y est pas).

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local MovementConfig = require(script.Parent.Parent.Config.MovementConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

export type Leaf = { id: number, up: Vector3 }
export type Event = { [string]: any }

type SimData = {
	data: PlayerData.Data,
	surface: PlanetSurface.Surface,
	leaves: { [number]: Leaf },
	leafCount: number,
	events: { Event },
	_random: Random,
	_nextLeafId: number,
	_treeTimers: { number },
	_machineTimers: { [number]: number },
	_compostWork: number,
	_depositBudget: number,
	_buildCooldown: number,
	_bagNoticeCooldown: number,
	_dropTiles: { [number]: { number } },
	_centers: { [number]: Vector3 },
}

local PlanetSim = {}
PlanetSim.__index = PlanetSim

export type Sim = typeof(setmetatable({} :: SimData, PlanetSim))

local function isComposter(kind: string): boolean
	return kind == "basic" or kind == "composter"
end

-- Obstacles au sol : sert au serveur comme au client.
function PlanetSim.obstacles(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine }
): { PlanetSurface.Obstacle }
	local n = PlanetCatalog.Planets[planet].TilesPerEdge
	local list = {}
	for _, tree in trees do
		table.insert(list, { up = CubeSphere.center(tree.tile, n), radius = GameConfig.Tree.Kinds[tree.kind].Obstacle })
	end
	for _, machine in machines do
		if machine.tile ~= 0 then
			table.insert(
				list,
				{ up = CubeSphere.center(machine.tile, n), radius = GameConfig.Machines[machine.kind].Obstacle }
			)
		end
	end
	return list
end

-- Vrai si rien ne peut être posé sur cette tuile (arbre, machine, départ ou portail).
function PlanetSim.isOccupied(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	tile: number
): boolean
	local kind = PlanetCatalog.Planets[planet]
	local n = kind.TilesPerEdge
	if tile == CubeSphere.refId(kind.Spawn, n) or tile == CubeSphere.refId(kind.Portal, n) then
		return true
	end
	for _, tree in trees do
		if tree.tile == tile then
			return true
		end
	end
	for _, machine in machines do
		if machine.tile == tile then
			return true
		end
	end
	return false
end

local function load(self: Sim)
	local data = self.data
	local kind = PlanetCatalog.Planets[data.planet]
	self.surface = PlanetSurface.new(kind.Radius, kind.TilesPerEdge, data.tiles)
	self.leaves = {}
	self.leafCount = 0
	self._treeTimers = {}
	self._machineTimers = {}
	self._compostWork = 0
	self._depositBudget = 0
	self._buildCooldown = 0
	self._dropTiles = {}
	self._centers = {}
end

function PlanetSim.new(data: PlayerData.Data, seed: number?): Sim
	PlayerData.migrate(data)
	local self: Sim = setmetatable({
		data = data,
		events = {},
		_random = if seed then Random.new(seed) else Random.new(),
		_nextLeafId = 1,
		_bagNoticeCooldown = 0,
	} :: any, PlanetSim)
	load(self)
	return self
end

function PlanetSim.kind(self: Sim): PlanetCatalog.PlanetKind
	return PlanetCatalog.Planets[self.data.planet]
end

function PlanetSim.isComplete(self: Sim): boolean
	return self.surface.placedCount >= self.surface.totalCount
end

function PlanetSim.hasNextPlanet(self: Sim): boolean
	return PlanetCatalog.Planets[self.data.planet + 1] ~= nil
end

function PlanetSim.tileCenter(self: Sim, tile: number): Vector3
	local center = self._centers[tile]
	if not center then
		center = CubeSphere.center(tile, self.surface.tilesPerEdge)
		self._centers[tile] = center
	end
	return center
end

function PlanetSim.machine(self: Sim, id: number): PlayerData.Machine?
	for _, machine in self.data.machines do
		if machine.id == id then
			return machine
		end
	end
	return nil
end

function PlanetSim.drain(self: Sim): { Event }
	local events = self.events
	self.events = {}
	return events
end

local function notice(self: Sim, key: string, values: { [string]: any }?)
	table.insert(self.events, { type = "notice", key = key, values = values })
end

local function machinesChanged(self: Sim)
	self._dropTiles = {}
	table.insert(self.events, { type = "machines" })
end

local function advanceTutorial(self: Sim, step: number)
	if self.data.tutorial == step then
		self.data.tutorial = step + 1
	end
end

-- Pour un achat ou une pose : les étapes précédentes sont forcément comprises.
local function skipTutorialTo(self: Sim, step: number)
	self.data.tutorial = math.max(self.data.tutorial, step)
end

local function placeTile(self: Sim, tile: number, by: string)
	local data = self.data
	if not self.surface:addTile(tile) then
		return
	end
	table.insert(data.tiles, tile)
	self._dropTiles = {}
	data.blocks -= 1
	data.xp += GameConfig.Rewards.XpPerTile
	table.insert(self.events, { type = "tile", tile = tile, by = by })
	if PlanetSim.isComplete(self) then
		notice(self, "notice.planetDone")
		if not PlanetSim.hasNextPlanet(self) then
			notice(self, "notice.comingSoon")
		end
	end
end

local function nearestFrontier(self: Sim, up: Vector3): (number?, number)
	local best, bestDot = nil, -2
	for tile in self.surface.frontier do
		local dot = PlanetSim.tileCenter(self, tile):Dot(up)
		if dot > bestDot or (dot == bestDot and best and tile < best) then
			best, bestDot = tile, dot
		end
	end
	if not best then
		return nil, math.huge
	end
	return best, self.surface:distance(PlanetSim.tileCenter(self, best), up)
end

local function nearestLeaf(self: Sim, up: Vector3, radius: number): Leaf?
	local best, bestDistance = nil, radius
	for _, leaf in self.leaves do
		local distance = self.surface:distance(leaf.up, up)
		if distance <= bestDistance then
			best, bestDistance = leaf, distance
		end
	end
	return best
end

local function removeLeaf(self: Sim, leaf: Leaf)
	self.leaves[leaf.id] = nil
	self.leafCount -= 1
	table.insert(self.events, { type = "leafGone", id = leaf.id })
end

local function dropLeaf(self: Sim, tree: PlayerData.Tree)
	local candidates = self._dropTiles[tree.tile]
	if not candidates then
		candidates = {}
		local center = PlanetSim.tileCenter(self, tree.tile)
		local radius = GameConfig.Tree.Kinds[tree.kind].DropRadius
		for _, tile in self.data.tiles do
			if
				self.surface:distance(PlanetSim.tileCenter(self, tile), center) <= radius
				and not PlanetSim.isOccupied(self.data.planet, self.data.trees, self.data.machines, tile)
			then
				table.insert(candidates, tile)
			end
		end
		self._dropTiles[tree.tile] = candidates
	end
	if #candidates == 0 then
		return
	end
	local tile = candidates[self._random:NextInteger(1, #candidates)]
	local n = self.surface.tilesPerEdge
	local faceIndex, i, j = CubeSphere.fromId(tile, n)
	local up = CubeSphere.direction(
		faceIndex,
		i + self._random:NextNumber(0.2, 0.8),
		j + self._random:NextNumber(0.2, 0.8),
		n
	)
	local leaf = { id = self._nextLeafId, up = up }
	self._nextLeafId += 1
	self.leaves[leaf.id] = leaf
	self.leafCount += 1
	table.insert(self.events, { type = "leaf", id = leaf.id, up = up })
end

local function stepTrees(self: Sim, dt: number)
	for index, tree in self.data.trees do
		local interval = GameConfig.Tree.Kinds[tree.kind].DropInterval
		local timer = (self._treeTimers[index] or 0) + dt * Economy.speed(self.data)
		while timer >= interval do
			timer -= interval
			if self.leafCount < GameConfig.Tree.MaxGroundLeaves then
				dropLeaf(self, tree)
			end
		end
		self._treeTimers[index] = timer
	end
end

local function nearComposter(self: Sim, up: Vector3): boolean
	for _, machine in self.data.machines do
		if
			machine.tile ~= 0
			and isComposter(machine.kind)
			and self.surface:distance(PlanetSim.tileCenter(self, machine.tile), up) <= GameConfig.Reach.Composter
		then
			return true
		end
	end
	return false
end

local function stepPlayer(self: Sim, dt: number, up: Vector3)
	local data = self.data

	-- Ramassage des feuilles
	local capacity = Economy.bagCapacity(data)
	self._bagNoticeCooldown = math.max(0, self._bagNoticeCooldown - dt)
	while true do
		local leaf = nearestLeaf(self, up, GameConfig.Reach.Pickup)
		if not leaf then
			break
		end
		if data.leaves >= capacity then
			if self._bagNoticeCooldown == 0 then
				self._bagNoticeCooldown = 8
				notice(self, "notice.bagFull")
			end
			break
		end
		removeLeaf(self, leaf)
		data.leaves += 1
	end
	if data.leaves >= 3 then
		advanceTutorial(self, 1)
	end

	-- Dépôt au composteur
	if data.leaves > 0 and nearComposter(self, up) then
		self._depositBudget += GameConfig.DepositPerSecond * dt
		local moved = math.min(data.leaves, math.floor(self._depositBudget))
		if moved > 0 then
			self._depositBudget -= moved
			data.leaves -= moved
			data.hopper += moved
			advanceTutorial(self, 1)
			advanceTutorial(self, 2)
		end
	else
		self._depositBudget = 0
	end

	-- Remplissage des emplacements fantômes
	self._buildCooldown = math.max(0, self._buildCooldown - dt)
	if data.blocks >= 1 and self._buildCooldown <= 1e-6 then
		local tile, distance = nearestFrontier(self, up)
		if tile and distance <= GameConfig.Reach.Build then
			placeTile(self, tile, "player")
			self._buildCooldown = GameConfig.BuildInterval
			advanceTutorial(self, 3)
		end
	end
end

local function stepMachines(self: Sim, dt: number)
	local data = self.data
	local speed = Economy.speed(data)
	local compostRate = 0

	for _, machine in data.machines do
		if machine.tile == 0 then
			continue
		end
		local rate = Economy.machineRate(machine.kind, machine.level)
		if isComposter(machine.kind) then
			compostRate += rate
		elseif machine.kind == "collector" then
			local timer = (self._machineTimers[machine.id] or 0) + dt * speed * rate
			local center = PlanetSim.tileCenter(self, machine.tile)
			while timer >= 1 do
				local leaf = nearestLeaf(self, center, GameConfig.Machines.collector.Radius)
				if not leaf then
					timer = 1 -- prêt pour la prochaine feuille
					break
				end
				removeLeaf(self, leaf)
				data.hopper += 1
				timer -= 1
			end
			self._machineTimers[machine.id] = timer
		elseif machine.kind == "placer" then
			local timer = math.min((self._machineTimers[machine.id] or 0) + dt * speed * rate, 2)
			if timer >= 1 and data.blocks >= 1 then
				local tile = nearestFrontier(self, PlanetSim.tileCenter(self, machine.tile))
				if tile then
					placeTile(self, tile, "placer")
					timer -= 1
				end
			end
			self._machineTimers[machine.id] = math.min(timer, 1)
		end
	end

	if data.hopper > 0 and compostRate > 0 then
		self._compostWork += dt * speed * compostRate
		local units = math.min(math.floor(self._compostWork), data.hopper)
		self._compostWork -= units
		data.hopper -= units
		data.compost += units
		while data.compost >= GameConfig.LeavesPerBlock do
			data.compost -= GameConfig.LeavesPerBlock
			data.blocks += 1
			data.xp += GameConfig.Rewards.XpPerBlockRecycled
		end
	else
		self._compostWork = math.min(self._compostWork, 1)
	end
end

function PlanetSim.step(self: Sim, dt: number, playerUp: Vector3?)
	self.data.playTime += dt
	-- Les arbres rapportent des pièces tant que le joueur est en jeu, où qu'il soit.
	self.data.coins += Economy.income(self.data) * dt
	stepTrees(self, dt)
	if playerUp then
		stepPlayer(self, dt, playerUp)
	end
	stepMachines(self, dt)
end

-- Achats : le serveur vérifie avant que le joueur est bien chez le marchand.

function PlanetSim.buy(self: Sim, kind: string): boolean
	if not table.find(GameConfig.ShopOrder, kind) then
		return false
	end
	local data = self.data
	local price = Economy.machinePrice(data, kind)
	if not price then
		notice(self, "notice.maxOwned")
		return false
	end
	if data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	data.coins -= price
	table.insert(data.machines, { id = data.nextMachineId, kind = kind, level = 1, tile = 0 })
	data.nextMachineId += 1
	machinesChanged(self)
	notice(self, "notice.bought", { machine = kind })
	skipTutorialTo(self, 5)
	return true
end

function PlanetSim.upgradeMachine(self: Sim, id: number): boolean
	local machine = PlanetSim.machine(self, id)
	if not machine then
		return false
	end
	local price = Economy.upgradePrice(machine.kind, machine.level)
	if not price then
		return false
	end
	if self.data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	self.data.coins -= price
	machine.level += 1
	machinesChanged(self)
	notice(self, "notice.upgraded")
	return true
end

function PlanetSim.upgradeBag(self: Sim): boolean
	local price = Economy.bagPrice(self.data)
	if not price then
		return false
	end
	if self.data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	self.data.coins -= price
	self.data.bagLevel += 1
	notice(self, "notice.upgraded")
	return true
end

function PlanetSim.placeMachine(self: Sim, id: number, tile: number, playerUp: Vector3?): boolean
	local machine = PlanetSim.machine(self, id)
	if not machine or machine.tile ~= 0 then
		return false
	end
	local data = self.data
	if not self.surface.placed[tile] or PlanetSim.isOccupied(data.planet, data.trees, data.machines, tile) then
		notice(self, "notice.tile")
		return false
	end
	local center = PlanetSim.tileCenter(self, tile)
	local clearance = GameConfig.Machines[machine.kind].Obstacle + MovementConfig.FootRadius
	if playerUp and self.surface:distance(center, playerUp) < clearance - 0.6 then
		notice(self, "notice.tile") -- le joueur se tient dessus
		return false
	end
	if not playerUp or self.surface:distance(center, playerUp) > GameConfig.Reach.Machine + GameConfig.Reach.Tolerance then
		notice(self, "notice.far")
		return false
	end
	machine.tile = tile
	machinesChanged(self)
	if machine.kind ~= "basic" then
		skipTutorialTo(self, 6)
	end
	return true
end

-- Reprendre une machine pour la déplacer : possible depuis n'importe où sur sa planète.
function PlanetSim.pickUpMachine(self: Sim, id: number): boolean
	local machine = PlanetSim.machine(self, id)
	if not machine or machine.tile == 0 then
		return false
	end
	machine.tile = 0
	self._machineTimers[id] = nil
	machinesChanged(self)
	return true
end

function PlanetSim.rebirth(self: Sim): boolean
	if not PlanetSim.isComplete(self) then
		return false
	end
	if not PlanetSim.hasNextPlanet(self) then
		notice(self, "notice.comingSoon")
		return false
	end
	local data = self.data
	local trees = {}
	for _, tree in data.trees do
		table.insert(trees, table.clone(tree))
	end
	table.insert(data.history, { planet = data.planet, trees = trees })
	data.rebirths += 1
	data.crystals += GameConfig.Rebirth.Crystals
	PlayerData.startPlanet(data, data.planet + 1)
	load(self)
	table.insert(self.events, { type = "rebirth" })
	notice(self, "notice.rebirth")
	return true
end

return PlanetSim
