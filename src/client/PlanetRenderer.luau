--!strict
-- Dessine une planète avec des pièces Roblox simples : tuiles, falaises et noyau lumineux.
-- Ces pièces sont décoratives (aucune collision) : le déplacement est calculé par PlanetMotor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)

local PlanetRenderer = {}

local function decorate(part: BasePart, color: Color3, parent: Instance)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

-- Un triangle plat est formé de deux cales dos à dos.
-- Les points sont relatifs au centre de la planète, `origin`.
local function triangle(
	origin: Vector3,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	thickness: number,
	color: Color3,
	parent: Instance
)
	-- Décale vers l'intérieur pour que la face du dessus passe exactement par les trois points.
	local normal = (b - a):Cross(c - a).Unit
	if normal:Dot(a + b + c) < 0 then
		normal = -normal
	end
	local offset = normal * (-thickness / 2)
	a, b, c = a + offset, b + offset, c + offset

	-- Place le côté le plus long entre b et c.
	local ab, ac, bc = b - a, c - a, c - b
	local abSquared, acSquared, bcSquared = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abSquared > acSquared and abSquared > bcSquared then
		c, a = a, c
	elseif acSquared > bcSquared and acSquared > abSquared then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b

	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))

	local first = Instance.new("WedgePart")
	first.Size = Vector3.new(thickness, height, math.abs(ab:Dot(back)))
	first.CFrame = CFrame.fromMatrix(origin + (a + b) / 2, right, up, back)
	decorate(first, color, parent)

	local second = Instance.new("WedgePart")
	second.Size = Vector3.new(thickness, height, math.abs(ac:Dot(back)))
	second.CFrame = CFrame.fromMatrix(origin + (a + c) / 2, -right, up, -back)
	decorate(second, color, parent)
end

local function drawTile(surface: PlanetSurface.Surface, tileId: number, color: Color3, parent: Instance)
	local definition = surface.definition
	local corners = surface:tileCorners(tileId)
	local a, b, c, d = corners[1], corners[2], corners[3], corners[4]
	local model = Instance.new("Model")
	model.Name = `Tile{tileId}`
	-- Même diagonale (a-c) que PlanetSurface.groundRadius.
	triangle(definition.Center, a, b, c, definition.TileThickness, color, model)
	triangle(definition.Center, a, c, d, definition.TileThickness, color, model)
	model.Parent = parent
end

local function drawCliff(surface: PlanetSurface.Surface, edge: PlanetSurface.Edge, parent: Instance)
	local definition = surface.definition
	local middle = (edge.a + edge.b) / 2
	local along = (edge.b - edge.a).Unit
	local radial = (middle - along * middle:Dot(along)).Unit
	local outward = along:Cross(radial).Unit

	local corners = surface:tileCorners(edge.tileId)
	local tileCenter = (corners[1] + corners[3]) / 2
	if outward:Dot(tileCenter - middle) > 0 then
		outward = -outward
	end

	local position = middle
		- radial * (definition.TileThickness + definition.CliffDepth / 2)
		- outward * (definition.CliffThickness / 2)

	local wall = Instance.new("Part")
	wall.Name = "Cliff"
	wall.Size = Vector3.new((edge.b - edge.a).Magnitude, definition.CliffDepth, definition.CliffThickness)
	wall.CFrame = CFrame.fromMatrix(definition.Center + position, along, radial, along:Cross(radial))
	decorate(wall, definition.Colors.Soil, parent)
end

function PlanetRenderer.render(surface: PlanetSurface.Surface): Model
	local definition = surface.definition
	local planet = Instance.new("Model")
	planet.Name = "Planet"

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.one * definition.CoreRadius * 2
	core.Position = definition.Center
	decorate(core, definition.Colors.Core, planet)
	core.Material = Enum.Material.Neon

	local spawn = definition.Spawn
	local n = surface.tilesPerEdge
	local spawnId = CubeSphere.tileId(CubeSphere.faceIndex(spawn.Face), spawn.I, spawn.J, n)

	local tiles = Instance.new("Folder")
	tiles.Name = "Tiles"
	tiles.Parent = planet
	for tileId in surface.placed do
		local _, i, j = CubeSphere.fromId(tileId, n)
		local color = if tileId == spawnId
			then definition.Colors.Spawn
			elseif (i + j) % 2 == 0 then definition.Colors.GrassLight
			else definition.Colors.GrassDark
		drawTile(surface, tileId, color, tiles)
	end

	local cliffs = Instance.new("Folder")
	cliffs.Name = "Cliffs"
	cliffs.Parent = planet
	for _, edge in surface.borderEdges do
		drawCliff(surface, edge, cliffs)
	end

	planet.Parent = workspace
	return planet
end

return PlanetRenderer
