--!strict
-- Petites opérations sur les vecteurs tangents à une sphère.

local SphereMath = {}

-- Projette un vecteur sur le plan tangent défini par `up` (unitaire).
function SphereMath.tangent(vector: Vector3, up: Vector3): Vector3
	return vector - up * vector:Dot(up)
end

-- Direction tangente unitaire la plus proche de `vector`, même s'il est aligné avec `up`.
function SphereMath.tangentUnit(vector: Vector3, up: Vector3): Vector3
	local projected = SphereMath.tangent(vector, up)
	if projected.Magnitude > 1e-4 then
		return projected.Unit
	end
	local helper = if math.abs(up.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
	return SphereMath.tangent(helper, up).Unit
end

-- Déplace un vecteur tangent quand le "haut" passe de `fromUp` à `toUp`,
-- sans le faire tourner autour du haut (transport le long du grand cercle).
function SphereMath.transport(vector: Vector3, fromUp: Vector3, toUp: Vector3): Vector3
	local axis = fromUp:Cross(toUp)
	local sine = axis.Magnitude
	if sine < 1e-7 then
		return SphereMath.tangent(vector, toUp)
	end
	local angle = math.atan2(sine, fromUp:Dot(toUp))
	local rotated = CFrame.fromAxisAngle(axis / sine, angle):VectorToWorldSpace(vector)
	return SphereMath.tangent(rotated, toUp)
end

-- Angle signé de `from` vers `to` autour de `up`, en radians.
function SphereMath.signedAngle(from: Vector3, to: Vector3, up: Vector3): number
	return math.atan2(from:Cross(to):Dot(up), from:Dot(to))
end

function SphereMath.rotateAround(vector: Vector3, axis: Vector3, angle: number): Vector3
	return CFrame.fromAxisAngle(axis, angle):VectorToWorldSpace(vector)
end

return SphereMath
