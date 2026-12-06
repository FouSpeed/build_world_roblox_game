--!strict
-- Les modèles du décor des planètes (voir Shared/Planet/Scenery), en quelques pièces chacun, et
-- le ciel d'une planète : nuages, anneau et lune qui tournent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Scenery = require(Shared.Planet.Scenery)
local SphereMath = require(Shared.Planet.SphereMath)

local SceneryMeshes = require(script.Parent.SceneryMeshes)
local Shapes = require(script.Parent.Shapes)

type Colors = PlanetCatalog.Colors
type Draw = (parent: Instance, base: CFrame, size: number, colors: Colors) -> ()

local SceneryModels = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function neon(part: Part): Part
	part.Material = Enum.Material.Neon
	return part
end

local function ball(parent: Instance, base: CFrame, offset: Vector3, diameter: number, color: Color3): Part
	return Shapes.ball(parent, diameter, base:PointToWorldSpace(offset), color)
end

-- Bloc penché planté dans le sol : cristaux, pics et rochers.
local function shard(parent: Instance, base: CFrame, size: Vector3, tilt: number, turn: number, color: Color3): Part
	local cframe = base * CFrame.Angles(0, turn, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, size.Y * 0.4, 0)
	return Shapes.block(parent, size, cframe, color)
end

local draws: { [string]: Draw } = {
	lollipop = function(parent, base, size, colors)
		Shapes.pillar(parent, 0.18 * size, 1.4 * size, base, colors.Trunk)
		ball(parent, base, Vector3.new(0, 1.7, 0) * size, 0.9 * size, colors.Foliage)
		ball(parent, base, Vector3.new(0, 1.7, -0.4) * size, 0.4 * size, WHITE)
	end,
	gumdrop = function(parent, base, size, colors)
		local list = { colors.Leaf, colors.Detail :: Color3, colors.DetailAlt :: Color3 }
		ball(parent, base, Vector3.new(0, 0.2, 0) * size, 1.1 * size, list[1 + math.floor(size * 40) % 3])
	end,
	candycane = function(parent, base, size, _colors)
		local red = Color3.fromRGB(220, 35, 60)
		for stripe = 0, 4 do
			local spot = base * CFrame.new(0, stripe * 0.35 * size, 0)
			Shapes.pillar(parent, 0.3 * size, 0.35 * size, spot, if stripe % 2 == 0 then red else WHITE)
		end
		ball(parent, base, Vector3.new(0.2, 1.85, 0) * size, 0.34 * size, red)
		ball(parent, base, Vector3.new(0.48, 1.75, 0) * size, 0.32 * size, WHITE)
	end,
	cluster = function(parent, base, size, colors)
		Shapes.crystal(parent, base, 0.55 * size, 1.5 * size, colors.Foliage)
		Shapes.crystal(parent, base * CFrame.Angles(0, 0, -0.6), 0.4 * size, 1.1 * size, colors.Detail :: Color3)
		Shapes.crystal(parent, base * CFrame.Angles(0.55, 0, 0.35), 0.32 * size, 0.9 * size, colors.DetailAlt :: Color3)
	end,
	-- Un gros diamant à moitié enfoncé, pointe en l'air.
	diamond = function(parent, base, size, colors)
		local spot = base * CFrame.new(0, 0.55 * size, 0) * CFrame.Angles(-math.atan(math.sqrt(0.5)), 0, math.pi / 4)
		Shapes.block(parent, Vector3.one * (1.05 * size), spot, colors.Leaf).Reflectance = 0.3
	end,
	pearlrock = function(parent, base, size, colors)
		Shapes.ellipsoid(parent, Vector3.new(1.5, 1.1, 1.3) * size, base * CFrame.new(0, 0.2 * size, 0), colors.Trunk)
		Shapes.ellipsoid(parent, Vector3.new(0.8, 0.7, 0.8) * size, base * CFrame.new(0.75 * size, 0.1 * size, 0.2 * size), colors.TileDark)
	end,
	frozenpond = function(parent, base, size, colors)
		local ice = Shapes.pillar(parent, 2.4 * size, 0.1, base, colors.DetailAlt :: Color3)
		ice.Reflectance = 0.35
		-- Deux reflets courts, de côté : en croix au milieu, on aurait lu un signe « X ».
		for _, glint in { { x = -0.35, z = -0.25, length = 0.9 }, { x = 0.1, z = 0.3, length = 0.5 } } do
			local spot = base * CFrame.new(glint.x * size, 0.12, glint.z * size) * CFrame.Angles(0, 0.7, 0)
			Shapes.block(parent, Vector3.new(glint.length * size, 0.04, 0.12), spot, WHITE)
		end
	end,
	-- Un petit nuage posé au sol, doré par en dessous.
	cloudpuff = function(parent, base, size, colors)
		ball(parent, base, Vector3.new(0, 0.45, 0) * size, 1.1 * size, colors.Foliage)
		ball(parent, base, Vector3.new(0.6, 0.3, 0.1) * size, 0.8 * size, colors.Foliage)
		ball(parent, base, Vector3.new(-0.55, 0.3, -0.1) * size, 0.75 * size, colors.Foliage)
		ball(parent, base, Vector3.new(0.1, 0.12, 0.35) * size, 0.6 * size, colors.Foliage:Lerp(colors.Detail :: Color3, 0.5))
	end,
	-- Une colonne de nuage qui monte, de plus en plus petite.
	cloudtower = function(parent, base, size, colors)
		for step, puff in { { y = 0.4, d = 1.3 }, { y = 1.15, d = 1 }, { y = 1.75, d = 0.75 }, { y = 2.2, d = 0.5 } } do
			local x = if step % 2 == 0 then 0.15 else -0.1
			ball(parent, base, Vector3.new(x, puff.y, 0) * size, puff.d * size, colors.Foliage:Lerp(colors.Detail :: Color3, 0.3 - step * 0.07))
		end
	end,
	-- Une mare qui reflète le soleil couchant.
	sunpool = function(parent, base, size, colors)
		Shapes.pillar(parent, 2.4 * size, 0.1, base, colors.DetailAlt :: Color3).Reflectance = 0.3
		local glint = base * CFrame.new(-0.3 * size, 0.12, 0.2 * size) * CFrame.Angles(0, 0.5, 0)
		Shapes.block(parent, Vector3.new(0.8 * size, 0.04, 0.14), glint, WHITE)
	end,
	-- Une grande plume d'hirondelle plantée dans le sol, un peu penchée.
	feather = function(parent, base, size, colors)
		local lean = base * CFrame.Angles(0.25, 0, 0.15)
		Shapes.block(parent, Vector3.new(0.08, 1.9, 0.08) * size, lean * CFrame.new(0, 0.95 * size, 0), colors.Trunk)
		Shapes.ellipsoid(parent, Vector3.new(0.6, 1.5, 0.08) * size, lean * CFrame.new(0.12 * size, 1.2 * size, 0), colors.Foliage)
		Shapes.ellipsoid(parent, Vector3.new(0.4, 0.5, 0.09) * size, lean * CFrame.new(0.1 * size, 1.75 * size, 0), colors.Detail :: Color3)
	end,
	-- Deux ou trois cubes à jouer, empilés ou tombés à côté.
	blocks = function(parent, base, size, colors)
		local list = { colors.Detail :: Color3, colors.TileDark, colors.DetailAlt :: Color3 }
		local first = 1 + math.floor(size * 40) % 3
		Shapes.block(parent, Vector3.one * (0.7 * size), base * CFrame.new(0, 0.35 * size, 0), list[first])
		local top = base * CFrame.new(0.05 * size, 1.05 * size, 0) * CFrame.Angles(0, 0.4, 0)
		Shapes.block(parent, Vector3.one * (0.7 * size), top * CFrame.new(0, -0.35 * size, 0), list[first % 3 + 1])
		local fallen = base * CFrame.new(0.8 * size, 0.3 * size, 0.3 * size) * CFrame.Angles(0.3, 0.7, 0)
		Shapes.block(parent, Vector3.one * (0.6 * size), fallen, list[(first + 1) % 3 + 1])
	end,
	-- Un ballon à deux bandes de couleur.
	toyball = function(parent, base, size, colors)
		local center = base * CFrame.new(0, 0.6 * size, 0)
		Shapes.ball(parent, 1.2 * size, center.Position, colors.Detail :: Color3)
		for _, band in { { y = 0.2, color = colors.DetailAlt :: Color3 }, { y = -0.2, color = colors.TileLight } } do
			Shapes.pillar(parent, 1.17 * size, 0.18 * size, center * CFrame.new(0, (band.y - 0.09) * size, 0), band.color)
		end
	end,
	-- Une toupie rayée, penchée sur sa pointe.
	spinningtop = function(parent, base, size, colors)
		local tilt = base * CFrame.Angles(0.2, 0, 0.15)
		ball(parent, tilt, Vector3.new(0, 0.12, 0) * size, 0.25 * size, colors.Core)
		for step, disk in { { y = 0.2, d = 0.5 }, { y = 0.4, d = 0.95 }, { y = 0.62, d = 1.2 }, { y = 0.84, d = 0.9 } } do
			local paint = if step % 2 == 0 then colors.Detail :: Color3 else colors.TileLight
			Shapes.pillar(parent, disk.d * size, 0.22 * size, tilt * CFrame.new(0, disk.y * size, 0), paint)
		end
		Shapes.pillar(parent, 0.14 * size, 0.45 * size, tilt * CFrame.new(0, 1.05 * size, 0), colors.Core)
	end,
	-- Un gros crayon de couleur planté de biais.
	crayon = function(parent, base, size, colors)
		local list = { colors.Detail :: Color3, colors.TileDark, colors.DetailAlt :: Color3, colors.Leaf }
		local paint = list[1 + math.floor(size * 40) % 4]
		local lean = base * CFrame.Angles(0.35, 0, 0)
		Shapes.pillar(parent, 0.4 * size, 1.5 * size, lean, paint)
		Shapes.pillar(parent, 0.42 * size, 0.25 * size, lean * CFrame.new(0, 0.3 * size, 0), WHITE)
		ball(parent, lean, Vector3.new(0, 1.55, 0) * size, 0.32 * size, paint:Lerp(BLACK, 0.2))
	end,
	toadstool = function(parent, base, size, colors)
		Shapes.pillar(parent, 0.3 * size, 0.7 * size, base, colors.Trunk)
		local cap = base * CFrame.new(0, 0.75 * size, 0)
		Shapes.ellipsoid(parent, Vector3.new(1.2, 0.7, 1.2) * size, cap, colors.Foliage)
		for _, dot in { Vector3.new(0, 0.34, 0), Vector3.new(0.38, 0.22, 0.15), Vector3.new(-0.2, 0.22, -0.38) } do
			ball(parent, cap, dot * size, 0.18 * size, WHITE)
		end
	end,
	moss = function(parent, base, size, colors)
		Shapes.ellipsoid(parent, Vector3.new(1.6, 0.7, 1.4) * size, base, colors.TileDark:Lerp(BLACK, 0.12))
		Shapes.ellipsoid(parent, Vector3.new(0.9, 0.6, 0.9) * size, base * CFrame.new(0.7 * size, 0, 0.3 * size), colors.Detail :: Color3)
	end,
	fern = function(parent, base, size, colors)
		local green = colors.TileDark:Lerp(BLACK, 0.28)
		for leaf = 0, 4 do
			shard(parent, base, Vector3.new(0.34, 1.3, 0.1) * size, 0.75, leaf * math.pi * 2 / 5, green)
		end
	end,
	bush = function(parent, base, size, colors)
		ball(parent, base, Vector3.new(0, 0.45, 0) * size, 1.3 * size, colors.Foliage)
		ball(parent, base, Vector3.new(0.6, 0.3, 0.2) * size, 0.9 * size, colors.Foliage:Lerp(WHITE, 0.15))
	end,
	shrub = function(parent, base, size, colors)
		for turn = 0, 2 do
			shard(parent, base, Vector3.new(0.18, 1.1, 0.18) * size, 0.5, turn * 2.1, colors.Trunk)
		end
	end,
	flower = function(parent, base, size, colors)
		Shapes.pillar(parent, 0.14 * size, 0.8 * size, base, colors.Foliage:Lerp(BLACK, 0.2))
		ball(parent, base, Vector3.new(0, 0.9, 0) * size, 0.55 * size, colors.Leaf)
	end,
	mushroom = function(parent, base, size, colors)
		Shapes.pillar(parent, 0.35 * size, 0.8 * size, base, WHITE:Lerp(colors.Side, 0.2))
		neon(ball(parent, base, Vector3.new(0, 0.9, 0) * size, 0.9 * size, colors.Foliage))
	end,
	rock = function(parent, base, size, colors)
		shard(parent, base, Vector3.new(1, 0.7, 0.8) * size, 0.2, 0, colors.Side:Lerp(WHITE, 0.2))
	end,
	boulder = function(parent, base, size, colors)
		shard(parent, base, Vector3.new(1.4, 1.2, 1.3) * size, 0.35, 0, colors.Side)
		shard(parent, base, Vector3.new(0.8, 0.7, 0.9) * size, -0.3, 2, colors.Side:Lerp(WHITE, 0.2))
	end,
	crystal = function(parent, base, size, colors)
		neon(shard(parent, base, Vector3.new(0.45, 1.8, 0.45) * size, 0.15, 0, colors.Leaf))
		neon(shard(parent, base, Vector3.new(0.3, 1.1, 0.3) * size, 0.6, 2.4, colors.Foliage))
	end,
	ice = function(parent, base, size, colors)
		local color = WHITE:Lerp(colors.TileDark, 0.25)
		shard(parent, base, Vector3.new(0.55, 1.6, 0.55) * size, 0.12, 0, color).Transparency = 0.2
		shard(parent, base, Vector3.new(0.35, 1, 0.35) * size, 0.55, 2, color).Transparency = 0.2
	end,
	spike = function(parent, base, size, colors)
		shard(parent, base, Vector3.new(0.6, 1.9, 0.6) * size, 0.2, 0, colors.TileDark:Lerp(BLACK, 0.3))
		neon(shard(parent, base, Vector3.new(0.2, 0.8, 0.2) * size, 0.6, 3, colors.Core))
	end,
	dune = function(parent, base, size, colors)
		-- Une boule presque entièrement enfoncée : seul un dôme bas dépasse.
		ball(parent, base, Vector3.new(0, -1, 0) * size, 2.6 * size, colors.TileLight)
	end,
	mound = function(parent, base, size, _colors)
		ball(parent, base, Vector3.new(0, -0.5, 0) * size, 1.8 * size, Color3.fromRGB(245, 250, 255))
	end,
	pond = function(parent, base, size, _colors)
		local water = Shapes.pillar(parent, 2.4 * size, 0.1, base, Color3.fromRGB(80, 170, 235))
		water.Reflectance = 0.15
	end,
	pool = function(parent, base, size, colors)
		neon(Shapes.pillar(parent, 2.2 * size, 0.1, base, colors.Core))
	end,
}

