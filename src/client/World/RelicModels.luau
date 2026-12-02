--!strict
-- Les reliques : faites par Blender (RelicMeshes), ou ici en blocs tant que le modèle n'est pas
-- chargé. De petits trésors dont la forme dit le bonus.
-- Chaque modèle est construit autour de l'origine, face vers +Z, et se déplace avec PivotTo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Relics = require(Shared.Game.Relics)

local RelicMeshes = require(script.Parent.RelicMeshes)
local Shapes = require(script.Parent.Shapes)

local GOLD = Color3.fromRGB(255, 205, 50)
local LIGHT_GOLD = Color3.fromRGB(255, 232, 130)
local DARK_GOLD = Color3.fromRGB(215, 150, 25)
local METAL = Color3.fromRGB(215, 222, 235)
local WHITE = Color3.fromRGB(250, 246, 232)
local DARK = Color3.fromRGB(60, 45, 40)
local GREEN = Color3.fromRGB(90, 200, 90)

local function shine(part: BasePart): BasePart
	part.Material = Enum.Material.Neon
	return part
end

-- Cylindre plat vu de face (son axe vers le joueur).
local function disc(model: Instance, diameter: number, thickness: number, at: Vector3, color: Color3): Part
	local part = Shapes.pillar(model, diameter, thickness, CFrame.new(), color)
	part.CFrame = CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0)
	return part
end

-- Bloc posé à `at`, tourné de `turn` autour de l'axe vers le joueur.
local function slab(model: Instance, size: Vector3, at: Vector3, color: Color3, turn: number?): Part
	return Shapes.block(model, size, CFrame.new(at) * CFrame.Angles(0, 0, turn or 0), color)
end

-- Petite étoile à huit branches : deux carrés croisés.
local function star(model: Instance, size: number, at: Vector3, color: Color3)
	for index = 0, 1 do
		shine(slab(model, Vector3.new(size, size, 0.12), at + Vector3.zAxis * (index * 0.02), color, index * math.pi / 4))
	end
end

-- Triangle plat face au joueur, d'épaisseur `thickness`, centré en profondeur.
local function flat(model: Instance, a: Vector2, b: Vector2, c: Vector2, thickness: number, color: Color3)
	local function lift(point: Vector2): Vector3
		return Vector3.new(point.X, point.Y, thickness / 2)
	end
	Shapes.triangle(model, Vector3.zero, lift(a), lift(b), lift(c), thickness, color)
end

