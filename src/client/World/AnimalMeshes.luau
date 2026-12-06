--!strict
-- Chantier 9 : les animaux faits par Blender (famille "Animals" de MeshConfig, make_animals.py).
-- Body et Accent prennent les couleurs de l'espèce (AnimalConfig) ; le panier ou le bloc de
-- terre est déjà sur le dos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)

local MeshKit = require(script.Parent.MeshKit)

local AnimalMeshes = {}

type Style = MeshKit.Style

local FOLDER = "AnimalMeshes"
local BLACK = Color3.new(0, 0, 0)

local function rgb(r: number, g: number, b: number): Style
	return { color = Color3.fromRGB(r, g, b) }
end

-- Les rôles aux couleurs fixes (mêmes valeurs que l'aperçu de make_animals.py).
local FIXED: { [string]: Style } = {
	Dark = rgb(25, 20, 30),
	EyeWhite = rgb(255, 255, 255),
	Light = rgb(240, 235, 225),
	Nose = rgb(255, 150, 170),
	Beak = rgb(255, 180, 40),
	Flame = { color = Color3.fromRGB(255, 150, 40), neon = true },
	Claw = rgb(240, 230, 215),
	Tooth = rgb(255, 255, 250),
	Wood = rgb(166, 112, 62),
	Fruit = rgb(255, 176, 46),
	Earth = rgb(140, 94, 56),
	Grass = rgb(110, 220, 90),
}

-- Le ventre et les joues du castor sont d'un brun clair.
local LIGHT: { [string]: Color3 } = {
	placer_rare = Color3.fromRGB(215, 175, 135),
}

-- Copie l'animal `species` dans `model`, à sa taille. Renvoie false s'il n'est pas (encore)
-- chargé : AnimalModels fait alors les blocs.
function AnimalMeshes.build(species: string, model: Model): boolean
	local template = MeshKit.template(FOLDER, species)
	local look = AnimalConfig.Looks[species]
	if not template or not look then
		return false
	end
	local styles: { [string]: Style } = {
		Body = { color = look.Body },
		Accent = { color = look.Accent },
		Shade = { color = look.Body:Lerp(BLACK, 0.35) },
		Glow = { color = look.Accent, neon = true },
	}
	local light = LIGHT[species]
	if light then
		styles.Light = { color = light }
	end
	-- Une pièce mobile s'appelle "<Rôle>_<Genre>_<pivot>" (AnimalAnimator) : le rôle est avant le premier « _ ».
	MeshKit.copy(template, model, CFrame.identity, function(name: string): Style
		local role = string.match(name, "^[^_]+") or name
		return styles[role] or FIXED[role] or FIXED.Dark
	end, nil, look.Size)
	return true
end

return AnimalMeshes
