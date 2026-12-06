--!strict
-- Le décor naturel des planètes (voir Shared/Planet/Scenery) fait par Blender en style « arrondi
-- premium » (assets/models/make_scenery.py, famille "Scenery" de MeshConfig), pour la qualité haute.
-- Chaque pièce porte le nom de son rôle : les rôles de la planète (Trunk, Foliage, Leaf, Detail...)
-- prennent ses couleurs, les autres sont dérivés d'elles ou fixes. La qualité basse garde les blocs
-- de SceneryModels, qui reprennent la main aussi quand les modèles 3D ne sont pas chargés.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)

local MeshKit = require(script.Parent.MeshKit)

local SceneryMeshes = {}

type Style = MeshKit.Style
type Colors = PlanetCatalog.Colors

local FOLDER = "SceneryMeshes"
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local FIXED: { [string]: Color3 } = {
	White = WHITE,
	Shine = WHITE,
	Spore = Color3.fromRGB(255, 240, 200),
	Red = Color3.fromRGB(220, 35, 60),
	Bow = Color3.fromRGB(80, 190, 110),
	Pearl = Color3.fromRGB(255, 244, 250),
	Rim = Color3.fromRGB(250, 245, 255),
	Gills = Color3.fromRGB(240, 220, 190),
	StemWhite = Color3.fromRGB(235, 230, 245),
	Berry = Color3.fromRGB(220, 60, 70),
	Center = Color3.fromRGB(255, 214, 70),
	Spot = WHITE,
	Snow = Color3.fromRGB(245, 250, 255),
	Glint = Color3.fromRGB(180, 225, 255),
	Water = Color3.fromRGB(80, 170, 235),
	Pebble = Color3.fromRGB(150, 150, 160),
	Pad = Color3.fromRGB(70, 160, 70),
	Ripple = Color3.fromRGB(235, 248, 255),
	Black = Color3.fromRGB(40, 40, 50),
}

-- Les pièces qui brillent, selon la sorte de décor.
local NEON: { [string]: { [string]: boolean } } = {
	crystal = { Leaf = true, Foliage = true },
	mushroom = { Foliage = true },
	spike = { Core = true },
	pool = { Core = true },
}

-- Les pièces qui reflètent, et de combien.
local SHINY: { [string]: { [string]: number } } = {
	diamond = { Leaf = 0.3 },
	frozenpond = { Pond = 0.35 },
	sunpool = { Pond = 0.3 },
	pearlrock = { Pearl = 0.3 },
	pond = { Water = 0.15 },
}

local function optional(color: Color3?, fallback: Color3): Color3
	return color or fallback
end

-- La couleur d'un rôle, selon la planète. `pick` : un nombre propre à cet exemplaire (couleurs
-- des bonbons, des cubes et des crayons).
local function colorOf(kind: string, role: string, colors: Colors, pick: number): Color3?
	local detail = optional(colors.Detail, colors.Foliage)
	local alt = optional(colors.DetailAlt, colors.Foliage)
	if role == "Trunk" then
		return colors.Trunk
	elseif role == "Foliage" then
		return colors.Foliage
	elseif role == "Leaf" then
		return colors.Leaf
	elseif role == "Detail" then
		return detail
	elseif role == "DetailAlt" then
		return alt
	elseif role == "TileLight" then
		return colors.TileLight
	elseif role == "TileDark" then
		return colors.TileDark
	elseif role == "Side" then
		return colors.Side
	elseif role == "Core" then
		return colors.Core
	elseif role == "Gum" then
		return ({ colors.Leaf, detail, alt })[pick % 3 + 1]
	elseif role == "BlockA" then
		return ({ detail, colors.TileDark, alt })[pick % 3 + 1]
	elseif role == "BlockB" then
		return ({ detail, colors.TileDark, alt })[(pick + 1) % 3 + 1]
	elseif role == "BlockC" then
		return ({ detail, colors.TileDark, alt })[(pick + 2) % 3 + 1]
	elseif role == "Paint" then
		return ({ detail, colors.TileDark, alt, colors.Leaf })[pick % 4 + 1]
	elseif role == "PaintTip" then
		return ({ detail, colors.TileDark, alt, colors.Leaf })[pick % 4 + 1]:Lerp(BLACK, 0.2)
	elseif role == "FoliageLight" then
		return colors.Foliage:Lerp(WHITE, 0.15)
	elseif role == "Tint" then
		return colors.Foliage:Lerp(detail, 0.5)
	elseif string.sub(role, 1, 5) == "Cloud" then
		local step = (tonumber(string.sub(role, 6)) or 0) + 1
		return colors.Foliage:Lerp(detail, 0.3 - step * 0.07)
	elseif role == "Pond" then
		return alt
	elseif role == "Moss" then
		return colors.TileDark:Lerp(BLACK, 0.12)
	elseif role == "Green" then
		return colors.TileDark:Lerp(BLACK, 0.28)
	elseif role == "Stem" then
		if kind == "fern" then
			return colors.TileDark:Lerp(BLACK, 0.4)
		end
		return colors.Foliage:Lerp(BLACK, 0.2) -- la tige d'une fleur
	elseif role == "Rock" or role == "RockLight" then
		return colors.Side:Lerp(WHITE, 0.2)
	elseif role == "RockDark" then
		return colors.Side:Lerp(BLACK, 0.2)
	elseif role == "Ice" then
		return WHITE:Lerp(colors.TileDark, 0.25)
	elseif role == "SpikeRock" then
		return colors.TileDark:Lerp(BLACK, 0.3)
	elseif role == "Ripple" and kind == "dune" then
		return colors.TileLight:Lerp(BLACK, 0.1)
	elseif role == "Crust" then
		return colors.TileDark:Lerp(BLACK, 0.5)
	end
	return FIXED[role]
end

-- Le décor `kind` posé sur `base`, grossi de `size`, ou false si les modèles 3D ne sont pas
-- chargés (les blocs de SceneryModels prennent alors le relais).
function SceneryMeshes.build(parent: Instance, kind: string, base: CFrame, size: number, colors: Colors): boolean
	local template = MeshKit.template(FOLDER, kind)
	if not template then
		return false
	end
	local pick = math.floor(size * 40)
	local neon = NEON[kind] or {}
	local shiny = SHINY[kind] or {}
	MeshKit.copy(template, parent, base, function(role: string): Style
		local look: Style = { color = colorOf(kind, role, colors, pick) or WHITE }
		if neon[role] then
			look.neon = true
		elseif kind == "ice" and role == "Ice" then
			look.transparency = 0.2
		elseif kind == "pond" and role == "Ripple" then
			look.transparency = 0.4
		end
		return look
	end, function(part: BasePart, role: string)
		part.Reflectance = shiny[role] or 0
	end, size)
	return true
end

return SceneryMeshes
