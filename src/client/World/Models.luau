--!strict
-- Les objets posés sur une planète, assemblés avec des pièces simples. `base` est un repère
-- au sol : son "haut" part du centre de la planète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)

local Shapes = require(script.Parent.Shapes)

local WOOD = Color3.fromRGB(166, 112, 62)
local DARK_WOOD = Color3.fromRGB(110, 72, 42)
local METAL = Color3.fromRGB(110, 122, 142)
local BLUE = Color3.fromRGB(70, 130, 230)
local ORANGE = Color3.fromRGB(240, 140, 40)
local DARK = Color3.fromRGB(52, 42, 38)

local Models = {}

local function newModel(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	return model
end

local function at(base: CFrame, x: number, y: number, z: number): CFrame
	return base * CFrame.new(x, y, z)
end

-- Un arbre de la planète. Les arbres issus de graines ont le feuillage teinté et des fruits à
-- la couleur de leur rareté ; `scale` grandit avec le niveau.
function Models.tree(base: CFrame, colors: PlanetCatalog.Colors, kind: string, scale: number): Model
	local model = newModel("Tree")
	local foliage, fruit = colors.Foliage, colors.Leaf
	if kind ~= "basic" then
		fruit = LootConfig.RarityColors[kind]
		foliage = colors.Foliage:Lerp(fruit, 0.55)
	end
	local s = scale
	Shapes.pillar(model, 1.4 * s, 5 * s, base, colors.Trunk)
	local function leaves(diameter: number, x: number, y: number, z: number)
		Shapes.ball(model, diameter * s, at(base, x * s, y * s, z * s).Position, foliage)
	end
	leaves(5, 0, 6.2, 0)
	leaves(3.4, 1.8, 5.2, 0.6)
	leaves(3, -1.7, 5.6, -0.8)
	for _, spot in { Vector3.new(1.4, 7.4, 1.4), Vector3.new(-2, 6.4, 0.9), Vector3.new(0.4, 6, -2.4) } do
		local ball = Shapes.ball(model, 0.9 * s, base:PointToWorldSpace(spot * s), fruit)
		-- Les raretés les plus hautes brillent.
		if kind == "legendary" or kind == "mythic" or kind == "celestial" then
			ball.Material = Enum.Material.Neon
		end
	end
	return model
end

-- Un sac noué plein de ressource, à la couleur de celle-ci ; `scale` grandit avec son contenu.
function Models.sack(base: CFrame, color: Color3, scale: number): Model
	local model = newModel("Sack")
	local tie = Color3.fromRGB(255, 214, 90)
	local s = scale
	Shapes.ball(model, 1.9 * s, at(base, 0, 0.9 * s, 0).Position, color)
	Shapes.pillar(model, 0.75 * s, 0.5 * s, at(base, 0, 1.65 * s, 0), tie)
	Shapes.ball(model, 0.95 * s, at(base, 0, 2.35 * s, 0).Position, color:Lerp(Color3.new(1, 1, 1), 0.2))
	return model
end

-- Bac ouvert : quatre planches et un fond sombre.
local function bin(model: Model, base: CFrame, width: number, height: number, color: Color3, trim: Color3)
	Shapes.block(model, Vector3.new(width, 0.4, width), at(base, 0, 0.2, 0), DARK)
	for index = 0, 3 do
		local side = base * CFrame.Angles(0, index * math.pi / 2, 0)
		Shapes.block(model, Vector3.new(width, height, 0.35), at(side, 0, height / 2, width / 2 - 0.18), color)
		Shapes.block(model, Vector3.new(width + 0.2, 0.3, 0.55), at(side, 0, height, width / 2 - 0.18), trim)
	end
end

local function basic(base: CFrame, colors: PlanetCatalog.Colors, planetKey: string): Model
	local model = newModel("basic")
	if planetKey == "rock" then
		bin(model, base, 3.2, 1.8, METAL, DARK)
		Shapes.pillar(model, 1.6, 1.4, at(base, 0, 1.4, 0), Color3.fromRGB(80, 80, 96))
	else
		bin(model, base, 3.2, 1.8, WOOD, DARK_WOOD)
	end
	for _, spot in { Vector3.new(-0.5, 1.5, 0.2), Vector3.new(0.6, 1.3, -0.5), Vector3.new(0.2, 1.7, 0.6) } do
		Shapes.ball(model, 0.9, base:PointToWorldSpace(spot), colors.Leaf)
	end
	return model
end

local function composter(base: CFrame, colors: PlanetCatalog.Colors): Model
	local model = newModel("composter")
	bin(model, base, 3.2, 2.4, BLUE, METAL)
	Shapes.pillar(model, 0.8, 2.6, at(base, 1, 1.6, -1), METAL)
	Shapes.ball(model, 0.9, at(base, 1, 4.5, -1).Position, colors.Leaf).Material = Enum.Material.Neon
	Shapes.ball(model, 1.4, at(base, -0.3, 2.2, 0.2).Position, colors.TileLight)
	return model
end

local function collector(base: CFrame, colors: PlanetCatalog.Colors): Model
	local model = newModel("collector")
	Shapes.pillar(model, 2.6, 0.6, base, METAL)
	Shapes.pillar(model, 0.7, 2.4, at(base, 0, 0.6, 0), METAL)
	for step = 0, 2 do
		Shapes.pillar(model, 1.2 + step * 0.8, 0.5, at(base, 0, 3 + step * 0.5, 0), ORANGE)
	end
	Shapes.ball(model, 0.8, at(base, 0, 4.9, 0).Position, colors.Leaf).Material = Enum.Material.Neon
	return model
end

local function placer(base: CFrame, colors: PlanetCatalog.Colors): Model
	local model = newModel("placer")
	Shapes.block(model, Vector3.new(2.4, 0.8, 2.4), at(base, 0, 0.4, 0), METAL)
	Shapes.block(model, Vector3.new(0.7, 3.2, 0.7), at(base, 0, 2.4, 0), ORANGE)
	Shapes.block(model, Vector3.new(0.6, 0.6, 2.4), at(base, 0, 3.8, -0.9), ORANGE)
	Shapes.block(model, Vector3.one * 1.1, at(base, 0, 2.9, -1.9), colors.TileLight)
	Shapes.ball(model, 0.9, at(base, 0, 4.4, 0).Position, BLUE).Material = Enum.Material.Neon
	return model
end

local machines: { [string]: (CFrame, PlanetCatalog.Colors, string) -> Model } = {
	basic = basic,
	composter = composter,
	collector = collector,
	placer = placer,
}

function Models.machine(kind: string, base: CFrame, colors: PlanetCatalog.Colors, planetKey: string): Model
	return machines[kind](base, colors, planetKey)
end

function Models.portal(base: CFrame): Model
	local model = newModel("Portal")
	local frame = Color3.fromRGB(180, 150, 240)
	for _, x in { -2.3, 2.3 } do
		Shapes.block(model, Vector3.new(0.9, 5.6, 0.9), at(base, x, 2.8, 0), frame)
	end
	Shapes.block(model, Vector3.new(5.8, 0.9, 1), at(base, 0, 5.9, 0), frame)
	local veil = Shapes.block(model, Vector3.new(3.8, 5.2, 0.2), at(base, 0, 2.7, 0), Color3.fromRGB(120, 100, 235))
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.45
	return model
end

-- Grosse flèche jaune qui montre où aller (tutoriel). La pointe est à l'origine, vers le bas.
function Models.arrow(): Model
	local model = newModel("GuideArrow")
	local yellow = Color3.fromRGB(255, 220, 40)
	local pieces = {
		Shapes.block(model, Vector3.new(0.8, 2, 0.8), CFrame.new(0, 2.6, 0), yellow),
		Shapes.block(model, Vector3.new(2.4, 0.5, 0.8), CFrame.new(0, 1.55, 0), yellow),
		Shapes.block(model, Vector3.new(1.6, 0.5, 0.8), CFrame.new(0, 1.05, 0), yellow),
		Shapes.block(model, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 0.4, 0), yellow),
	}
	for _, piece in pieces do
		piece.Material = Enum.Material.Neon
	end
	model.WorldPivot = CFrame.identity
	return model
end

return Models
