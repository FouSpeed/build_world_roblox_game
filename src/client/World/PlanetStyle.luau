--!strict
-- Ce qui distingue le sol de chaque planète : la teinte de ses tuiles, les petits motifs plats
-- posés dessus et les particules autour du joueur. Les arbres et les machines sont dans Models.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)

local Shapes = require(script.Parent.Shapes)

-- Océan : taille des plaques de glace (plus grand : plus petites) et part de la mer.
local SEA_SCALE = 3.2
local SEA_LEVEL = 0
local SEA_SHADE = 0.14 -- une tuile sur deux est un peu plus soutenue

local MOTIF_LIFT = 0.09 -- au-dessus du sol, pour rester visible au creux de la tuile
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

type Colors = PlanetCatalog.Colors
-- Repère posé à plat sur la tuile, à (x, z) studs de son centre, tourné de `turn`.
type Spot = (x: number, z: number, turn: number) -> CFrame

type Motif = {
	share: number, -- part des tuiles qui en portent un
	draw: (parent: Instance, colors: Colors, spot: Spot, random: Random, water: boolean) -> (),
}

local PlanetStyle = {}

local function isWater(up: Vector3): boolean
	return math.noise(up.X * SEA_SCALE + 0.31, up.Y * SEA_SCALE + 0.67, up.Z * SEA_SCALE + 0.13) < SEA_LEVEL
end

-- La couleur d'une tuile : un damier de deux teintes ; sur l'océan, de l'eau et de la glace.
function PlanetStyle.tileColor(kind: PlanetCatalog.PlanetKind, tile: number, n: number): Color3
	local colors = kind.Colors
	local _, i, j = CubeSphere.fromId(tile, n)
	local even = (i + j) % 2 == 0
	if kind.Look.Ground == "ocean" then
		local base = if isWater(CubeSphere.center(tile, n)) then colors.TileDark else colors.TileLight
		return if even then base else base:Lerp(colors.Side, SEA_SHADE)
	end
	return if even then colors.TileLight else colors.TileDark
end

local function disc(parent: Instance, spot: CFrame, diameter: number, height: number, color: Color3): Part
	return Shapes.pillar(parent, diameter, height, spot * CFrame.new(0, -height / 2, 0), color)
end

local function line(parent: Instance, spot: CFrame, length: number, width: number, color: Color3): Part
	return Shapes.block(parent, Vector3.new(length, 0.08, width), spot, color)
end

