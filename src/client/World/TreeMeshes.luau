--!strict
-- Chantier 9 : les arbres faits par Blender (famille "Trees" de MeshConfig), aux mêmes
-- proportions que ceux en blocs de Models. Le feuillage prend la teinte de la rareté, les fruits
-- sa couleur ; l'arbre du vide garde ses couleurs, et son anneau et ses planètes tournent
-- (rangés dans les modèles "Ring" et "Orbit" qu'anime Models.spinner).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)

local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)
local MeshKit = require(script.Parent.MeshKit)

local TreeMeshes = {}

type Style = MeshKit.Style

local FOLDER = "TreeMeshes"
local LITE_FOLDER = "TreeLiteMeshes" -- les arbres peu détaillés, en qualité basse
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

-- Un peu plus saturée et lumineuse : sur un modèle lisse, la couleur paraît plus terne qu'en blocs.
local function vivid(color: Color3): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.15), math.min(1, v * 1.1))
end

-- La forme d'arbre de chaque style de planète (feuillu sinon).
local SHAPES: { [string]: string } = {
	desert = "cactus",
	ocean = "pine",
	lava = "charred",
	cosmic = "crystal",
	candy = "lollipop",
	mushroom = "toadstool",
	crystal = "sheaf",
	cloud = "cloudtree",
	toy = "cubestack",
}

-- Où pendent les fruits, à l'échelle 1 (les mêmes que les arbres en blocs).
local FRUITS: { [string]: { Vector3 } } = {
	leafy = { Vector3.new(1.4, 7.4, 1.4), Vector3.new(-2, 6.4, 0.9), Vector3.new(0.4, 6, -2.4) },
	cactus = { Vector3.new(0, 8.4, 0), Vector3.new(2.3, 6.8, 0), Vector3.new(-2.3, 7.4, 0) },
	pine = { Vector3.new(2.7, 2.7, 0.9), Vector3.new(-1.9, 4.5, 1.2), Vector3.new(0.4, 6.2, -1.5) },
	charred = { Vector3.new(0.95, 2.4, 0.4), Vector3.new(-0.55, 5.6, 0.95), Vector3.new(0.2, 7.5, 0) },
	crystal = { Vector3.new(2.8, 5.8, 0.3), Vector3.new(-2.3, 5.6, -0.4), Vector3.new(0.1, 8.7, 0) },
	lollipop = { Vector3.new(1.9, 6.8, 0), Vector3.new(-1.7, 7.3, 0), Vector3.new(0, 8.5, 0) },
	toadstool = { Vector3.new(0, 8, 0), Vector3.new(2.6, 7.1, 0.9), Vector3.new(-1.2, 7, -2.6) },
	sheaf = { Vector3.new(2.9, 5.5, 0), Vector3.new(-1.5, 5.2, -2.5), Vector3.new(0, 8.2, 0) },
	cloudtree = { Vector3.new(2.5, 7.9, 1.2), Vector3.new(-3.4, 7.9, -0.6), Vector3.new(-0.3, 10, -0.3) },
	cubestack = { Vector3.new(-0.9, 2.85, 0), Vector3.new(1.05, 4.95, 0), Vector3.new(-0.95, 6.75, 0) },
}

-- L'arbre du vide, le même partout.
local VOID: { [string]: Style } = {
	Trunk = { color = Color3.fromRGB(58, 34, 98) },
	TrunkDark = { color = Color3.fromRGB(40, 22, 72) },
	Night = { color = Color3.fromRGB(32, 22, 66) },
	Deep = { color = Color3.fromRGB(58, 38, 112) },
	Star = { color = Color3.fromRGB(255, 244, 190), neon = true },
	Ring = { color = Color3.fromRGB(205, 125, 255), neon = true },
	Planet1 = { color = Color3.fromRGB(255, 160, 80) },
	Planet2 = { color = Color3.fromRGB(90, 230, 235) },
}

-- Range `parts` dans un modèle `name` de `tree`, pivot en `center`, puis le penche de `tilt`.
local function group(tree: Model, name: string, parts: { BasePart }, center: CFrame, tilt: CFrame)
	local holder = Instance.new("Model")
	holder.Name = name
	for _, part in parts do
		part.Parent = holder
	end
	holder.WorldPivot = center
	holder.Parent = tree
	holder:PivotTo(center * tilt)
end

