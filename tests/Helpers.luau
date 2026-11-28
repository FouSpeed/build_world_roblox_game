--!strict
-- Gestes communs aux tests : une partie neuve, le temps qui passe, planter, remplir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)

local Helpers = {}

function Helpers.newSim(seed: number?): PlanetSim.Sim
	return PlanetSim.new(PlayerData.template(), seed or 1)
end

function Helpers.run(sim: PlanetSim.Sim, seconds: number, up: Vector3?)
	for index = 1, math.round(seconds / 0.1) do
		sim:step(0.1, up)
		if index % 1000 == 0 then
			sim:drain()
			task.wait()
		end
	end
end

-- Une tuile posée et libre, et un endroit proche où se tenir pour y poser quelque chose.
function Helpers.spot(sim: PlanetSim.Sim): (number?, Vector3)
	local data = sim.data
	for _, tile in data.tiles do
		if not PlanetSim.isOccupied(data.planet, data.trees, data.machines, tile) then
			local center = sim:tileCenter(tile)
			local side = center:Cross(Vector3.new(0.3, 0.2, 0.9)).Unit
			return tile, (center + side * (6 / sim.surface.radius)).Unit
		end
	end
	return nil, Vector3.yAxis
end

function Helpers.plantSeed(sim: PlanetSim.Sim, seed: string): boolean
	local tile, stand = Helpers.spot(sim)
	return tile ~= nil and sim:plantSeed(seed, tile, stand)
end

function Helpers.plantStored(sim: PlanetSim.Sim, id: number): boolean
	local tile, stand = Helpers.spot(sim)
	return tile ~= nil and sim:plantStored(id, tile, stand)
end

-- Pose les tuiles manquantes, sauf les `leaveOut` dernières.
function Helpers.fill(sim: PlanetSim.Sim, leaveOut: number)
	for tile = 1, sim.surface.totalCount - leaveOut do
		if sim.surface:addTile(tile) then
			table.insert(sim.data.tiles, tile)
		end
	end
end

return Helpers
