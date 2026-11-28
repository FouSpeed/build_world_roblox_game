--!strict
-- Un joueur connecté : exécute ses règles du jeu, vérifie chacune de ses demandes
-- (lieu, distance, fréquence, solde) et lui envoie ce qui a changé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSim = require(Shared.Game.PlanetSim)

local ACTIONS_PER_SECOND = 8
local ACTION_BURST = 16
local SNAPSHOT_INTERVAL = 1 -- une image complète au plus par seconde

export type Session = {
	player: Player,
	slot: number,
	sim: PlanetSim.Sim,
	zone: string,
	tilesChanged: boolean,
	step: (self: Session, dt: number) -> (),
	handle: (self: Session, action: string, first: any, second: any) -> (),
	spawned: (self: Session) -> (),
}

local PlayerSession = {}

local function isInteger(value: any): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 1e9
end

function PlayerSession.new(player: Player, slot: number, profile: any, update: RemoteEvent): Session
	local sim = PlanetSim.new(profile.Data)
	local ready = false
	local lastSnapshot = -math.huge
	local tokens = ACTION_BURST
	local lastEconomy = ""
	local session: Session

	local function rootPosition(): Vector3?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			return root.Position
		end
		return nil
	end

	-- Direction du joueur sur sa planète, s'il y est vraiment.
	local function planetUp(): Vector3?
		if session.zone ~= "planet" then
			return nil
		end
		local position = rootPosition()
		if not position then
			return nil
		end
		local relative = position - WorldConfig.planetCenter(slot)
		local radius = sim.surface.radius
		if relative.Magnitude < radius - 4 or relative.Magnitude > radius + 25 then
			return nil
		end
		return relative.Unit
	end

	local function nearIslandPoint(point: Vector3, reach: number): boolean
		if session.zone ~= "island" then
			return false
		end
		local position = rootPosition()
		if not position then
			return false
		end
		local offset = position - point
		return Vector3.new(offset.X, 0, offset.Z).Magnitude <= reach + GameConfig.Reach.Tolerance
			and math.abs(offset.Y) < 30
	end

	local function nearMerchant(): boolean
		return nearIslandPoint(WorldConfig.Island.MerchantPosition, GameConfig.Reach.Merchant)
	end

	local function economy()
		local data = sim.data
		return {
			coins = math.floor(data.coins),
			blocks = data.blocks,
			leaves = data.leaves,
			hopper = data.hopper,
			xp = math.floor(data.xp),
			bagLevel = data.bagLevel,
			crystals = data.crystals,
			rebirths = data.rebirths,
			tutorial = data.tutorial,
			planet = data.planet,
			placed = sim.surface.placedCount,
		}
	end

	local function economySignature(values: any): string
		return `{values.coins}/{values.blocks}/{values.leaves}/{values.hopper}/{values.xp}/{values.bagLevel}/`
			.. `{values.crystals}/{values.tutorial}/{values.planet}/{values.placed}`
	end

	local function snapshot()
		local leaves = {}
		for _, leaf in sim.leaves do
			table.insert(leaves, { id = leaf.id, up = leaf.up })
		end
		local values = economy()
		lastEconomy = economySignature(values)
		return {
			slot = slot,
			planet = sim.data.planet,
			tiles = sim.data.tiles,
			trees = sim.data.trees,
			machines = sim.data.machines,
			leaves = leaves,
			economy = values,
			zone = session.zone,
		}
	end

	local function flush()
		local events = sim:drain()
		local message: { [string]: any } = {}
		local rebirth = false
		for _, event in events do
			if event.type == "tile" or event.type == "rebirth" then
				session.tilesChanged = true
			end
			if event.type == "machines" then
				message.machines = sim.data.machines
			elseif event.type == "rebirth" then
				rebirth = true
			end
		end
		if not ready then
			return
		end

		if rebirth then
			-- Nouvelle planète : le client repart d'une image complète.
			session.zone = "planet"
			player:SetAttribute("Zone", session.zone)
			message = { snapshot = snapshot() }
			local notices = {}
			for _, event in events do
				if event.type == "notice" then
					table.insert(notices, event)
				end
			end
			message.events = notices
		else
			if #events > 0 then
				message.events = events
			end
			local values = economy()
			local signature = economySignature(values)
			if signature ~= lastEconomy then
				lastEconomy = signature
				message.economy = values
			end
		end
		if next(message) then
			update:FireClient(player, message)
		end
	end

	local function setZone(zone: string)
		session.zone = zone
		player:SetAttribute("Zone", zone)
		if ready then
			update:FireClient(player, { zone = zone })
		end
	end

	local function travel(target: any)
		if target == "island" and session.zone == "planet" then
			local up = planetUp()
			local kind = sim:kind()
			local portal = CubeSphere.center(CubeSphere.refId(kind.Portal, kind.TilesPerEdge), kind.TilesPerEdge)
			if up and sim.surface:distance(up, portal) <= GameConfig.Reach.Portal + GameConfig.Reach.Tolerance then
				setZone("island")
			end
		elseif target == "planet" and session.zone == "island" then
			if nearIslandPoint(WorldConfig.portalCFrame(slot).Position, GameConfig.Reach.Portal + 3) then
				setZone("planet")
			end
		end
	end

	local actions: { [string]: (any, any) -> () } = {
		travel = function(target)
			travel(target)
		end,
		buy = function(kind)
			if type(kind) == "string" and nearMerchant() then
				sim:buy(kind)
			end
		end,
		upgradeMachine = function(id)
			if isInteger(id) and nearMerchant() then
				sim:upgradeMachine(id)
			end
		end,
		upgradeBag = function()
			if nearMerchant() then
				sim:upgradeBag()
			end
		end,
		placeMachine = function(id, tile)
			if isInteger(id) and isInteger(tile) and session.zone == "planet" then
				sim:placeMachine(id, tile, planetUp())
			end
		end,
		pickUpMachine = function(id)
			if isInteger(id) and session.zone == "planet" then
				sim:pickUpMachine(id)
			end
		end,
		rebirth = function()
			sim:rebirth()
		end,
	}

	session = {
		player = player,
		slot = slot,
		sim = sim,
		zone = "planet",
		tilesChanged = true,

		step = function(_, dt: number)
			tokens = math.min(ACTION_BURST, tokens + ACTIONS_PER_SECOND * dt)
			sim:step(dt, planetUp())
			flush()
		end,

		handle = function(_, action: string, first: any, second: any)
			if action == "ready" then
				if os.clock() - lastSnapshot >= SNAPSHOT_INTERVAL then
					lastSnapshot = os.clock()
					sim:drain() -- l'image complète contient déjà ces changements
					ready = true
					update:FireClient(player, { snapshot = snapshot() })
				end
				return
			end
			local run = actions[action]
			if not run or not ready or tokens < 1 then
				return
			end
			tokens -= 1
			run(first, second)
			flush()
		end,

		-- Un personnage qui apparaît commence toujours sur sa planète.
		spawned = function(_)
			setZone("planet")
		end,
	}
	player:SetAttribute("Zone", session.zone)
	return session
end

return PlayerSession