local builders: { [string]: (Instance, Color3) -> () } = {
	-- Grande pièce d'or
	coins = function(model, color)
		disc(model, 3.4, 0.45, Vector3.zero, DARK_GOLD)
		disc(model, 2.8, 0.6, Vector3.zero, color)
		for side = -1, 1, 2 do
			star(model, 1.1, Vector3.new(0, 0, side * 0.34), LIGHT_GOLD)
		end
	end,

	-- Feuille de cristal à facettes
	leaves = function(model, color)
		local light = color:Lerp(Color3.new(1, 1, 1), 0.4)
		local dark = color:Lerp(Color3.new(0, 0, 0), 0.2)
		-- Un bord de la pointe à la queue, arrondi : une facette entre deux de ses points.
		local middle = Vector2.new(0, 0.1)
		local edge = {
			Vector2.new(0, 2),
			Vector2.new(0.85, 1.15),
			Vector2.new(1.25, 0.15),
			Vector2.new(0.9, -0.8),
			Vector2.new(0, -1.35),
		}
		for index = 1, #edge - 1 do
			local from, to = edge[index], edge[index + 1]
			local even = index % 2 == 0
			flat(model, from, to, middle, 0.45, if even then color else dark)
			local mirrored = Vector2.new(-1, 1)
			flat(model, from * mirrored, to * mirrored, middle, 0.45, if even then light else color)
		end
		-- Les nervures
		shine(slab(model, Vector3.new(0.14, 2.9, 0.55), Vector3.new(0, 0.15, 0), WHITE))
		for side = -1, 1, 2 do
			for _, height in { -0.35, 0.55 } do
				local at = Vector3.new(side * 0.4, height + 0.3, 0)
				shine(slab(model, Vector3.new(0.1, 1, 0.52), at, WHITE, -side * 0.85))
			end
		end
		slab(model, Vector3.new(0.22, 0.8, 0.3), Vector3.new(0.18, -1.6, 0), dark, 0.45)
	end,

	-- Engrenage doré
	recycle = function(model, color)
		for index = 1, 8 do
			local angle = index / 8 * math.pi * 2
			local at = Vector3.new(math.cos(angle), math.sin(angle), 0) * 1.4
			slab(model, Vector3.new(0.75, 0.65, 0.55), at, GOLD, angle)
		end
		disc(model, 2.7, 0.6, Vector3.zero, GOLD)
		disc(model, 1.7, 0.75, Vector3.zero, color)
		disc(model, 0.7, 0.9, Vector3.zero, DARK)
	end,

	-- Truelle étoilée
	build = function(model, color)
		flat(model, Vector2.new(0, -1.9), Vector2.new(-1.25, 0.2), Vector2.new(1.25, 0.2), 0.3, METAL)
		slab(model, Vector3.new(0.35, 0.65, 0.3), Vector3.new(0, 0.45, 0), DARK_GOLD)
		Shapes.pillar(model, 0.65, 1.15, CFrame.new(0, 0.7, 0), color)
		Shapes.ball(model, 0.8, Vector3.new(0, 1.9, 0), GOLD)
		for side = -1, 1, 2 do
			star(model, 0.6, Vector3.new(0, -0.45, side * 0.2), GOLD)
		end
	end,

	-- Livre magique
	xp = function(model, color)
		for side = -1, 1, 2 do
			slab(model, Vector3.new(2.5, 3.1, 0.22), Vector3.new(0, 0, side * 0.42), color)
			for corner = -1, 1, 2 do
				slab(model, Vector3.new(0.5, 0.5, 0.26), Vector3.new(1.02, corner * 1.32, side * 0.43), GOLD)
			end
		end
		slab(model, Vector3.new(0.3, 3.1, 1.06), Vector3.new(-1.2, 0, 0), color:Lerp(Color3.new(0, 0, 0), 0.25))
		slab(model, Vector3.new(2.25, 2.85, 0.65), Vector3.new(0, 0, 0), WHITE)
		star(model, 0.8, Vector3.new(0, 0.1, 0.58), LIGHT_GOLD)
		slab(model, Vector3.new(0.3, 0.9, 0.12), Vector3.new(0.4, -1.75, 0), Color3.fromRGB(230, 80, 90))
	end,

	-- Goutte de planète, avec son anneau
	resource = function(model, color)
		Shapes.ball(model, 2.4, Vector3.new(0, -0.35, 0), color)
		Shapes.ball(model, 1.75, Vector3.new(0, 0.55, 0), color)
		Shapes.ball(model, 1.05, Vector3.new(0, 1.25, 0), color)
		Shapes.ball(model, 0.5, Vector3.new(0, 1.8, 0), color)
		Shapes.ball(model, 1, Vector3.new(0.55, -0.1, 0.75), GREEN)
		Shapes.ball(model, 0.8, Vector3.new(-0.7, -0.8, 0.5), GREEN)
		Shapes.ball(model, 0.9, Vector3.new(-0.35, -0.35, -0.8), GREEN)
		local tilt = CFrame.new(0, -0.35, 0) * CFrame.Angles(0.35, 0, 0.3)
		local segments = 18
		for index = 1, segments do
			local angle = index / segments * math.pi * 2
			local at = tilt * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 1.8)
			shine(Shapes.block(model, Vector3.new(0.65, 0.16, 0.22), at, GOLD))
		end
	end,
}

local RelicModels = {}

function RelicModels.create(key: string): Model
	local relic = assert(Relics.get(key), `Relique inconnue : {key}`)
	local model = Instance.new("Model")
	model.Name = `Relic_{key}`
	-- La relique faite par Blender ; les blocs seulement si elle n'est pas chargée.
	if not RelicMeshes.build(key, model) then
		builders[key](model, relic.Color)
	end
	model.WorldPivot = CFrame.new()
	return model
end

return RelicModels
