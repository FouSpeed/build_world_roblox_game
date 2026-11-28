--!strict
-- État de la surface d'une planète : quelles tuiles sont posées, où sont les bords,
-- et comment retenir un personnage dessus. Aucune dépendance à la physique de Roblox.
-- Toutes les positions sont relatives au centre de la planète.

local PlanetConfig = require(script.Parent.Parent.Config.PlanetConfig)
local CubeSphere = require(script.Parent.CubeSphere)
local SphereMath = require(script.Parent.SphereMath)

export type Edge = {
	a: Vector3,
	b: Vector3,
	tileId: number, -- la tuile posée à laquelle appartient ce bord
}

type SurfaceData = {
	definition: PlanetConfig.PlanetDefinition,
	radius: number,
	tilesPerEdge: number,
	placed: { [number]: boolean },
	placedCount: number,
	borderEdges: { Edge },
	nearbyEdges: { [number]: { Edge } },
}

local PlanetSurface = {}
PlanetSurface.__index = PlanetSurface

export type Surface = typeof(setmetatable({} :: SurfaceData, PlanetSurface))

local RESOLVE_ITERATIONS = 4

-- Coins d'une tuile dans l'ordre (0,0), (1,0), (1,1), (0,1).
local CORNERS = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }

function PlanetSurface.tileCorners(self: Surface, tileId: number): { Vector3 }
	local n = self.tilesPerEdge
	local faceIndex, i, j = CubeSphere.fromId(tileId, n)
	local corners = {}
	for index, offset in CORNERS do
		corners[index] = CubeSphere.direction(faceIndex, i + offset[1], j + offset[2], n) * self.radius
	end
	return corners
end

local function cornerKeys(tileId: number, n: number): { string }
	local faceIndex, i, j = CubeSphere.fromId(tileId, n)
	local keys = {}
	for index, offset in CORNERS do
		keys[index] = CubeSphere.vertexKey(faceIndex, i + offset[1], j + offset[2], n)
	end
	return keys
end

local function buildEdges(self: Surface)
	local n = self.tilesPerEdge

	-- Un bord est une arête touchée par une seule tuile posée.
	local seen: { [string]: { count: number, tileId: number, first: number, keys: { string } } } = {}
	for tileId in self.placed do
		local keys = cornerKeys(tileId, n)
		for side = 1, 4 do
			local first, second = keys[side], keys[side % 4 + 1]
			local edgeKey = if first < second then `{first}|{second}` else `{second}|{first}`
			local entry = seen[edgeKey]
			if entry then
				entry.count += 1
			else
				seen[edgeKey] = { count = 1, tileId = tileId, first = side, keys = { first, second } }
			end
		end
	end

	local byVertex: { [string]: { Edge } } = {}
	for _, entry in seen do
		if entry.count == 1 then
			local corners = PlanetSurface.tileCorners(self, entry.tileId)
			local edge: Edge = { a = corners[entry.first], b = corners[entry.first % 4 + 1], tileId = entry.tileId }
			table.insert(self.borderEdges, edge)
			for _, key in entry.keys do
				local list = byVertex[key]
				if not list then
					list = {}
					byVertex[key] = list
				end
				table.insert(list, edge)
			end
		end
	end

	-- Pour chaque tuile, les bords assez proches pour gêner un personnage qui s'y trouve.
	for tileId in self.placed do
		local list: { Edge } = {}
		local added: { [Edge]: boolean } = {}
		for _, key in cornerKeys(tileId, n) do
			for _, edge in byVertex[key] or {} do
				if not added[edge] then
					added[edge] = true
					table.insert(list, edge)
				end
			end
		end
		self.nearbyEdges[tileId] = list
	end
end

