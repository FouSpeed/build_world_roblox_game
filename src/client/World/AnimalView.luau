--!strict
-- Les animaux au travail sur la planète : le serveur annonce chaque trajet, le client les
-- fait marcher image par image. Un ramasseur porte sur son dos un tas de feuilles qui
-- grossit avec ce qu'il a ramassé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local PlayerData = require(Shared.Game.PlayerData)

local AnimalModels = require(script.Parent.AnimalModels)
local Shapes = require(script.Parent.Shapes)

local HOP_HEIGHT = 0.45
local HOPS_PER_SECOND = 3

-- Le tas de feuilles : jusqu'à LEAF_PILE feuilles, posées l'une sur l'autre.
local LEAF_PILE = 4
local LEAF_COLORS = {
	Color3.fromRGB(255, 160, 40),
	Color3.fromRGB(240, 120, 40),
	Color3.fromRGB(250, 195, 60),
	Color3.fromRGB(225, 95, 45),
}

type Walker = {
	key: string,
	model: Model,
	from: Vector3,
	to: Vector3,
	duration: number,
	elapsed: number,
	heading: Vector3,
	leaves: { BasePart }, -- le tas, vide jusqu'au premier ramassage
}

export type AnimalView = {
	set: (self: AnimalView, animals: { any }) -> (),
	move: (self: AnimalView, index: number, from: Vector3, to: Vector3, duration: number, load: number?) -> (),
	update: (self: AnimalView, dt: number) -> (),
}

local AnimalView = {}

-- L'allure de la planète : sur la planète Bonbons, chaque animal porte une cerise sur sa crème.
local function dress(model: Model, theme: string?)
	if theme ~= "candy" then
		return
	end
	local box, size = model:GetBoundingBox()
	local top = box * CFrame.new(0, size.Y / 2, -size.Z * 0.3)
	local function ball(diameter: number, lift: number, color: Color3)
		local part = Shapes.ball(model, diameter, (top * CFrame.new(0, lift, 0)).Position, color)
		part.Name = "Costume"
	end
	ball(0.55, 0.05, Color3.fromRGB(255, 245, 235))
	ball(0.3, 0.4, Color3.fromRGB(215, 25, 55))
end

-- Les feuilles du tas, construites une fois sur le dos de l'animal (repère de son pivot).
local function buildPile(model: Model): { BasePart }
	local box, size = model:GetBoundingBox()
	local top = model:GetPivot():ToObjectSpace(box * CFrame.new(0, size.Y / 2, 0)).Position
	local width = math.clamp(math.min(size.X, size.Z) * 0.55, 0.5, 1.2)
	local leaves = {}
	for index = 1, LEAF_PILE do
		local leaf = Instance.new("Part")
		leaf.Name = "CarriedLeaf"
		leaf.Anchored = true
		leaf.CanCollide = false
		leaf.CanQuery = false
		leaf.CanTouch = false
		leaf.CastShadow = false
		leaf.Material = Enum.Material.SmoothPlastic
		leaf.Color = LEAF_COLORS[index]
		leaf.Size = Vector3.new(width, 0.14, width * 0.7)
		local offset = CFrame.new(top + Vector3.new(0, 0.05 + (index - 1) * 0.15, 0))
			* CFrame.Angles(0, index * 0.9, math.rad((index % 2) * 10 - 5))
		leaf.CFrame = model:GetPivot() * offset
		leaf.Transparency = 1
		leaf.Parent = model
		table.insert(leaves, leaf)
	end
	return leaves
end

-- Montre autant de feuilles que le sac est rempli (une dès la première ramassée).
local function showLoad(walker: Walker, load: number?)
	local amount = load or 0
	if amount <= 0 and #walker.leaves == 0 then
		return
	end
	if #walker.leaves == 0 then
		walker.leaves = buildPile(walker.model)
	end
	local shown = if amount <= 0 then 0 else math.clamp(math.ceil(amount / AnimalConfig.CarryLeaves * LEAF_PILE), 1, LEAF_PILE)
	for index, leaf in walker.leaves do
		leaf.Transparency = if index <= shown then 0 else 1
	end
end

-- `frame` donne le repère au sol dans une direction (voir PlanetView).
function AnimalView.new(
	parent: Instance,
	frame: (up: Vector3, heading: Vector3?) -> CFrame,
	theme: string?
): AnimalView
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

	local function start(walker: Walker, from: Vector3, to: Vector3, duration: number, load: number?)
		walker.from = from
		walker.to = to
		walker.duration = duration
		walker.elapsed = 0
		local direction = to - from
		if direction.Magnitude > 1e-4 then
			walker.heading = direction
		end
		showLoad(walker, load)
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
					dress(model, theme)
					model.Parent = parent
					walker = {
						key = animal.key,
						model = model,
						from = animal.from,
						to = animal.to,
						duration = 0,
						elapsed = 0,
						heading = Vector3.zAxis,
						leaves = {},
					}
				end
				local ready = walker :: Walker
				start(ready, animal.from, animal.to, animal.duration, animal.load)
				table.insert(walkers, ready)
			end
			for _, walker in old do
				walker.model:Destroy()
			end
		end,

		move = function(_, index: number, from: Vector3, to: Vector3, duration: number, load: number?)
			local walker = walkers[index]
			if walker then
				start(walker, from, to, duration, load)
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
