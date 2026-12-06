--!strict
-- Chantier 9 : la machine offerte (seule machine du jeu), faite par Blender en 6 formes (famille "Machines" de MeshConfig), refaites
-- en style « arrondi premium » (décembre 2026, très détaillées : de 4 000 à 12 000 triangles chacune). Les rôles
-- TileLight, TileDark, Glow et Leaf prennent les couleurs de la planète ; les autres sont fixes
-- (les mêmes que les machines en blocs de Models).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)

local MeshKit = require(script.Parent.MeshKit)

local MachineMeshes = {}

type Style = MeshKit.Style

local FOLDER = "MachineMeshes"
local DARK = Color3.fromRGB(52, 42, 38)

local FIXED: { [string]: Style } = {
	Inside = { color = Color3.fromRGB(30, 22, 26) },
	Wood = { color = Color3.fromRGB(166, 112, 62) },
	WoodDark = { color = Color3.fromRGB(110, 72, 42) },
	Metal = { color = Color3.fromRGB(110, 122, 142) },
	MetalDark = { color = DARK },
	Roller = { color = Color3.fromRGB(80, 80, 96) },
	RollerA = { color = Color3.fromRGB(80, 80, 96) },
	RollerB = { color = Color3.fromRGB(80, 80, 96) },
	Flywheel = { color = Color3.fromRGB(80, 80, 96) },
	TeethA = { color = DARK },
	TeethB = { color = DARK },
	FlywheelDark = { color = DARK },
	BellowsTop = { color = Color3.fromRGB(110, 72, 42) },
	IceCube = { color = Color3.fromRGB(196, 238, 255), glass = true, transparency = 0.25 },
	Clay = { color = Color3.fromRGB(198, 104, 62) },
	ClayDark = { color = Color3.fromRGB(146, 70, 44) },
	Frost = { color = Color3.fromRGB(118, 178, 222) },
	Rim = { color = Color3.fromRGB(246, 252, 255) },
	Ice = { color = Color3.fromRGB(196, 238, 255), glass = true, transparency = 0.25 },
	Stone = { color = Color3.fromRGB(112, 100, 120) },
	StoneAlt = { color = Color3.fromRGB(132, 118, 138) },
	StoneDark = { color = Color3.fromRGB(58, 50, 62) },
	Iron = { color = Color3.fromRGB(150, 156, 172) },
	Shell = { color = Color3.fromRGB(232, 230, 246) },
	Leather = { color = Color3.fromRGB(128, 78, 52) },
	FrostDark = { color = Color3.fromRGB(84, 142, 194) },
	Fire = { color = Color3.fromRGB(255, 125, 35), neon = true },
	ChimneyFire = { color = Color3.fromRGB(255, 125, 35), neon = true },
	FireHot = { color = Color3.fromRGB(255, 214, 70), neon = true },
	-- Machines à thème (planètes 6 à 10)
	AccentRed = { color = Color3.fromRGB(230, 70, 90) },
	AccentYellow = { color = Color3.fromRGB(255, 210, 80) },
	AccentBlue = { color = Color3.fromRGB(90, 170, 240) },
	AccentMint = { color = Color3.fromRGB(150, 225, 185) },
	AccentPink = { color = Color3.fromRGB(255, 150, 190) },
	Cream = { color = Color3.fromRGB(255, 244, 228) },
	CapSpots = { color = Color3.fromRGB(255, 244, 228) },
	Gill = { color = Color3.fromRGB(222, 200, 170) },
	Cloud = { color = Color3.fromRGB(240, 246, 255) },
	Wisp = { color = Color3.fromRGB(240, 246, 255) },
	StirRed = { color = Color3.fromRGB(230, 70, 90) },
	StirWhite = { color = Color3.fromRGB(255, 244, 228) },
	Key = { color = Color3.fromRGB(240, 200, 70) },
	Gear = { color = Color3.fromRGB(150, 156, 172) },
	GearB = { color = Color3.fromRGB(240, 200, 70) },
	Crank = { color = Color3.fromRGB(150, 156, 172) },
	CrankKnob = { color = Color3.fromRGB(230, 70, 90) },
	Wheel = { color = DARK },
}