function PlanetSurface.new(definition: PlanetConfig.PlanetDefinition): Surface
	local self: Surface = setmetatable({
		definition = definition,
		radius = definition.Radius,
		tilesPerEdge = definition.TilesPerEdge,
		placed = {},
		placedCount = 0,
		borderEdges = {},
		nearbyEdges = {},
	} :: SurfaceData, PlanetSurface)

	local n = definition.TilesPerEdge
	local function apply(rects: { PlanetConfig.TileRect }, value: boolean?)
		for _, rect in rects do
			local faceIndex = CubeSphere.faceIndex(rect.Face)
			for j = rect.J[1], rect.J[2] do
				for i = rect.I[1], rect.I[2] do
					assert(i >= 0 and i < n and j >= 0 and j < n, `Tuile hors de la grille : {rect.Face} {i},{j}`)
					self.placed[CubeSphere.tileId(faceIndex, i, j, n)] = value
				end
			end
		end
	end
	apply(definition.Layout.Filled, true)
	apply(definition.Layout.Holes, nil)

	for _ in self.placed do
		self.placedCount += 1
	end

	buildEdges(self)
	return self
end

function PlanetSurface.tileAt(self: Surface, up: Vector3): number
	local faceIndex, i, j = CubeSphere.locate(up, self.tilesPerEdge)
	return CubeSphere.tileId(faceIndex, i, j, self.tilesPerEdge)
end

function PlanetSurface.isSolid(self: Surface, up: Vector3): boolean
	return self.placed[PlanetSurface.tileAt(self, up)] == true
end

-- Distance au centre du dessus de la tuile dans la direction `up`.
-- Chaque tuile est dessinée avec deux triangles plats séparés par la diagonale (0,0)-(1,1).
function PlanetSurface.groundRadius(self: Surface, up: Vector3): number
	local corners = PlanetSurface.tileCorners(self, PlanetSurface.tileAt(self, up))
	local a, c = corners[1], corners[3]
	local diagonal = a:Cross(c)
	local b = if (up:Dot(diagonal) >= 0) == (corners[2]:Dot(diagonal) >= 0) then corners[2] else corners[4]
	local normal = (b - a):Cross(c - a)
	return normal:Dot(a) / normal:Dot(up)
end

local function closestOnSegment(point: Vector3, a: Vector3, b: Vector3): Vector3
	local segment = b - a
	local alpha = math.clamp((point - a):Dot(segment) / segment:Dot(segment), 0, 1)
	return a + segment * alpha
end

-- Distance, au niveau du sol, entre une direction et le bord le plus proche (math.huge si aucun).
function PlanetSurface.distanceToEdge(self: Surface, up: Vector3): number
	local point = up * self.radius
	local best = math.huge
	for _, edge in self.nearbyEdges[PlanetSurface.tileAt(self, up)] or {} do
		local delta = SphereMath.tangent(point - closestOnSegment(point, edge.a, edge.b), up)
		best = math.min(best, delta.Magnitude)
	end
	return best
end

-- Repousse un personnage de rayon `footRadius` à l'intérieur des tuiles posées.
-- Renvoie la direction corrigée et indique si un bord a été touché.
-- Suppose un déplacement plus court que `footRadius` depuis la dernière position valide.
function PlanetSurface.resolve(self: Surface, up: Vector3, footRadius: number): (Vector3, boolean)
	local current = up
	local collided = false

	for _ = 1, RESOLVE_ITERATIONS do
		local edges = self.nearbyEdges[PlanetSurface.tileAt(self, current)]
		if not edges then
			return current, true
		end

		local pushed = false
		for _, edge in edges do
			local point = current * self.radius
			local delta = SphereMath.tangent(point - closestOnSegment(point, edge.a, edge.b), current)
			local distance = delta.Magnitude
			if distance < footRadius - 1e-3 and distance > 1e-5 then
				current = (point + delta * ((footRadius - distance) / distance)).Unit
				pushed = true
				collided = true
			end
		end

		if not pushed then
			break
		end
	end

	return current, collided
end

return PlanetSurface