-- Pose sur la case `tile` son décor, s'il y en a un (voir Scenery.at). `up` : direction du
-- centre de la case ; `radius` : hauteur du sol dans une direction ; `premium` : en qualité haute,
-- les modèles de Blender (SceneryMeshes) plutôt que les blocs, s'ils sont chargés.
function SceneryModels.decorate(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	tile: number,
	share: number,
	size: number,
	center: Vector3,
	up: Vector3,
	radius: (direction: Vector3) -> number,
	premium: boolean?
)
	local item = if Scenery.reserved(kind, tile) then nil else Scenery.at(kind, tile, share)
	if not item then
		return
	end
	local right = SphereMath.tangentUnit(up:Cross(Vector3.new(0.31, 0.57, 0.76)), up)
	local angle = math.pi / 2 / kind.TilesPerEdge -- ce que couvre une case
	local direction = (up + (right * item.x + right:Cross(up) * item.z) * angle).Unit
	local base = CFrame.fromMatrix(center + direction * radius(direction), SphereMath.tangentUnit(right, direction), direction)
	local place = base * CFrame.Angles(0, item.turn, 0)
	if premium and SceneryMeshes.build(parent, item.kind, place, size * item.scale, kind.Colors) then
		return
	end
	draws[item.kind](parent, place, size * item.scale, kind.Colors)
