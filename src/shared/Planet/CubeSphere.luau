--!strict
-- Grille de tuiles carrées sur une sphère : un cube dont chaque face est découpée en
-- n × n tuiles, puis gonflé. Le découpage à angles égaux garde des tuiles de tailles proches,
-- et chaque bord de tuile est un arc de grand cercle.

local PlanetConfig = require(script.Parent.Parent.Config.PlanetConfig)

type FaceName = PlanetConfig.FaceName

export type Face = {
	name: FaceName,
	normal: Vector3,
	uAxis: Vector3, -- sens des I croissants
	vAxis: Vector3, -- sens des J croissants ; uAxis × vAxis = normal
}

local QUARTER_PI = math.pi / 4

local CubeSphere = {}

local faces: { Face } = {
	{ name = "Right", normal = Vector3.new(1, 0, 0), uAxis = Vector3.new(0, 0, -1), vAxis = Vector3.new(0, 1, 0) },
	{ name = "Left", normal = Vector3.new(-1, 0, 0), uAxis = Vector3.new(0, 0, 1), vAxis = Vector3.new(0, 1, 0) },
	{ name = "Top", normal = Vector3.new(0, 1, 0), uAxis = Vector3.new(1, 0, 0), vAxis = Vector3.new(0, 0, -1) },
	{ name = "Bottom", normal = Vector3.new(0, -1, 0), uAxis = Vector3.new(1, 0, 0), vAxis = Vector3.new(0, 0, 1) },
	{ name = "Back", normal = Vector3.new(0, 0, 1), uAxis = Vector3.new(1, 0, 0), vAxis = Vector3.new(0, 1, 0) },
	{ name = "Front", normal = Vector3.new(0, 0, -1), uAxis = Vector3.new(-1, 0, 0), vAxis = Vector3.new(0, 1, 0) },
}

CubeSphere.Faces = faces

function CubeSphere.faceIndex(name: FaceName): number
	for index, face in faces do
		if face.name == name then
			return index
		end
	end
	error(`Face inconnue : {name}`)
end

function CubeSphere.tileId(faceIndex: number, i: number, j: number, n: number): number
	return (faceIndex - 1) * n * n + j * n + i + 1
end

function CubeSphere.fromId(id: number, n: number): (number, number, number)
	local zeroBased = id - 1
	local faceIndex = zeroBased // (n * n) + 1
	local inFace = zeroBased % (n * n)
	return faceIndex, inFace % n, inFace // n
end

-- Direction unitaire d'un point de la grille ; `a` et `b` vont de 0 à n (fractions permises).
function CubeSphere.direction(faceIndex: number, a: number, b: number, n: number): Vector3
	local face = faces[faceIndex]
	local u = math.tan((a / n * 2 - 1) * QUARTER_PI)
	local v = math.tan((b / n * 2 - 1) * QUARTER_PI)
	return (face.normal + face.uAxis * u + face.vAxis * v).Unit
end

-- Clé identique pour un sommet partagé entre plusieurs tuiles, même de faces différentes.
function CubeSphere.vertexKey(faceIndex: number, a: number, b: number, n: number): string
	local face = faces[faceIndex]
	local point = face.normal * n + face.uAxis * (2 * a - n) + face.vAxis * (2 * b - n)
	return `{math.round(point.X)},{math.round(point.Y)},{math.round(point.Z)}`
end

-- Face et tuile qui contiennent une direction partant du centre.
function CubeSphere.locate(direction: Vector3, n: number): (number, number, number)
	local x, y, z = math.abs(direction.X), math.abs(direction.Y), math.abs(direction.Z)
	local faceIndex: number
	if x >= y and x >= z then
		faceIndex = if direction.X > 0 then 1 else 2
	elseif y >= z then
		faceIndex = if direction.Y > 0 then 3 else 4
	else
		faceIndex = if direction.Z > 0 then 5 else 6
	end

	local face = faces[faceIndex]
	local depth = direction:Dot(face.normal)
	local s = math.atan(direction:Dot(face.uAxis) / depth) / QUARTER_PI
	local t = math.atan(direction:Dot(face.vAxis) / depth) / QUARTER_PI
	local i = math.clamp(math.floor((s + 1) / 2 * n), 0, n - 1)
	local j = math.clamp(math.floor((t + 1) / 2 * n), 0, n - 1)
	return faceIndex, i, j
end

return CubeSphere
