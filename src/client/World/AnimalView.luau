--!strict
-- Les animaux au travail sur la planète : le serveur annonce chaque trajet, le client les
-- fait marcher image par image. Un ramasseur porte sur son dos un tas de feuilles qui
-- grossit avec ce qu'il a ramassé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local PlayerData = require(Shared.Game.PlayerData)

local AnimalAnimator = require(script.Parent.AnimalAnimator)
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

-- Le dessus de la tête, dans le repère de l'animal (construit à l'origine). La boîte englobante
-- ne convient pas : elle monte jusqu'au repère invisible des étoiles.
local function headTop(model: Model, species: string): CFrame
	local s = AnimalConfig.Looks[species].Size
	local highest, front = 2.9 * s, -0.8 * s
	local found = false
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 0.9 then
			local box, half = part.CFrame, part.Size / 2
			local top = box.Position.Y
				+ math.abs(box.RightVector.Y) * half.X
				+ math.abs(box.UpVector.Y) * half.Y
				+ math.abs(box.LookVector.Y) * half.Z
			local reachX = math.abs(box.RightVector.X) * half.X + math.abs(box.UpVector.X) * half.Y + math.abs(box.LookVector.X) * half.Z
			local reachZ = math.abs(box.RightVector.Z) * half.X + math.abs(box.UpVector.Z) * half.Y + math.abs(box.LookVector.Z) * half.Z
			if math.abs(box.Position.X) <= reachX and math.abs(box.Position.Z - front) <= reachZ then
				highest = if found then math.max(highest, top) else top
				found = true
			end
		end
	end
	return CFrame.new(0, highest - 0.1 * s, front)
end

-- L'allure de la planète : une cerise sur sa crème (Bonbons), un petit chapeau (Champignons),
-- une corne de cristal (Cristal), un petit nuage qui flotte au-dessus de la tête (Nuages), une
-- casquette à hélice (Jouets).
local DRESSED = { candy = true, mushroom = true, crystal = true, cloud = true, toy = true }

local function dress(model: Model, species: string, theme: string?)
	if not (theme and DRESSED[theme]) then
		return
	end
	local top = headTop(model, species)
	local function ball(diameter: number, offset: Vector3, color: Color3)
		local part = Shapes.ball(model, diameter, top:PointToWorldSpace(offset), color)
		part.Name = "Costume"
	end
	if theme == "candy" then
		ball(0.55, Vector3.new(0, 0.05, 0), Color3.fromRGB(255, 245, 235))
		ball(0.3, Vector3.new(0, 0.4, 0), Color3.fromRGB(215, 25, 55))
		return
	end
	if theme == "toy" then
		-- Calotte rouge et visière bleue vers l'avant, hélice jaune et bleue sur un petit axe.
		local parts = {
			Shapes.ellipsoid(model, Vector3.new(0.8, 0.5, 0.8), top * CFrame.new(0, 0.02, 0), Color3.fromRGB(222, 58, 54)),
			Shapes.block(model, Vector3.new(0.5, 0.06, 0.3), top * CFrame.new(0, 0.02, -0.45), Color3.fromRGB(62, 136, 232)),
			Shapes.pillar(model, 0.06, 0.2, top * CFrame.new(0, 0.24, 0), Color3.fromRGB(240, 240, 240)),
			Shapes.block(model, Vector3.new(0.4, 0.04, 0.13), top * CFrame.new(0.2, 0.45, 0), Color3.fromRGB(255, 208, 62)),
			Shapes.block(model, Vector3.new(0.4, 0.04, 0.13), top * CFrame.new(-0.2, 0.45, 0), Color3.fromRGB(62, 136, 232)),
		}
		for _, part in parts do
			part.Name = "Costume"
		end
		ball(0.1, Vector3.new(0, 0.47, 0), Color3.fromRGB(255, 208, 62))
		return
	end
	if theme == "cloud" then
		-- Un petit vide sous le nuage : il flotte, il n'est pas posé.
		local white = Color3.fromRGB(255, 248, 242)
		ball(0.42, Vector3.new(0, 0.62, 0), white)
		ball(0.3, Vector3.new(0.25, 0.56, 0.02), white)
		ball(0.3, Vector3.new(-0.25, 0.57, -0.02), white)
		ball(0.24, Vector3.new(0.05, 0.6, 0.18), Color3.fromRGB(255, 214, 190))
		return
	end
	if theme == "crystal" then
		-- Penchée vers l'avant, comme une corne de licorne.
		local foot = top * CFrame.Angles(-0.35, 0, 0)
		-- Deux tronçons de plus en plus fins puis la pointe : une corne, pas une bougie.
		local color = Color3.fromRGB(90, 225, 230)
		local lower = Shapes.block(model, Vector3.new(0.32, 0.3, 0.32), foot * CFrame.new(0, 0.15, 0), color)
		local middle = Shapes.block(model, Vector3.new(0.22, 0.28, 0.22), foot * CFrame.new(0, 0.42, 0), color:Lerp(Color3.fromRGB(255, 164, 214), 0.5))
		local upper, tip = Shapes.crystal(model, foot * CFrame.new(0, 0.54, 0), 0.13, 0.24, color)
		for _, part in { lower, middle, upper, tip } do
			part.Name = "Costume"
			part.Material = Enum.Material.Neon
		end
		return
	end
	local cream = Color3.fromRGB(255, 244, 222)
	local stem = Shapes.pillar(model, 0.3, 0.28, top * CFrame.new(0, -0.05, 0), cream)
	stem.Name = "Costume"
	local cap = Shapes.ellipsoid(model, Vector3.new(0.9, 0.52, 0.9), top * CFrame.new(0, 0.32, 0), Color3.fromRGB(222, 48, 42))
	cap.Name = "Costume"
	ball(0.17, Vector3.new(0, 0.57, 0), cream)
	ball(0.16, Vector3.new(0.28, 0.48, -0.15), cream)
	ball(0.16, Vector3.new(-0.22, 0.48, 0.22), cream)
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
		AnimalAnimator.setWalking(walker.model, alpha < 1)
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
					dress(model, species, theme)
					AnimalAnimator.attach(model, species)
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
