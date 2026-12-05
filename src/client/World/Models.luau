--!strict
-- Les objets posés sur une planète, assemblés avec des pièces simples. `base` est un repère
-- au sol : son "haut" part du centre de la planète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)

local MachineMeshes = require(script.Parent.MachineMeshes)
local Shapes = require(script.Parent.Shapes)
local TreeAura = require(script.Parent.TreeAura)
local TreeMeshes = require(script.Parent.TreeMeshes)

local WOOD = Color3.fromRGB(166, 112, 62)
local DARK_WOOD = Color3.fromRGB(110, 72, 42)
local METAL = Color3.fromRGB(110, 122, 142)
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

-- Le feuillage d'un arbre issu d'une graine est teinté à la couleur de sa rareté.
local function foliageColor(colors: PlanetCatalog.Colors, kind: string): Color3
	if kind == "basic" then
		return colors.Foliage
	end
	return colors.Foliage:Lerp(LootConfig.RarityColors[kind], 0.55)
end

-- Style cosmique : des cristaux dressés sur un tronc.
local function crystal(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	Shapes.pillar(model, 1.3 * s, 3.8 * s, base, colors.Trunk)
	-- Un cristal : un prisme penché, terminé par une pointe en losange.
	local function shard(foot: CFrame, width: number, height: number)
		local body = foot * CFrame.Angles(0, math.pi / 4, 0)
		Shapes.block(model, Vector3.new(width, height, width) * s, at(body, 0, height / 2 * s, 0), foliage)
		local tip = at(foot, 0, height * s, 0) * CFrame.Angles(0, math.pi / 4, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
		Shapes.block(model, Vector3.one * (width * 0.72 * s), tip, foliage:Lerp(Color3.new(1, 1, 1), 0.3))
	end
	shard(at(base, 0, 3.4 * s, 0), 1.7, 4)
	shard(at(base, 0.5 * s, 3.2 * s, 0.2 * s) * CFrame.Angles(0, 0, -0.65), 1.15, 3)
	shard(at(base, -0.5 * s, 3.4 * s, -0.2 * s) * CFrame.Angles(0.2, 0, 0.7), 1, 2.6)
	shard(at(base, 0, 3.2 * s, -0.5 * s) * CFrame.Angles(-0.7, 0, 0), 0.9, 2.2)
	return { Vector3.new(2.8, 5.8, 0.3), Vector3.new(-2.3, 5.6, -0.4), Vector3.new(0.1, 8.7, 0) }
end

-- Chaque forme d'arbre dessine son bois et son feuillage et dit où accrocher les fruits, en
-- studs à l'échelle 1. Toutes tiennent dans le même volume (9 studs de haut, 4 de rayon).
type Shape = (model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number) -> { Vector3 }

-- Terre et Roche : un tronc et des boules de feuillage.
local function leafy(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	Shapes.pillar(model, 1.4 * s, 5 * s, base, colors.Trunk)
	local function leaves(diameter: number, x: number, y: number, z: number)
		Shapes.ball(model, diameter * s, at(base, x * s, y * s, z * s).Position, foliage)
	end
	leaves(5, 0, 6.2, 0)
	leaves(3.4, 1.8, 5.2, 0.6)
	leaves(3, -1.7, 5.6, -0.8)
	return { Vector3.new(1.4, 7.4, 1.4), Vector3.new(-2, 6.4, 0.9), Vector3.new(0.4, 6, -2.4) }
end

-- Désert : un cactus à deux bras, fleuri au bout.
local function cactus(model: Model, base: CFrame, _: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	local function stem(x: number, y: number, diameter: number, height: number)
		Shapes.pillar(model, diameter * s, height * s, at(base, x * s, y * s, 0), foliage)
		Shapes.ball(model, diameter * s, at(base, x * s, (y + height) * s, 0).Position, foliage)
	end
	stem(0, 0, 1.9, 7.2)
	for _, arm in { { side = 1, y = 3.4, height = 2.6 }, { side = -1, y = 4.6, height = 2 } } do
		-- Le coude part à l'horizontale, puis le bras remonte.
		local elbow = at(base, 0, arm.y * s, 0) * CFrame.Angles(0, 0, -arm.side * math.pi / 2)
		Shapes.pillar(model, 1.2 * s, 2.3 * s, elbow, foliage)
		stem(arm.side * 2.3, arm.y, 1.2, arm.height)
	end
	return { Vector3.new(0, 8.4, 0), Vector3.new(2.3, 6.8, 0), Vector3.new(-2.3, 7.4, 0) }
end

-- Océan et glace : un sapin enneigé, en étages de plus en plus petits.
local SNOW = Color3.fromRGB(250, 253, 255)

local function pine(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	Shapes.pillar(model, 1.2 * s, 2.4 * s, base, colors.Trunk)
	local y = 2.2
	for _, width in { 5.8, 4.6, 3.3 } do
		for _, layer in { { width, 0.65, foliage }, { width - 0.7, 0.22, SNOW }, { width - 1.9, 0.9, foliage } } :: { any } do
			Shapes.pillar(model, layer[1] * s, layer[2] * s, at(base, 0, y * s, 0), layer[3])
			y += layer[2]
		end
	end
	Shapes.ball(model, 1.3 * s, at(base, 0, (y + 0.35) * s, 0).Position, SNOW)
	return { Vector3.new(2.7, 2.7, 0.9), Vector3.new(-1.9, 4.5, 1.2), Vector3.new(0.4, 6.2, -1.5) }
end

-- Lave : un arbre noir calciné, aux branches nues terminées par des boules de braise.
local function charred(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	Shapes.pillar(model, 1.6 * s, 6 * s, base, colors.Trunk)
	-- Un peu assombries : trop claires, les braises éblouissent et perdent leur couleur.
	local glow = foliage:Lerp(Color3.new(0, 0, 0), 0.22)
	local function ember(position: Vector3, diameter: number)
		Shapes.ball(model, diameter * s, position, glow).Material = Enum.Material.Neon
	end
	for _, branch in {
		{ y = 3.2, turn = 0, lean = 0.95, length = 3.2, ember = 1.25 },
		{ y = 4.1, turn = 2.4, lean = 0.8, length = 3, ember = 1.1 },
		{ y = 4.9, turn = 4.4, lean = 0.7, length = 2.6, ember = 0.95 },
	} do
		local limb = at(base, 0, branch.y * s, 0) * CFrame.Angles(0, branch.turn, 0) * CFrame.Angles(0, 0, -branch.lean)
		Shapes.pillar(model, 0.75 * s, branch.length * s, limb, colors.Trunk)
		ember((limb * CFrame.new(0, branch.length * s, 0)).Position, branch.ember)
	end
	ember(at(base, 0, 6.4 * s, 0).Position, 1.4)
	return { Vector3.new(0.95, 2.4, 0.4), Vector3.new(-0.55, 5.6, 0.95), Vector3.new(0.2, 7.5, 0) }
end

-- Bonbons : une sucette géante à spirale, et deux petites autour.
local function lollipop(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	local function candy(x: number, y: number, diameter: number, color: Color3)
		Shapes.pillar(model, 0.45 * s, y * s, base * CFrame.new(x * s, 0, 0), colors.Trunk)
		local disc = base * CFrame.new(x * s, y * s, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		for ring, paint in { color, Color3.new(1, 1, 1), color } do
			local width = diameter * (1 - (ring - 1) * 0.32) * s
			local thick = (0.7 + (ring - 1) * 0.12) * s
			Shapes.pillar(model, width, thick, disc * CFrame.new(0, -thick / 2, 0), paint)
		end
	end
	candy(0, 6, 4.6, foliage)
	candy(2.2, 2.6, 2, colors.Detail :: Color3)
	candy(-2.2, 3.4, 2, colors.DetailAlt :: Color3)
	return { Vector3.new(1.9, 6.8, 0), Vector3.new(-1.7, 7.3, 0), Vector3.new(0, 8.5, 0) }
end

-- Champignons géants : un grand champignon à pois et deux petits à son pied.
local CAP_DOT = Color3.fromRGB(255, 250, 238)

local function toadstool(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	local function grow(x: number, z: number, stem: number, width: number, height: number)
		Shapes.pillar(model, width * 0.23 * s, stem * s, at(base, x * s, 0, z * s), colors.Trunk)
		local cap = at(base, x * s, stem * s, z * s)
		Shapes.ellipsoid(model, Vector3.new(width, height, width) * s, cap, foliage)
		-- Les pois, à la surface du chapeau.
		for _, dot in {
			Vector3.new(0.45, 0.85, 0.3),
			Vector3.new(-0.6, 0.75, 0.25),
			Vector3.new(-0.15, 0.65, -0.75),
			Vector3.new(0.8, 0.35, -0.5),
			Vector3.new(-0.35, 0.35, 0.87),
		} do
			local unit = dot.Unit
			local spot = Vector3.new(unit.X * width, unit.Y * height, unit.Z * width) * 0.48
			Shapes.ball(model, width * 0.14 * s, cap:PointToWorldSpace(spot * s), CAP_DOT)
		end
	end
	grow(0, 0, 6.2, 6.4, 3.4)
	grow(2.4, 0.8, 1.8, 2.3, 1.3)
	grow(-2.3, -0.9, 2.6, 2, 1.15)
	return { Vector3.new(0, 8, 0), Vector3.new(2.6, 7.1, 0.9), Vector3.new(-1.2, 7, -2.6) }
end

-- Cristal : une gerbe de grandes pointes turquoise et roses sur un tronc court.
local function sheaf(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	Shapes.pillar(model, 2.2 * s, 1.8 * s, base, colors.Trunk)
	local pink = foliage:Lerp(colors.Detail :: Color3, 0.8)
	for index, spike in {
		{ turn = 0, lean = 0, width = 1.7, height = 5.8 },
		{ turn = 0, lean = 0.6, width = 1.2, height = 4.6 },
		{ turn = 2.1, lean = 0.65, width = 1.1, height = 4.4 },
		{ turn = 4.2, lean = 0.6, width = 1.1, height = 4.2 },
		{ turn = 1.05, lean = 1.05, width = 0.8, height = 2.9 },
		{ turn = 3.15, lean = 1.05, width = 0.8, height = 3 },
		{ turn = 5.25, lean = 1.05, width = 0.8, height = 2.7 },
	} do
		local foot = at(base, 0, 1.4 * s, 0) * CFrame.Angles(0, spike.turn, 0) * CFrame.Angles(0, 0, -spike.lean)
		Shapes.crystal(model, foot, spike.width * s, spike.height * s, if index % 2 == 0 then pink else foliage)
	end
	return { Vector3.new(2.9, 5.5, 0), Vector3.new(-1.5, 5.2, -2.5), Vector3.new(0, 8.2, 0) }
end

-- Nuages : un tronc fin qui zigzague, coiffé de grosses boules de nuage, dorées par en dessous.
local function cloudTree(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	local foot = base
	for _, bend in { 0.25, -0.35, 0.2 } do
		foot = foot * CFrame.Angles(0, 0, bend)
		Shapes.pillar(model, 0.7 * s, 2.2 * s, foot, colors.Trunk)
		foot = foot * CFrame.new(0, 2.2 * s, 0)
		-- Une boule à chaque coude, pour ne pas voir de cassure.
		Shapes.ball(model, 0.7 * s, foot.Position, colors.Trunk)
	end
	local top = base:PointToObjectSpace(foot.Position) / s
	local glow = foliage:Lerp(colors.Detail :: Color3, 0.45)
	for _, puff in {
		{ at = Vector3.new(0, 1.2, 0), size = 4.2, color = foliage },
		{ at = Vector3.new(2, 0.6, 0.6), size = 3, color = foliage },
		{ at = Vector3.new(-2, 0.7, -0.4), size = 3.2, color = foliage },
		{ at = Vector3.new(0.4, 0.5, 1.9), size = 2.8, color = foliage },
		{ at = Vector3.new(-0.3, 0.6, -1.9), size = 2.8, color = foliage },
		{ at = Vector3.new(0.6, 2.6, -0.3), size = 2.6, color = foliage },
		{ at = Vector3.new(1.2, -0.4, -0.6), size = 2, color = glow },
		{ at = Vector3.new(-1, -0.3, 0.9), size = 2, color = glow },
	} do
		Shapes.ball(model, puff.size * s, base:PointToWorldSpace((top + puff.at) * s), puff.color)
	end
	return { top + Vector3.new(3, 1.5, 1.2), top + Vector3.new(-3.1, 1.5, -0.6), top + Vector3.new(0.2, 3.85, -0.3) }
end

-- Jouets : une tour de cubes à jouer un peu de travers, chacun avec un carré clair sur deux faces,
-- et une boule au sommet. Les cubes décalés laissent des rebords où se posent les fruits.
local TOY_FACE = Color3.fromRGB(255, 250, 238)

local function cubeStack(model: Model, base: CFrame, colors: PlanetCatalog.Colors, foliage: Color3, s: number): { Vector3 }
	local y = 0
	local paints = { colors.Trunk, foliage, colors.TileDark, foliage }
	for index, cube in {
		{ width = 2.4, x = 0, turn = 0.1 },
		{ width = 2.1, x = 0.5, turn = -0.2 },
		{ width = 1.8, x = -0.4, turn = 0.25 },
		{ width = 1.5, x = 0.2, turn = -0.1 },
	} do
		local w = cube.width
		local center = at(base, cube.x * s, (y + w / 2) * s, 0) * CFrame.Angles(0, cube.turn, 0)
		Shapes.block(model, Vector3.one * (w * s), center, paints[index])
		for _, side in { 1, -1 } do
			Shapes.block(model, Vector3.new(w * 0.6, w * 0.6, 0.06) * s, center * CFrame.new(0, 0, side * w / 2 * s), TOY_FACE)
		end
		y += w
	end
	Shapes.ball(model, 1.4 * s, base:PointToWorldSpace(Vector3.new(0.2, y + 0.6, 0) * s), colors.DetailAlt :: Color3)
	return { Vector3.new(-0.9, 2.85, 0), Vector3.new(1.05, 4.95, 0), Vector3.new(-0.95, 6.75, 0) }
end

local treeShapes: { [string]: Shape } = {
	candy = lollipop,
	cloud = cloudTree,
	toy = cubeStack,
	crystal = sheaf,
	mushroom = toadstool,
	desert = cactus,
	ocean = pine,
	lava = charred,
	cosmic = crystal,
}

-- L'arbre unique, le même sur toutes les planètes : un « arbre du vide ».
local VOID_TRUNK = Color3.fromRGB(58, 34, 98)
local VOID_NIGHT = Color3.fromRGB(32, 22, 66)
local VOID_DEEP = Color3.fromRGB(58, 38, 112)
local VOID_STAR = Color3.fromRGB(255, 244, 190)
local VOID_RING = Color3.fromRGB(205, 125, 255)
local VOID_PLANETS = { Color3.fromRGB(255, 160, 80), Color3.fromRGB(90, 230, 235) }
local RING_PIECES = 14

-- Tronc violet nuit, feuillage sombre semé d'étoiles, anneau lumineux autour de la cime et
-- deux petites planètes en orbite. L'anneau et l'orbite tournent (voir `Models.spinner`).
local function voidTree(model: Model, base: CFrame, s: number)
	Shapes.pillar(model, 1.4 * s, 5 * s, base, VOID_TRUNK)
	local function ball(diameter: number, x: number, y: number, z: number, color: Color3): Part
		return Shapes.ball(model, diameter * s, base:PointToWorldSpace(Vector3.new(x, y, z) * s), color)
	end
	ball(5, 0, 6.2, 0, VOID_NIGHT)
	ball(3.4, 1.7, 5.2, 0.6, VOID_DEEP)
	ball(3, -1.6, 5.6, -0.8, VOID_DEEP)
	for _, spot in {
		Vector3.new(1.1, 8.3, 1.1),
		Vector3.new(-2.1, 6.8, 0.8),
		Vector3.new(0.3, 6.4, -2.55),
		Vector3.new(2.7, 6.1, 1.4),
		Vector3.new(-0.4, 5.8, 2.5),
		Vector3.new(-0.9, 8.4, -0.9),
	} do
		ball(0.55, spot.X, spot.Y, spot.Z, VOID_STAR).Material = Enum.Material.Neon
	end

	-- Un anneau penché, en petits segments.
	local ring = newModel("Ring")
	local tilt = base * CFrame.new(0, 6.2 * s, 0) * CFrame.Angles(0.3, 0, 0.18)
	local radius = 3.9 * s
	local length = 2 * math.pi * radius / RING_PIECES * 1.05
	for index = 1, RING_PIECES do
		local spot = tilt * CFrame.Angles(0, index / RING_PIECES * 2 * math.pi, 0) * CFrame.new(0, 0, -radius)
		local piece = Shapes.block(ring, Vector3.new(length, 0.18 * s, 0.32 * s), spot, VOID_RING)
		piece.Material = Enum.Material.Neon
	end
	ring.WorldPivot = tilt
	ring.Parent = model

	local orbit = newModel("Orbit")
	local axis = base * CFrame.new(0, 7.6 * s, 0) * CFrame.Angles(-0.2, 0, -0.35)
	for index, color in VOID_PLANETS do
		local side = if index == 1 then 1 else -1
		Shapes.ball(orbit, (1.15 - 0.3 * (index - 1)) * s, (axis * CFrame.new(side * 3.7 * s, 0, 0)).Position, color)
	end
	orbit.WorldPivot = axis
	orbit.Parent = model
end

-- Les parties d'un arbre qui tournent, et leur vitesse (radians par seconde).
local SPINS = { Ring = 0.7, Orbit = -1.1, Crown = 0.5 }

-- Anime ce qui tourne dans un arbre construit par `Models.tree` ; nil s'il n'y a rien.
function Models.spinner(tree: Model): ((time: number) -> ())?
	local moving: { { model: Model, start: CFrame, speed: number } } = {}
	for name, speed in SPINS do
		local part = tree:FindFirstChild(name)
		if part and part:IsA("Model") then
			table.insert(moving, { model = part, start = part.WorldPivot, speed = speed })
		end
	end
	if #moving == 0 then
		return nil
	end
	return function(time: number)
		for _, spin in moving do
			spin.model:PivotTo(spin.start * CFrame.Angles(0, (time * spin.speed) % (2 * math.pi), 0))
		end
	end
end

-- Désert : les bras des cactus sont tous dans le même plan. Chacun est donc tourné au hasard,
-- mais toujours pareil sur la même case. Rien à tourner pour les autres arbres.
function Models.facing(planet: PlanetCatalog.PlanetKind, tile: number): CFrame
	if planet.Look.Tree ~= "desert" then
		return CFrame.identity
	end
	return CFrame.Angles(0, Random.new(tile * 7919):NextNumber(0, 2 * math.pi), 0)
end

-- Le bois, le feuillage et les fruits.
local function grownTree(base: CFrame, planet: PlanetCatalog.PlanetKind, kind: string, scale: number): Model
	local model = newModel("Tree")
	local colors = planet.Colors
	local fruit = if kind == "basic" then colors.Leaf else LootConfig.RarityColors[kind]
	-- Les raretés les plus hautes ont des fruits qui brillent.
	local glowing = kind == "legendary" or kind == "mythic" or kind == "celestial"
	-- Fait par Blender si les modèles 3D sont chargés (TreeMeshes), en blocs sinon.
	if TreeMeshes.build(model, base, planet, kind, foliageColor(colors, kind), fruit, glowing, scale) then
		return model
	end
	if kind == "unique" then
		voidTree(model, base, scale)
		return model
	end
	local shape = treeShapes[planet.Look.Tree] or leafy
	for _, spot in shape(model, base, colors, foliageColor(colors, kind), scale) do
		local ball = Shapes.ball(model, 0.9 * scale, base:PointToWorldSpace(spot * scale), fruit)
		if glowing then
			ball.Material = Enum.Material.Neon
		end
	end
	return model
end

-- Un arbre de la planète, à la forme de celle-ci. Les arbres issus de graines ont le feuillage
-- teinté, des fruits à la couleur de leur rareté et des ornements d'autant plus riches qu'ils
-- sont rares (TreeAura) ; `scale` grandit avec le niveau. L'arbre unique a sa propre forme.
function Models.tree(base: CFrame, planet: PlanetCatalog.PlanetKind, kind: string, scale: number): Model
	local model = grownTree(base, planet, kind, scale)
	TreeAura.add(model, base, kind, scale)
	return model
end

-- Le même arbre vu de très loin, avec le moins de pièces possible.
function Models.distantTree(parent: Instance, base: CFrame, planet: PlanetCatalog.PlanetKind, kind: string, scale: number)
	local colors = planet.Colors
	local color = foliageColor(colors, kind)
	local s = scale
	local function pillar(x: number, y: number, diameter: number, height: number, paint: Color3)
		Shapes.pillar(parent, diameter * s, height * s, at(base, x * s, y * s, 0), paint)
	end
	local function ball(x: number, y: number, diameter: number, paint: Color3): Part
		return Shapes.ball(parent, diameter * s, at(base, x * s, y * s, 0).Position, paint)
	end
	if kind == "unique" then
		pillar(0, 0, 1.6, 5, VOID_TRUNK)
		ball(0, 6.2, 5.5, VOID_NIGHT)
		local ring = Shapes.pillar(parent, 9 * s, 0.3 * s, at(base, 0, 6 * s, 0), VOID_RING)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.45
		return
	end
	local shape = planet.Look.Tree
	if shape == "candy" then
		pillar(0, 0, 0.8, 6, colors.Trunk)
		ball(0, 6.4, 4.4, color)
	elseif shape == "crystal" then
		pillar(0, 0, 2.2, 1.8, colors.Trunk)
		for side = -1, 1 do
			local foot = at(base, 0, 1.4 * s, 0) * CFrame.Angles(0, 0, side * 0.7)
			local paint = if side == 0 then color else color:Lerp(colors.Detail :: Color3, 0.8)
			Shapes.crystal(parent, foot, (if side == 0 then 1.9 else 1.4) * s, (if side == 0 then 5.8 else 4.2) * s, paint)
		end
	elseif shape == "cloud" then
		pillar(0, 0, 0.8, 6.4, colors.Trunk)
		ball(0, 7.4, 5, color)
		ball(2.1, 6.8, 3.2, color)
		ball(-2.1, 6.9, 3.2, color)
	elseif shape == "toy" then
		local y = 0
		for index, cube in { { width = 2.4, x = 0 }, { width = 2.1, x = 0.5 }, { width = 1.8, x = -0.4 } } do
			local paint = if index == 2 then color else if index == 1 then colors.Trunk else colors.TileDark
			Shapes.block(parent, Vector3.one * (cube.width * s), at(base, cube.x * s, (y + cube.width / 2) * s, 0), paint)
			y += cube.width
		end
	elseif shape == "mushroom" then
		pillar(0, 0, 1.5, 6.2, colors.Trunk)
		Shapes.ellipsoid(parent, Vector3.new(6.4, 3.4, 6.4) * s, at(base, 0, 6.2 * s, 0), color)
	elseif shape == "desert" then
		pillar(0, 0, 2.6, 8.5, color)
		pillar(2.8, 3.2, 1.8, 3.6, color)
		pillar(-2.8, 4.4, 1.8, 3, color)
		Shapes.block(parent, Vector3.new(5.6, 1.5, 1.5) * s, at(base, 0, 4.4 * s, 0), color)
	elseif shape == "ocean" then
		pillar(0, 1.6, 6.8, 2, color)
		pillar(0, 3.6, 5, 2, color)
		pillar(0, 5.6, 3.2, 2, color)
		ball(0, 8.2, 2.2, SNOW)
	elseif shape == "lava" then
		pillar(0, 0, 1.8, 6, colors.Trunk)
		ball(0, 7, 4.4, color).Material = Enum.Material.Neon
		ball(2.6, 4.8, 2.6, color).Material = Enum.Material.Neon
	elseif shape == "cosmic" then
		pillar(0, 0, 1.6, 4, colors.Trunk)
		local diamond = at(base, 0, 6.6 * s, 0) * CFrame.Angles(0, math.pi / 4, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
		Shapes.block(parent, Vector3.one * (4.4 * s), diamond, color)
	else
		pillar(0, 0, 1.6, 5, colors.Trunk)
		ball(0, 6.2, 6.5, color)
	end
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

-- La machine de recyclage offerte au départ : une par planète.
type Recycler = (model: Model, base: CFrame, colors: PlanetCatalog.Colors) -> { Vector3 }

local function crate(model: Model, base: CFrame): { Vector3 }
	bin(model, base, 3.2, 1.8, WOOD, DARK_WOOD)
	return { Vector3.new(-0.5, 1.5, 0.2), Vector3.new(0.6, 1.3, -0.5), Vector3.new(0.2, 1.7, 0.6) }
end

local function crusher(model: Model, base: CFrame): { Vector3 }
	bin(model, base, 3.2, 1.8, METAL, DARK)
	Shapes.pillar(model, 1.6, 1.4, at(base, 0, 1.4, 0), Color3.fromRGB(80, 80, 96))
	return { Vector3.new(-0.5, 1.5, 0.2), Vector3.new(0.6, 1.3, -0.5), Vector3.new(0.2, 1.7, 0.6) }
end

-- Désert : un four en dôme de terre cuite, sa gueule rougeoyante et un bloc de grès.
local function kiln(model: Model, base: CFrame, colors: PlanetCatalog.Colors): { Vector3 }
	local clay, dark = Color3.fromRGB(198, 104, 62), Color3.fromRGB(146, 70, 44)
	Shapes.pillar(model, 3.5, 0.5, base, dark)
	Shapes.ball(model, 3.1, at(base, 0, 1.2, 0).Position, clay)
	Shapes.block(model, Vector3.new(1.4, 1.3, 0.4), at(base, 0, 0.95, 1.4), dark)
	Shapes.block(model, Vector3.new(0.9, 0.8, 0.2), at(base, 0, 0.85, 1.62), ORANGE).Material = Enum.Material.Neon
	Shapes.pillar(model, 0.8, 1.3, at(base, -0.5, 2.4, -0.4), clay)
	Shapes.pillar(model, 1, 0.3, at(base, -0.5, 3.6, -0.4), dark)
	Shapes.block(model, Vector3.new(1, 0.8, 1), at(base, 1.35, 0.9, 0.7), colors.TileLight)
	return { Vector3.new(-1.3, 0.9, 1), Vector3.new(0.5, 2.8, 0.2), Vector3.new(-0.9, 0.8, 1.5) }
end

-- Océan et glace : une cuve givrée surmontée d'un cube de glace.
local function press(model: Model, base: CFrame, colors: PlanetCatalog.Colors): { Vector3 }
	local frost, rim = Color3.fromRGB(118, 178, 222), Color3.fromRGB(246, 252, 255)
	bin(model, base, 3.2, 1.8, frost, rim)
	Shapes.block(model, Vector3.new(2.6, 0.3, 2.6), at(base, 0, 1.35, 0), colors.TileDark)
	local cube = Shapes.block(
		model,
		Vector3.one * 1.7,
		at(base, 0.1, 2.6, -0.1) * CFrame.Angles(0.15, 0.6, 0.1),
		Color3.fromRGB(196, 238, 255)
	)
	cube.Material = Enum.Material.Glass
	cube.Transparency = 0.25
	for _, x in { -1, -0.2, 0.9 } do
		Shapes.block(model, Vector3.new(0.22, 0.6 + (x + 1) * 0.15, 0.22), at(base, x, 1.35, 1.75), rim)
	end
	return { Vector3.new(-0.9, 1.7, 0.8), Vector3.new(1, 1.7, 0.6), Vector3.new(-0.6, 1.7, -0.9) }
end

-- Lave : une forge, son enclume sur le dessus et une cheminée rougeoyante.
local function forge(model: Model, base: CFrame): { Vector3 }
	local stone, iron = Color3.fromRGB(62, 54, 62), Color3.fromRGB(150, 156, 172)
	Shapes.block(model, Vector3.new(3.1, 0.4, 3.1), at(base, 0, 0.2, 0), DARK)
	Shapes.block(model, Vector3.new(2.7, 1.8, 2.7), at(base, 0, 1.2, 0), stone)
	Shapes.block(model, Vector3.new(1.5, 1, 0.2), at(base, 0, 1, 1.38), ORANGE).Material = Enum.Material.Neon
	Shapes.block(model, Vector3.new(0.9, 1.7, 0.9), at(base, -0.8, 2.9, -0.8), stone)
	Shapes.block(model, Vector3.new(0.7, 0.3, 0.7), at(base, -0.8, 3.85, -0.8), ORANGE).Material = Enum.Material.Neon
	Shapes.block(model, Vector3.new(0.6, 0.4, 0.5), at(base, 0.5, 2.3, 0.4), iron)
	Shapes.block(model, Vector3.new(1.6, 0.4, 0.75), at(base, 0.5, 2.7, 0.4), iron)
	return { Vector3.new(-0.9, 0.7, 1.55), Vector3.new(1, 0.6, 1.6), Vector3.new(-0.7, 2.3, 0.8) }
end

-- Style cosmique : un réacteur entouré d'un anneau lumineux.
local function reactor(model: Model, base: CFrame, colors: PlanetCatalog.Colors): { Vector3 }
	local shell = Color3.fromRGB(232, 230, 246)
	local glow = colors.DetailAlt or colors.Foliage
	Shapes.pillar(model, 3.4, 0.5, base, METAL)
	Shapes.pillar(model, 2.2, 1.4, at(base, 0, 0.5, 0), shell)
	Shapes.pillar(model, 2.5, 0.3, at(base, 0, 1.9, 0), METAL)
	Shapes.ball(model, 1.5, at(base, 0, 2.8, 0).Position, glow).Material = Enum.Material.Neon
	for index = 0, 11 do
		local around = base * CFrame.Angles(0, index * math.pi / 6, 0)
		Shapes.block(model, Vector3.new(0.85, 0.22, 0.26), at(around, 0, 2.8, 1.45), glow).Material = Enum.Material.Neon
	end
	return { Vector3.new(-1.2, 0.9, 1), Vector3.new(1.3, 0.8, 0.7), Vector3.new(0.2, 0.8, 1.55) }
end

local recyclers: { [string]: Recycler } = {
	earth = crate,
	rock = crusher,
	desert = kiln,
	ocean = press,
	lava = forge,
	cosmic = reactor,
}

local function basic(base: CFrame, colors: PlanetCatalog.Colors, style: string): Model
	local model = newModel("basic")
	-- Quelques feuilles attendent dessus ou devant.
	for _, spot in (recyclers[style] or crate)(model, base, colors) do
		Shapes.ball(model, 0.9, base:PointToWorldSpace(spot), colors.Leaf)
	end
	return model
end

local machines: { [string]: (CFrame, PlanetCatalog.Colors, string) -> Model } = {
	basic = basic,
}

-- `style` : la forme de la machine offerte de la planète. Faite par Blender si les modèles 3D
-- sont chargés (MachineMeshes), en blocs sinon.
function Models.machine(kind: string, base: CFrame, colors: PlanetCatalog.Colors, style: string): Model
	return MachineMeshes.build(kind, base, colors, style) or machines[kind](base, colors, style)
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