-- La machine offerte de chaque style de planète.
local RECYCLERS: { [string]: string } = {
	earth = "crate",
	rock = "crusher",
	desert = "kiln",
	ocean = "press",
	lava = "forge",
	cosmic = "reactor",
	candy = "sweetpot",
	mushroom = "shroombin",
	crystal = "geode",
	cloud = "cloudtub",
	toy = "toybox",
}

-- Où attendent les feuilles sur la machine offerte (repère de la machine, sol à y = 0).
local LEAVES: { [string]: { Vector3 } } = {
	crate = { Vector3.new(-0.5, 0.4, 0.2), Vector3.new(0.6, 0.45, -0.5), Vector3.new(0.2, 0.55, 0.6), Vector3.new(0, 0.7, 0) },
	crusher = { Vector3.new(-0.6, 2.38, 0.42), Vector3.new(0.5, 2.38, -0.42), Vector3.new(0.3, 0, 2.1) },
	kiln = { Vector3.new(-1.3, 0.5, 0.9), Vector3.new(0.9, 0, 2.1), Vector3.new(0.4, 2.02, 0.3) },
	press = { Vector3.new(-0.9, 1.6, 0.8), Vector3.new(1, 1.6, 0.6), Vector3.new(-0.6, 1.6, -0.9) },
	forge = { Vector3.new(-1, 0, 2.3), Vector3.new(1, 0, 2.25), Vector3.new(-1, 2.75, 0.2) },
	reactor = { Vector3.new(-1.2, 0.5, 1), Vector3.new(1.3, 0.5, 0.7), Vector3.new(0.2, 0.5, 1.5) },
	sweetpot = { Vector3.new(-0.8, 2.75, 0.7), Vector3.new(0.5, 2.8, -0.6), Vector3.new(0.1, 2.85, 0.5) },
	shroombin = { Vector3.new(-0.7, 2.0, 0.8), Vector3.new(0.8, 2.0, 0.4), Vector3.new(0.2, 2.1, 1.0) },
	geode = { Vector3.new(-1.3, 2.0, 0.9), Vector3.new(1.35, 2.0, 0.6), Vector3.new(0.2, 2.0, 1.55) },
	cloudtub = { Vector3.new(-0.7, 2.0, 0.6), Vector3.new(0.8, 2.0, -0.2), Vector3.new(0.1, 2.0, 0.9) },
	toybox = { Vector3.new(-0.7, 2.15, 0.6), Vector3.new(0.7, 2.15, -0.5), Vector3.new(0.3, 2.15, 0.7) },
}

local function styleOf(role: string, colors: PlanetCatalog.Colors): Style
	if role == "TileLight" then
		return { color = colors.TileLight }
	elseif role == "TileDark" then
		return { color = colors.TileDark }
	elseif role == "Glow" or role == "Orb" or role == "Spinner" or role == "NodeX" or role == "NodeZ" then
		return { color = colors.DetailAlt or colors.Foliage, neon = true }
	elseif role == "Foliage" then
		return { color = colors.Foliage }
	elseif role == "Leaf" then
		return { color = colors.Leaf }
	elseif role == "Vein" then
		return { color = colors.Leaf:Lerp(Color3.new(0, 0, 0), 0.3) }
	end
	return FIXED[role] or FIXED.Metal
end

-- La machine `kind` posée sur `base`, ou nil si les modèles 3D ne sont pas chargés (les blocs de
-- Models prennent alors le relais). `style` : la forme de la machine offerte de la planète.
function MachineMeshes.build(kind: string, base: CFrame, colors: PlanetCatalog.Colors, style: string): Model?
	local name = if kind == "basic" then RECYCLERS[style] or "crate" else kind
	local template = MeshKit.template(FOLDER, name)
	if not template then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("Shape", name) -- pour MachineAnimator
	MeshKit.copy(template, model, base, function(role: string): Style
		return styleOf(role, colors)
	end)
	local leaf = MeshKit.template(FOLDER, "leaf")
	if kind == "basic" and leaf then
		for index, spot in LEAVES[name] or {} do
			local tilt = if index % 2 == 0 then 0.12 else -0.12
			local place = base * CFrame.new(spot) * CFrame.Angles(0, index * 2.1, 0) * CFrame.Angles(tilt, 0, 0)
			MeshKit.copy(leaf, model, place, function(role: string): Style
				return styleOf(role, colors)
			end)
		end
	end
	return model
end

return MachineMeshes
