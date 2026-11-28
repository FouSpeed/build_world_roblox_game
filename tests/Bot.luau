--!strict
-- Un joueur automatique pour mesurer le rythme : il ramasse, dépose, pose, achète et place
-- avec les règles réelles. Il marche moins vite qu'à pleine vitesse, pour les détours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local DT = 0.1
local EFFICIENCY = 0.65 -- part de la vitesse maximale réellement utile
local SHOP_TRIP = 14 -- secondes pour aller du portail au marchand, choisir et revenir
local LIMIT = 3 * 3600

local Bot = {}

export type Result = { firstMachine: number, finished: number, purchases: number, coinsLeft: number }

-- Le prochain achat souhaité : la dépense la moins chère, machines automatiques d'abord.
local function wish(data: PlayerData.Data): (number?, ((PlanetSim.Sim) -> boolean)?)
	local bestPrice, bestBuy = nil, nil
	local function consider(price: number?, weight: number, buy: (PlanetSim.Sim) -> boolean)
		if price and (not bestPrice or price * weight < bestPrice[2]) then
			bestPrice = { price, price * weight }
			bestBuy = buy
		end
	end
	for _, kind in GameConfig.ShopOrder do
		local weight = if Economy.owned(data, kind) == 0 then 0.35 else 1
		consider(Economy.machinePrice(data, kind), weight, function(sim)
			return sim:buy(kind)
		end)
	end
	consider(Economy.bagPrice(data), 1.2, function(sim)
		return sim:upgradeBag()
	end)
	for _, machine in data.machines do
		consider(Economy.upgradePrice(machine.kind, machine.level), 1, function(sim)
			return sim:upgradeMachine(machine.id)
		end)
	end
	return if bestPrice then bestPrice[1] else nil, bestBuy
end

local function placeStored(sim: PlanetSim.Sim)
	local tree = sim:tileCenter(sim.data.trees[1].tile)
	for _, machine in sim.data.machines do
		if machine.tile == 0 then
			local best, bestDistance = nil, math.huge
			for _, tile in sim.data.tiles do
				local distance = sim.surface:distance(sim:tileCenter(tile), tree)
				if
					distance > 5
					and distance < bestDistance
					and not PlanetSim.isOccupied(sim.data.planet, sim.data.trees, sim.data.machines, tile)
				then
					best, bestDistance = tile, distance
				end
			end
			if best then
				-- Le joueur automatique se tient à deux tuiles de l'endroit choisi.
				local stand = (sim:tileCenter(best) + Vector3.new(0.12, 0, 0.12)).Unit
				sim:placeMachine(machine.id, best, stand)
			end
		end
	end
end

function Bot.play(data: PlayerData.Data, efficiency: number?): Result
	local sim = PlanetSim.new(data, 42)
	local kind = sim:kind()
	local up = sim:tileCenter(CubeSphere.refId(kind.Spawn, kind.TilesPerEdge))
	local portal = sim:tileCenter(CubeSphere.refId(kind.Portal, kind.TilesPerEdge))
	local speed = MovementConfig.WalkSpeed * (efficiency or EFFICIENCY)

	local time, away, steps = 0, 0, 0
	local firstMachine, purchases = math.huge, 0
	local mode = "collect"

	while not sim:isComplete() and time < LIMIT do
		time += DT
		steps += 1
		if steps % 3000 == 0 then
			task.wait()
		end

		if away > 0 then
			away -= DT
			sim:step(DT, nil)
			if away <= 0 then
				local price, buy = wish(sim.data)
				while price and buy and sim.data.coins >= price do
					local before = #sim.data.machines
					check(buy(sim), "achat refusé")
					purchases += 1
					if #sim.data.machines > before then
						firstMachine = math.min(firstMachine, time)
					end
					price, buy = wish(sim.data)
				end
				placeStored(sim)
			end
			sim:drain()
			continue
		end

		local price = wish(sim.data)
		local goShopping = price ~= nil and sim.data.coins >= price
		local capacity = Economy.bagCapacity(sim.data)

		if sim.data.leaves >= capacity then
			mode = "deposit"
		elseif mode == "deposit" and sim.data.leaves == 0 then
			mode = "collect"
		end
		if sim.data.blocks >= 8 then
			mode = "build"
		elseif mode == "build" and sim.data.blocks < 1 then
			mode = "collect"
		end

		local target: Vector3? = nil
		if goShopping then
			target = portal
			if sim.surface:distance(up, portal) < 3 then
				away = SHOP_TRIP
			end
		elseif mode == "build" then
			local bestDot = -2
			for tile in sim.surface.frontier do
				local dot = sim:tileCenter(tile):Dot(up)
				if dot > bestDot then
					target, bestDot = sim:tileCenter(tile), dot
				end
			end
		elseif mode == "collect" then
			local bestDot = -2
			for _, leaf in sim.leaves do
				if leaf.up:Dot(up) > bestDot then
					target, bestDot = leaf.up, leaf.up:Dot(up)
				end
			end
			if not target then
				-- Rien à ramasser : déposer ce qu'on a, ou poser les blocs prêts.
				if sim.data.leaves > 0 then
					mode = "deposit"
				elseif sim.data.blocks >= 1 then
					mode = "build"
				end
			end
		end
		if mode == "deposit" and not goShopping then
			for _, machine in sim.data.machines do
				if machine.kind == "basic" then
					target = sim:tileCenter(machine.tile)
				end
			end
		end

		if target then
			local angle = math.acos(math.clamp(up:Dot(target), -1, 1))
			local stride = speed * DT / sim.surface.radius
			if angle > stride then
				local axis = up:Cross(target).Unit
				up = CFrame.fromAxisAngle(axis, stride):VectorToWorldSpace(up).Unit
			else
				up = target
			end
		end
		sim:step(DT, up)
		sim:drain()
	end

	return {
		firstMachine = firstMachine / 60,
		finished = if sim:isComplete() then time / 60 else math.huge,
		purchases = purchases,
		coinsLeft = sim.data.coins,
	}
end

return Bot
