--!strict
-- Les animaux : faits par Blender (AnimalMeshes), ou en pièces simples d'après leur apparence
-- (AnimalConfig) tant que le modèle n'est pas chargé.
-- Construits debout à l'origine, tournés vers -Z, pieds au sol.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local LootConfig = require(Shared.Config.LootConfig)
local Loot = require(Shared.Game.Loot)

local AnimalMeshes = require(script.Parent.AnimalMeshes)
local Shapes = require(script.Parent.Shapes)

local BLACK = Color3.fromRGB(25, 20, 30)
local WOOD = Color3.fromRGB(166, 112, 62)
local EARTH = Color3.fromRGB(140, 94, 56)
local GREEN = Color3.fromRGB(110, 220, 90)

local AnimalModels = {}

function AnimalModels.build(species: string, stars: number): Model
	local look = AnimalConfig.Looks[species]
	local role, rarity = Loot.parseSpecies(species)
	local model = Instance.new("Model")
	model.Name = species
	local s = look.Size

	local function block(size: Vector3, position: Vector3, color: Color3, angles: CFrame?): Part
		return Shapes.block(model, size * s, CFrame.new(position * s) * (angles or CFrame.identity), color)
	end
	local function ball(diameter: number, position: Vector3, color: Color3): Part
		return Shapes.ball(model, diameter * s, position * s, color)
	end

	-- Disque à la couleur de la rareté, sous les pattes.
	if rarity then
		local ring = Shapes.pillar(model, 3.2 * s, 0.12, CFrame.identity, LootConfig.RarityColors[rarity])
		ring.Transparency = if Loot.rank(rarity) >= 3 then 0.15 else 0.45
	end

	-- L'animal fait par Blender ; les blocs seulement s'il n'est pas chargé.
	if not AnimalMeshes.build(species, model) then
		AnimalModels.blocks(model, look, role, block, ball)
	end

	local anchor = Shapes.block(model, Vector3.one * 0.2, CFrame.new(0, 4.2 * s, 0), BLACK)
	anchor.Transparency = 1
	if stars > 0 then
		Shapes.sign(anchor, string.rep("★", stars), 2.6, 60).TextColor3 = Color3.fromRGB(255, 220, 60)
	end

	model.WorldPivot = CFrame.identity
	return model
end

-- L'animal en blocs (secours) : pattes, corps, tête, oreilles, extra et ce qu'il porte.
function AnimalModels.blocks(
	model: Model,
	look: AnimalConfig.Look,
	role: string?,
	block: (size: Vector3, position: Vector3, color: Color3, angles: CFrame?) -> Part,
	ball: (diameter: number, position: Vector3, color: Color3) -> Part
)
	-- Pattes, corps, tête et yeux
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.5, 0.7 } do
			block(Vector3.new(0.35, 0.6, 0.35), Vector3.new(x, 0.35, z), look.Accent)
		end
	end
	block(Vector3.new(1.7, 1.25, 2), Vector3.new(0, 1.25, 0.15), look.Body)
	ball(1.5, Vector3.new(0, 2.15, -0.9), look.Body)
	ball(0.7, Vector3.new(0, 1.9, -1.5), look.Accent)
	for _, x in { -0.35, 0.35 } do
		ball(0.28, Vector3.new(x, 2.4, -1.55), BLACK)
	end

	if look.Ears == "round" then
		for _, x in { -0.6, 0.6 } do
			ball(0.65, Vector3.new(x, 2.95, -0.75), look.Accent)
		end
	elseif look.Ears == "pointed" then
		for _, x in { -0.5, 0.5 } do
			block(Vector3.new(0.35, 0.8, 0.3), Vector3.new(x, 3.05, -0.75), look.Accent, CFrame.Angles(0, 0, -x * 0.7))
		end
	elseif look.Ears == "long" then
		for _, x in { -0.75, 0.75 } do
			block(Vector3.new(0.25, 1.1, 0.45), Vector3.new(x, 2.6, -0.7), look.Accent, CFrame.Angles(0, 0, x * 1.3))
		end
	elseif look.Ears == "antenna" then
		for _, x in { -0.35, 0.35 } do
			block(Vector3.new(0.12, 0.8, 0.12), Vector3.new(x, 3.1, -0.9), look.Accent, CFrame.Angles(0, 0, -x * 0.8))
			ball(0.3, Vector3.new(x * 1.9, 3.5, -0.9), look.Accent)
		end
	end

	if look.Extra == "tail" then
		ball(0.85, Vector3.new(0, 1.6, 1.4), look.Body)
		ball(0.7, Vector3.new(0, 2.15, 1.75), look.Accent)
	elseif look.Extra == "shell" then
		ball(1.9, Vector3.new(0, 2.15, 0.65), look.Accent)
	elseif look.Extra == "wings" then
		for _, x in { -1, 1 } do
			block(
				Vector3.new(1.5, 0.15, 1),
				Vector3.new(x * 1.45, 1.95, 0.3),
				look.Accent,
				CFrame.Angles(0, 0, x * 0.5)
			)
		end
	elseif look.Extra == "horn" then
		block(Vector3.new(0.22, 1, 0.22), Vector3.new(0, 3.15, -1.15), look.Accent, CFrame.Angles(-0.45, 0, 0))
	elseif look.Extra == "crest" then
		for index = 0, 2 do
			block(Vector3.new(0.3, 0.5, 0.35), Vector3.new(0, 2.1, -0.1 + index * 0.5), look.Accent, CFrame.Angles(0.5, 0, 0))
		end
	end

	-- Ce que l'animal sait faire : un panier, un bloc ou une feuille verte sur le dos.
	if role == "collector" then
		block(Vector3.new(1.1, 0.55, 0.8), Vector3.new(0, 2.15, 0.55), WOOD)
		ball(0.5, Vector3.new(0.2, 2.5, 0.55), Color3.fromRGB(255, 176, 46))
	elseif role == "placer" then
		block(Vector3.new(0.85, 0.85, 0.85), Vector3.new(0, 2.35, 0.65), EARTH)
		block(Vector3.new(0.9, 0.2, 0.9), Vector3.new(0, 2.85, 0.65), GREEN)
	else
		local leaf = block(Vector3.new(1, 0.12, 0.65), Vector3.new(0.15, 3.15, -0.7), GREEN, CFrame.Angles(0.2, 0.6, 0.35))
		leaf.Material = Enum.Material.Neon
		leaf.Transparency = 0.1
	end
end

return AnimalModels