local motifs: { [string]: Motif } = {
	-- Désert : rides de sable ou petits cailloux.
	desert = {
		share = 0.16,
		draw = function(parent, colors, spot, random)
			if random:NextNumber() < 0.6 then
				local turn = random:NextNumber(0, math.pi)
				for row = -1, 1 do
					local x = random:NextNumber(-0.5, 0.5)
					local mark = spot(x, row * 0.75, turn)
					line(parent, mark, 2.4 - math.abs(row) * 0.7, 0.2, colors.DetailAlt :: Color3)
				end
			else
				for index = 1, random:NextInteger(2, 3) do
					local mark = spot(random:NextNumber(-1.4, 1.4), (index - 2) * 0.9, 0)
					disc(parent, mark, random:NextNumber(0.45, 0.95), 0.24, colors.Detail :: Color3)
				end
			end
		end,
	},
	-- Océan et glace : écume sur l'eau, flocons sur la glace.
	ocean = {
		share = 0.16,
		draw = function(parent, colors, spot, random, water)
			if water then
				for index = 1, 3 do
					local mark = spot(random:NextNumber(-1.4, 1.4), (index - 2) * 0.8, 0)
					disc(parent, mark, random:NextNumber(0.35, 1), 0.08, colors.Detail :: Color3)
				end
			else
				local x, z = random:NextNumber(-0.8, 0.8), random:NextNumber(-0.8, 0.8)
				local turn = random:NextNumber(0, 1)
				for branch = 0, 2 do
					local mark = spot(x, z, turn + branch * math.pi / 3)
					line(parent, mark, 1.7, 0.17, colors.DetailAlt :: Color3)
				end
			end
		end,
	},
	-- Lave : une fissure en zigzag qui brille.
	lava = {
		share = 0.2,
		draw = function(parent, colors, spot, random)
			local color = (if random:NextNumber() < 0.7 then colors.Detail else colors.DetailAlt) :: Color3
			local turn = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
			local previous: Vector3? = nil
			for step = 0, 3 do
				local point = turn * Vector3.new(step * 1.15 - 1.7, 0, random:NextNumber(-0.55, 0.55))
				if previous then
					local middle, along = (previous + point) / 2, point - previous
					local mark = spot(middle.X, middle.Z, math.atan2(-along.Z, along.X))
					line(parent, mark, along.Magnitude + 0.1, 0.2, color).Material = Enum.Material.Neon
				end
				previous = point
			end
		end,
	},
	-- Bonbons : des vermicelles de sucre de toutes les couleurs.
	candy = {
		share = 0.24,
		draw = function(parent, colors, spot, random)
			local list = { colors.Foliage, colors.Leaf, colors.Detail :: Color3, colors.DetailAlt :: Color3 }
			for _ = 1, random:NextInteger(4, 6) do
				local mark = spot(random:NextNumber(-1.6, 1.6), random:NextNumber(-1.6, 1.6), random:NextNumber(0, math.pi))
				line(parent, mark, 0.75, 0.22, list[random:NextInteger(1, #list)])
			end
		end,
	},
	-- Champignons : des brins d'herbe en éventail et quelques petits points crème.
	mushroom = {
		share = 0.24,
		draw = function(parent, colors, spot, random)
			local x, z = random:NextNumber(-0.9, 0.9), random:NextNumber(-0.9, 0.9)
			for blade = -1, 1 do
				local mark = spot(x + blade * 0.3, z, math.pi / 2 + blade * 0.45)
				line(parent, mark, 1 - math.abs(blade) * 0.3, 0.16, colors.Detail :: Color3)
			end
			for _ = 1, random:NextInteger(1, 3) do
				local mark = spot(random:NextNumber(-1.5, 1.5), random:NextNumber(-1.5, 1.5), 0)
				disc(parent, mark, random:NextNumber(0.25, 0.5), 0.1, colors.DetailAlt :: Color3)
			end
		end,
	},
	-- Cristal : des gemmes en losange incrustées dans la glace, une grande et ses éclats.
	crystal = {
		share = 0.2,
		draw = function(parent, colors, spot, random)
			local list = { colors.Detail :: Color3, colors.DetailAlt :: Color3 }
			local color = list[random:NextInteger(1, 2)]
			local x, z = random:NextNumber(-0.9, 0.9), random:NextNumber(-0.9, 0.9)
			local turn = random:NextNumber(0, math.pi / 2)
			local gem = random:NextNumber(0.7, 1.1)
			Shapes.block(parent, Vector3.new(gem, 0.1, gem), spot(x, z, turn), color).Reflectance = 0.2
			Shapes.block(parent, Vector3.new(gem * 0.45, 0.12, gem * 0.45), spot(x, z, turn), Color3.new(1, 1, 1))
			for index = 1, random:NextInteger(1, 3) do
				local mark = spot(x + math.cos(index * 2.1) * 1.1, z + math.sin(index * 2.1) * 1.1, turn)
				Shapes.block(parent, Vector3.new(0.28, 0.08, 0.28), mark, color)
			end
		end,
	},
	-- Nuages : de petits flocons de nuage crème, et parfois un éclat doré du soleil couchant.
	cloud = {
		share = 0.22,
		draw = function(parent, colors, spot, random)
			local x, z = random:NextNumber(-0.9, 0.9), random:NextNumber(-0.9, 0.9)
			for _, puff in { { dx = 0, dz = 0, size = 1 }, { dx = 0.5, dz = 0.2, size = 0.7 }, { dx = -0.45, dz = 0.15, size = 0.65 } } do
				disc(parent, spot(x + puff.dx, z + puff.dz, 0), puff.size, 0.12, colors.Foliage)
			end
			if random:NextNumber() < 0.5 then
				local mark = spot(random:NextNumber(-1.5, 1.5), random:NextNumber(-1.5, 1.5), random:NextNumber(0, math.pi))
				line(parent, mark, 0.5, 0.14, colors.DetailAlt :: Color3)
				line(parent, mark * CFrame.Angles(0, math.pi / 2, 0), 0.5, 0.14, colors.DetailAlt :: Color3)
			end
		end,
	},
	-- Jouets : des pions ronds et des dominos de couleur, éparpillés sur le tapis de jeu.
	toy = {
		share = 0.2,
		draw = function(parent, colors, spot, random)
			local list = { colors.Detail :: Color3, colors.DetailAlt :: Color3, colors.Leaf, colors.Core }
			for _ = 1, random:NextInteger(2, 3) do
				local mark = spot(random:NextNumber(-1.5, 1.5), random:NextNumber(-1.5, 1.5), random:NextNumber(0, math.pi))
				local color = list[random:NextInteger(1, #list)]
				if random:NextNumber() < 0.5 then
					disc(parent, mark, 0.6, 0.14, color)
				else
					line(parent, mark, 0.8, 0.4, color)
				end
			end
		end,
	},
	-- Style cosmique : des petites étoiles à huit branches.
	cosmic = {
		share = 0.17,
		draw = function(parent, colors, spot, random)
			local color = colors.DetailAlt :: Color3
			for index = 1, random:NextInteger(1, 2) do
				local x, z = random:NextNumber(-1.3, 1.3), (index - 1.5) * 1.5
				local size, turn = random:NextNumber(0.55, 1), random:NextNumber(0, 1)
				for half = 0, 1 do
					local mark = spot(x, z, turn + half * math.pi / 4)
					-- L'un un peu plus haut que l'autre, pour que les faces ne scintillent pas.
					local square = Shapes.block(parent, Vector3.new(size, 0.08 + half * 0.02, size), mark, color)
					square.Material = Enum.Material.Neon
				end
			end
		end,
	},
}

-- Pose sur une tuile son motif, si sa planète en a et si le sort l'a choisie (toujours les
-- mêmes tuiles).
function PlanetStyle.decorate(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	surface: PlanetSurface.Surface,
	center: Vector3,
	tile: number
)
	local motif = motifs[kind.Look.Ground]
	if not motif then
		return
	end
	local random = Random.new(tile * 7919)
	if random:NextNumber() >= motif.share then
		return
	end
	local n = surface.tilesPerEdge
	local up = CubeSphere.center(tile, n)
	local corners = surface:tileCorners(tile)
	local across = corners[2] - corners[1]
	local right = (across - up * across:Dot(up)).Unit
	local base = CFrame.fromMatrix(center + up * surface:groundRadius(up), right, up)
	local function spot(x: number, z: number, turn: number): CFrame
		local direction = (base:PointToWorldSpace(Vector3.new(x, 0, z)) - center).Unit
		local position = center + direction * (surface:groundRadius(direction) + MOTIF_LIFT)
		return CFrame.new(position) * base.Rotation * CFrame.Angles(0, turn, 0)
	end
	motif.draw(parent, kind.Colors, spot, random, kind.Look.Ground == "ocean" and isWater(up))
end

type Air = {
	texture: string,
	colors: { Color3 },
	size: number,
	rate: number,
	lifetime: NumberRange,
	speed: NumberRange,
	glow: number,
	lift: number, -- accélération vers le haut (négative : les grains tombent)
	wind: number, -- accélération à l'horizontale
}

local air: { [string]: Air } = {
	candy = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 160, 205), Color3.fromRGB(150, 235, 255) },
		size = 0.4,
		rate = 22,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.3, 0.9),
		glow = 0.5,
		lift = -0.7,
		wind = 0.3,
	},
	-- Des éclats scintillants qui flottent presque sur place.
	crystal = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(150, 240, 245), Color3.fromRGB(255, 170, 220) },
		size = 0.46,
		rate = 20,
		lifetime = NumberRange.new(2.5, 4.5),
		speed = NumberRange.new(0.1, 0.5),
		glow = 0.9,
		lift = 0.15,
		wind = 0.2,
	},
	-- Une poussière d'or et de pêche, qui dérive dans la lumière du soir.
	cloud = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 214, 110), Color3.fromRGB(255, 186, 160) },
		size = 0.38,
		rate = 16,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.1, 0.4),
		glow = 0.8,
		lift = 0.2,
		wind = 0.45,
	},
	-- Des confettis rouges et bleus qui tombent en tournoyant.
	toy = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(90, 170, 255) },
		size = 0.32,
		rate = 18,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.2, 0.6),
		glow = 0.3,
		lift = -0.5,
		wind = 0.35,
	},
	-- Des spores claires qui montent doucement.
	mushroom = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 248, 205), Color3.fromRGB(240, 205, 255) },
		size = 0.34,
		rate = 20,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.2, 0.7),
		glow = 0.6,
		lift = 0.45,
		wind = 0.3,
	},
	desert = {
		texture = SMOKE,
		colors = { Color3.fromRGB(255, 220, 150), Color3.fromRGB(214, 158, 90) },
		size = 0.34,
		rate = 30,
		lifetime = NumberRange.new(2, 3.5),
		speed = NumberRange.new(0.3, 1),
		glow = 0,
		lift = -0.3,
		wind = 3.5,
	},
	ocean = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 230, 255) },
		size = 0.45,
		rate = 26,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.3, 1),
		glow = 0.6,
		lift = -1.1,
		wind = 0.4,
	},
	lava = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 84, 20) },
		size = 0.42,
		rate = 18,
		lifetime = NumberRange.new(2, 4),
		speed = NumberRange.new(0.3, 1.2),
		glow = 1,
		lift = 1.4,
		wind = 0.5,
	},
	cosmic = {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 236, 150), Color3.fromRGB(190, 160, 255) },
		size = 0.5,
		rate = 20,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(0.2, 0.8),
		glow = 1,
		lift = 0.25,
		wind = 0.3,
	},
}

-- Les particules d'une planète. Renvoie la fonction qui les garde autour du joueur, placé dans
-- la direction `up` ; nil pour une planète sans particules.
function PlanetStyle.ambiance(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3
): ((up: Vector3) -> ())?
	local look = air[kind.Look.Air]
	if not look then
		return nil
	end
	local box = Shapes.block(parent, Vector3.new(44, 10, 44), CFrame.new(center), look.colors[1])
	box.Name = "Ambiance"
	box.Transparency = 1

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = look.texture
	emitter.Color = ColorSequence.new(look.colors[1], look.colors[2])
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, look.size),
		NumberSequenceKeypoint.new(0.8, look.size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Rate = look.rate
	emitter.Lifetime = look.lifetime
	emitter.Speed = look.speed
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = look.glow
	emitter.LightInfluence = 0
	emitter.Parent = box

	return function(up: Vector3)
		local side = up:Cross(Vector3.new(0.31, 0.57, 0.76)).Unit
		box.CFrame = CFrame.fromMatrix(center + up * (kind.Radius + 6), side, up)
		emitter.Acceleration = up * look.lift + side * look.wind
	end
end

return PlanetStyle