end

local CLOUD = Color3.fromRGB(250, 250, 255)
local SUNSET_CLOUDS = { Color3.fromRGB(255, 236, 222), Color3.fromRGB(255, 200, 170), Color3.fromRGB(240, 186, 210) }
local RING_PARTS = 36

export type SkyView = {
	update: (self: SkyView, time: number) -> (),
	destroy: (self: SkyView) -> (),
}

-- Le ciel de la planète d'indice `index` : `height` studs au-dessus du sol pour les nuages,
-- `reach` pour l'anneau ou la lune. `lean` : penchant de la planète.
function SceneryModels.sky(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	index: number,
	center: Vector3,
	height: number,
	reach: number,
	clouds: number,
	lean: CFrame?
): SkyView
	local leaning = lean or CFrame.identity
	local random = Random.new(Scenery.seed(kind) + index)
	local root = Instance.new("Folder")
	root.Name = "Sky"
	root.Parent = parent

	-- Un modèle qui tourne autour du centre de la planète, sur son propre axe.
	local turning: { { model: Model, axis: Vector3, speed: number } } = {}
	local function orbit(speed: number, axis: Vector3): Model
		local model = Instance.new("Model")
		model.WorldPivot = CFrame.new(center)
		model.Parent = root
		table.insert(turning, { model = model, axis = axis.Unit, speed = speed })
		return model
	end

	local size = math.clamp(kind.Radius * 0.14, 4, 11)
	-- La planète des Nuages en a deux fois plus, teintés par le coucher du soleil.
	local sunset = kind.Look.Ground == "cloud"
	local tints = if sunset then SUNSET_CLOUDS else { CLOUD }
	for _ = 1, if sunset then clouds * 2 else clouds do
		local tint = tints[random:NextInteger(1, #tints)]
		local direction = random:NextUnitVector()
		local side = direction:Cross(random:NextUnitVector()).Unit
		local model = orbit(random:NextNumber(0.02, 0.05), side)
		local position = center + direction * (kind.Radius + height)
		for puff = -1, 1 do
			local diameter = size * (if puff == 0 then 1 else 0.7)
			local cloud = Shapes.ball(model, diameter, position + side * (puff * size * 0.55), tint)
			cloud.Transparency = 0.25
		end
		model.WorldPivot = CFrame.new(center)
	end

	local spec = Scenery.sky(index)
	local distance = kind.Radius + reach
	if spec.ring then
		local tilt = CFrame.new(center) * leaning * CFrame.Angles(0.35, 0, 0.25)
		local model = orbit(0.03, tilt.UpVector)
		local length = 2 * math.pi * distance / RING_PARTS + 0.3
		for step = 1, RING_PARTS do
			local around = tilt * CFrame.Angles(0, step / RING_PARTS * math.pi * 2, 0) * CFrame.new(0, 0, distance)
			local color = kind.Colors.Leaf:Lerp(WHITE, if step % 2 == 0 then 0.55 else 0.3)
			local piece = Shapes.block(model, Vector3.new(length, 0.4, size * 0.5), around, color)
			piece.Transparency = 0.3
		end
		model.WorldPivot = CFrame.new(center)
	elseif spec.moon then
		local axis = leaning * Vector3.new(0.25, 1, 0.15)
		local model = orbit(0.08, axis)
		local start = axis.Unit:Cross(Vector3.xAxis).Unit
		local moon = center + start * distance
		Shapes.ball(model, size * 1.5, moon, Color3.fromRGB(205, 205, 215))
		Shapes.ball(model, size * 0.55, moon + Vector3.new(size * 0.55, size * 0.2, 0), Color3.fromRGB(165, 165, 180))
		model.WorldPivot = CFrame.new(center)
	end

	local last: number? = nil
	return {
		update = function(_, time: number)
			local dt = if last then time - (last :: number) else 0
			last = time
			for _, item in turning do
				local pivot = item.model:GetPivot()
				item.model:PivotTo(CFrame.new(center) * CFrame.fromAxisAngle(item.axis, item.speed * dt) * pivot.Rotation)
			end
		end,
		destroy = function(_)
			root:Destroy()
		end,
	}
end

return SceneryModels