-- Les arbres à thème (planètes 6 à 10) n'ont pas de version légère : en qualité basse, ce sont les
-- blocs de Models (et aussi tant que le modèle 3D n'est pas envoyé sur Roblox).
local BLOCK_TREES = { candy = true, mushroom = true, crystal = true, cloud = true, toy = true }

-- Dessine l'arbre dans `model` si les modèles 3D sont chargés ; false sinon (les blocs de Models
-- prennent le relais). `foliage` et `fruit` : couleurs selon la rareté, `glowing` : fruits qui
-- brillent ; `scale` grandit avec le niveau.
function TreeMeshes.build(
	model: Model,
	base: CFrame,
	planet: PlanetCatalog.PlanetKind,
	kind: string,
	foliage: Color3,
	fruit: Color3,
	glowing: boolean,
	scale: number
): boolean
	if BLOCK_TREES[planet.Look.Tree] and kind ~= "unique" and GraphicsQuality.low() then
		return false
	end
	local name = if kind == "unique" then "void" else SHAPES[planet.Look.Tree] or "leafy"
	local folder = if GraphicsQuality.low() and MeshKit.template(LITE_FOLDER, name) then LITE_FOLDER else FOLDER
	local template = MeshKit.template(folder, name)
	local fruitTemplate = MeshKit.template(folder, "fruit")
	if not (template and fruitTemplate) then
		return false
	end
	local colors = planet.Colors
	foliage = vivid(foliage)

	if name == "void" then
		local ring, orbit = {}, {}
		MeshKit.copy(template, model, base, function(role: string): Style
			return VOID[role] or VOID.Trunk
		end, function(part: BasePart, role: string)
			if role == "Ring" then
				table.insert(ring, part)
			elseif role == "Planet1" or role == "Planet2" then
				table.insert(orbit, part)
			end
		end, scale)
		group(model, "Ring", ring, base * CFrame.new(0, 6.2 * scale, 0), CFrame.Angles(0.3, 0, 0.18))
		group(model, "Orbit", orbit, base * CFrame.new(0, 7.6 * scale, 0), CFrame.Angles(-0.2, 0, -0.35))
		return true
	end

	MeshKit.copy(template, model, base, function(role: string): Style
		if role == "Trunk" then
			return { color = colors.Trunk }
		elseif role == "TrunkDark" then
			return { color = colors.Trunk:Lerp(BLACK, 0.3) }
		elseif role == "Hollow" then
			return { color = Color3.fromRGB(32, 22, 18) }
		elseif role == "Rock" then
			return { color = Color3.fromRGB(142, 142, 154) }
		elseif role == "Obsidian" then
			return { color = Color3.fromRGB(40, 34, 44) }
		elseif role == "Flower" then
			return { color = Color3.fromRGB(255, 110, 150) }
		elseif role == "Pollen" then
			return { color = Color3.fromRGB(255, 220, 90) }
		elseif role == "Spine" then
			return { color = Color3.fromRGB(246, 240, 205) }
		elseif role == "FoliageDark" then
			return { color = foliage:Lerp(BLACK, 0.1) }
		elseif role == "FoliageLight" then
			-- Pointes des cristaux ; butte de sable au pied du cactus.
			return { color = if name == "cactus" then colors.TileLight else foliage:Lerp(WHITE, 0.3) }
		elseif role == "Cream" then
			return { color = Color3.fromRGB(255, 250, 238) }
		elseif role == "Detail" or role == "DetailAlt" then
			-- Couleurs propres à la planète (bonbons, cristal, nuages) ; le feuillage sinon.
			local own = if role == "Detail" then colors.Detail else colors.DetailAlt
			return { color = if own then (if name == "sheaf" then foliage:Lerp(own, 0.8) else own) else foliage }
		elseif role == "TileDark" then
			return { color = colors.TileDark }
		elseif role == "Star" then
			return { color = Color3.fromRGB(255, 244, 190), neon = true }
		elseif role == "Snow" then
			return { color = Color3.fromRGB(250, 253, 255) }
		elseif role == "Ember" then
			-- Un peu assombries : trop claires, les braises éblouissent et perdent leur couleur.
			return { color = foliage:Lerp(BLACK, 0.22), neon = true }
		end
		return { color = foliage }
	end, nil, scale)

	for _, spot in FRUITS[name] or {} do
		MeshKit.copy(fruitTemplate, model, base * CFrame.new(spot * scale), function(role: string): Style
			if role == "Fruit" then
				return { color = fruit, neon = glowing }
			elseif role == "Stem" then
				return { color = Color3.fromRGB(110, 72, 42) }
			elseif role == "Shine" then
				return { color = Color3.new(1, 1, 1) }
			end
			return { color = Color3.fromRGB(90, 170, 60) }
		end, nil, scale)
	end
	return true
end

return TreeMeshes
