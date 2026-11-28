--!strict
-- État de la surface d'une planète : quelles tuiles sont posées, où sont les bords et les
-- obstacles, et comment retenir un personnage dessus. Aucune dépendance à la physique de
-- Roblox. Toutes les positions sont relatives au centre de la planète.

local CubeSphere = require(script.Parent.CubeSphere)
local SphereMath = require(script.Parent.SphereMath)

export type Edge = {
	a: Vector3,
	b: Vector3,
	tileId: number, -- la tuile posée à laquelle appartient ce bord
	key: string,
	vertices: { string },
}

export type Obstacle = { up: Vector3, radius: number }

type SurfaceData = {
	radius: number,
	tilesPerEdge: number,
	totalCount: number,
	placed: { [number]: boolean },
	placedCount: number,
	borderEdges: { [string]: Edge },
	frontier: { [number]: boolean }, -- tuiles manquantes voisines d'une tuile posée
	obstacles: { Obstacle },
	_byVertex: { [string]: { [Edge]: boolean } },
	_nearby: { [number]: { Edge } },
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

-- Pose une tuile et met les bords à jour. Renvoie les bords apparus et disparus,
-- ou `false` si la tuile était déjà là.
function PlanetSurface.addTile(self: Surface, tileId: number): (boolean, { Edge }, { Edge })
	local added: { Edge } = {}
	local removed: { Edge } = {}
	if self.placed[tileId] or tileId < 1 or tileId > self.totalCount then
		return false, added, removed
	end
	self.placed[tileId] = true
	self.placedCount += 1

	local keys = cornerKeys(tileId, self.tilesPerEdge)
	local corners = PlanetSurface.tileCorners(self, tileId)
	for side = 1, 4 do
		local first, second = keys[side], keys[side % 4 + 1]
		local edgeKey = if first < second then `{first}|{second}` else `{second}|{first}`
		local existing = self.borderEdges[edgeKey]
		if existing then
			-- Le côté est maintenant partagé par deux tuiles : ce n'est plus un bord.
			self.borderEdges[edgeKey] = nil
			for _, vertex in existing.vertices do
				self._byVertex[vertex][existing] = nil
			end
			table.insert(removed, existing)
		else
			local edge: Edge = {
				a = corners[side],
				b = corners[side % 4 + 1],
				tileId = tileId,
				key = edgeKey,
				vertices = { first, second },
			}
			self.borderEdges[edgeKey] = edge
			for _, vertex in edge.vertices do
				local set = self._byVertex[vertex]
				if not set then
					set = {}
					self._byVertex[vertex] = set
				end
				set[edge] = true
			end
			table.insert(added, edge)
		end
	end
	table.clear(self._nearby)

	self.frontier[tileId] = nil
	for _, neighbor in CubeSphere.neighbors(self.tilesPerEdge)[tileId] do
		if not self.placed[neighbor] then
			self.frontier[neighbor] = true
		end
	end
	return true, added, removed
end

function PlanetSurface.new(radius: number, tilesPerEdge: number, placed: { number }?): Surface
	local self: Surface = setmetatable({
		radius = radius,
		tilesPerEdge = tilesPerEdge,
		totalCount = CubeSphere.tileCount(tilesPerEdge),
		placed = {},
		placedCount = 0,
		borderEdges = {},
		frontier = {},
		obstacles = {},
		_byVertex = {},
		_nearby = {},
	} :: SurfaceData, PlanetSurface)

	for _, tileId in placed or {} do
		PlanetSurface.addTile(self, tileId)
	end
	return self
end

function PlanetSurface.tileAt(self: Surface, up: Vector3): number
	local faceIndex, i, j = CubeSphere.locate(up, self.tilesPerEdge)
	return CubeSphere.tileId(faceIndex, i, j, self.tilesPerEdge)
end

function PlanetSurface.isSolid(self: Surface, up: Vector3): boolean
	return self.placed[PlanetSurface.tileAt(self, up)] == true
end

-- Distance au sol entre deux directions, en suivant la sphère.
function PlanetSurface.distance(self: Surface, a: Vector3, b: Vector3): number
	return math.atan2(a:Cross(b).Magnitude, a:Dot(b)) * self.radius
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

-- Les bords assez proches pour gêner un personnage qui se trouve sur cette tuile.
local function nearbyEdges(self: Surface, tileId: number): { Edge }
	local cached = self._nearby[tileId]
	if cached then
		return cached
	end
	local list: { Edge } = {}
	local seen: { [Edge]: boolean } = {}
	for _, key in cornerKeys(tileId, self.tilesPerEdge) do
		for edge in self._byVertex[key] or {} do
			if not seen[edge] then
				seen[edge] = true
				table.insert(list, edge)
			end
		end
	end
	self._nearby[tileId] = list
	return list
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
	for _, edge in nearbyEdges(self, PlanetSurface.tileAt(self, up)) do
		local delta = SphereMath.tangent(point - closestOnSegment(point, edge.a, edge.b), up)
		best = math.min(best, delta.Magnitude)
	end
	return best
end

-- Repousse un personnage de rayon `footRadius` hors des obstacles et à l'intérieur des
-- tuiles posées. Renvoie la direction corrigée et indique si quelque chose a été touché.
-- Suppose un déplacement plus court que `footRadius` depuis la dernière position valide.
function PlanetSurface.resolve(self: Surface, up: Vector3, footRadius: number): (Vector3, boolean)
	local current = up
	local collided = false

	for _ = 1, RESOLVE_ITERATIONS do
		if not PlanetSurface.isSolid(self, current) then
			return current, true
		end
		local pushed = false

		for _, obstacle in self.obstacles do
			if current:Dot(obstacle.up) > 0.9 then
				local point = current * self.radius
				local delta = SphereMath.tangent(point - obstacle.up * self.radius, current)
				local distance = delta.Magnitude
				local minimum = obstacle.radius + footRadius
				if distance < minimum - 1e-3 then
					local away = if distance > 1e-4 then delta / distance else SphereMath.tangentUnit(Vector3.xAxis, current)
					-- Poussée limitée : un obstacle apparu sous les pieds ne projette pas le personnage.
					current = (point + away * math.min(minimum - distance, footRadius * 0.4)).Unit
					pushed = true
					collided = true
				end
			end
		end

		for _, edge in nearbyEdges(self, PlanetSurface.tileAt(self, current)) do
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
