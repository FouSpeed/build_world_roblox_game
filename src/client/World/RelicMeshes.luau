--!strict
-- Chantier 9 : les reliques faites par Blender (famille "Relics" de MeshConfig, make_relics.py).
-- Main prend la couleur de la relique (RelicConfig) ; les ors, le métal et les lueurs sont fixes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Relics = require(Shared.Game.Relics)

local MeshKit = require(script.Parent.MeshKit)

local RelicMeshes = {}

type Style = MeshKit.Style

local FOLDER = "RelicMeshes"
local BLACK = Color3.new(0, 0, 0)

local function rgb(r: number, g: number, b: number): Style
	return { color = Color3.fromRGB(r, g, b) }
end

-- Les rôles aux couleurs fixes (mêmes valeurs que l'aperçu de make_relics.py).
local FIXED: { [string]: Style } = {
	Gold = rgb(255, 205, 50),
	DarkGold = rgb(215, 150, 25),
	Glow = { color = Color3.fromRGB(255, 232, 130), neon = true },
	Shine = { color = Color3.fromRGB(250, 246, 232), neon = true },
	Metal = rgb(215, 222, 235),
	Dark = rgb(60, 45, 40),
}

-- Copie la relique `key` dans `model`, centrée sur l'origine. Renvoie false si elle n'est pas
-- (encore) chargée : RelicModels fait alors les blocs.
function RelicMeshes.build(key: string, model: Model): boolean
	local template = MeshKit.template(FOLDER, key)
	local relic = Relics.get(key)
	if not template or not relic then
		return false
	end
	local styles: { [string]: Style } = {
		Main = { color = relic.Color },
		Shade = { color = relic.Color:Lerp(BLACK, 0.3) },
	}
	MeshKit.copy(template, model, CFrame.identity, function(role: string): Style
		return styles[role] or FIXED[role] or FIXED.Dark
	end)
	return true
end

return RelicMeshes
