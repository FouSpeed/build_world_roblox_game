--!strict
-- Les animaux au travail sur la planète : le serveur annonce chaque trajet, le client les
-- fait marcher image par image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerData = require(Shared.Game.PlayerData)

local AnimalModels = require(script.Parent.AnimalModels)

local HOP_HEIGHT = 0.45
local HOPS_PER_SECOND = 3

type Walker = {
	key: string,
	model: Model,
	from: Vector3,
	to: Vector3,
	duration: number,
	elapsed: number,
	heading: Vector3,
}

export type AnimalView = {
	set: (self: AnimalView, animals: { any }) -> (),
	move: (self: AnimalView, index: number, from: Vector3, to: Vector3, duration: number) -> (),
	update: (self: AnimalView, dt: number) -> (),
}

local AnimalView = {}

-- `frame` donne le repère au sol dans une direction (voir PlanetView).
function AnimalView.new(parent: Instance, frame: (up: Vector3, heading: Vector3?) -> CFrame): AnimalView
	local walkers: { Walker } = {}

	local function pose(walker: Walker)
		local alpha = if walker.duration > 0 then math.min(1, walker.elapsed / walker.duration) else 1
		local up = walker.from:Lerp(walker.to, alpha).Unit
		local hop = 0
		if alpha < 1 then
			hop = math.abs(math.sin(walker.elapsed * HOPS_PER_SECOND * math.pi)) * HOP_HEIGHT
		end
		walker.model:PivotTo(frame(up, walker.heading) * CFrame.new(0, hop, 0))
	end

	local function start(walker: Walker, from: Vector3, to: Vector3, duration: number)
		walker.from = from
		walker.to = to
		walker.duration = duration
		walker.elapsed = 0
		local direction = to - from
		if direction.Magnitude > 1e-4 then
			walker.heading = direction
		end
		pose(walker)
	end

	return {
		set = function(_, animals: { any })
			local old = walkers
			walkers = {}
			for _, animal in animals do
				local walker: Walker? = nil
				for position, candidate in old do
					if candidate.key == animal.key then
						walker = table.remove(old, position)
						break
					end
				end
				if not walker then
					local species, stars = PlayerData.parseAnimal(animal.key)
					local model = AnimalModels.build(species, stars)
					model.Parent = parent
					walker = {
						key = animal.key,
						model = model,
						from = animal.from,
						to = animal.to,
						duration = 0,
						elapsed = 0,
						heading = Vector3.zAxis,
					}
				end
				local ready = walker :: Walker
				start(ready, animal.from, animal.to, animal.duration)
				table.insert(walkers, ready)
			end
			for _, walker in old do
				walker.model:Destroy()
			end
		end,

		move = function(_, index: number, from: Vector3, to: Vector3, duration: number)
			local walker = walkers[index]
			if walker then
				start(walker, from, to, duration)
			end
		end,

		update = function(_, dt: number)
			for _, walker in walkers do
				if walker.elapsed < walker.duration then
					walker.elapsed += dt
					pose(walker)
				end
			end
		end,
	}
end

return AnimalView
