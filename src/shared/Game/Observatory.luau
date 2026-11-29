--!strict
-- L'observatoire : quelles planètes montrer dans le ciel, à quelle place, ce que dit leur
-- fiche et laquelle le joueur désigne.

local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

-- Une rangée en arc ; au-delà, une nouvelle rangée plus haute et plus lointaine.
local PER_ROW = 5
local SPACING = math.rad(22) -- entre deux planètes d'une rangée
local DISTANCE = 520
local ROW_DISTANCE = 70
local ELEVATION = math.rad(5)
local ROW_ELEVATION = math.rad(19)

export type Entry = { planet: number, finished: boolean }
export type Sphere = { center: Vector3, radius: number }

local Observatory = {}

-- Les planètes terminées puis celle en cours, dans l'ordre des renaissances.
function Observatory.entries(planet: number, history: { { planet: number } }): { Entry }
	local list: { Entry } = {}
	local current = planet > 0
	for _, past in history do
		table.insert(list, { planet = past.planet, finished = true })
		if past.planet == planet then
			current = false
		end
	end
	if current then
		table.insert(list, { planet = planet, finished = false })
	end
	table.sort(list, function(a, b)
		return a.planet < b.planet
	end)
	return list
end

-- Place de la planète numéro `index` sur `count`, vue du centre de la plateforme : de gauche
-- à droite quand on regarde vers -Z.
function Observatory.offset(index: number, count: number): Vector3
	local row = (index - 1) // PER_ROW
	local inRow = math.min(PER_ROW, count - row * PER_ROW)
	local column = (index - 1) % PER_ROW
	local azimuth = (column - (inRow - 1) / 2) * SPACING
	local elevation = ELEVATION + row * ROW_ELEVATION
	local flat = math.cos(elevation)
	return Vector3.new(math.sin(azimuth) * flat, math.sin(elevation), -math.cos(azimuth) * flat)
		* (DISTANCE + row * ROW_DISTANCE)
end

-- Ressource qu'une planète terminée produit en une heure, le joueur connecté.
function Observatory.perHour(
	data: PlayerData.Data,
	planet: number,
	trees: { PlayerData.Tree },
	clock: number?
): number
	return Economy.resourceRate(data, planet, trees, clock) * 3600
end

-- La sphère que touche en premier le rayon parti de `origin`, nil s'il n'en touche aucune.
function Observatory.pick(origin: Vector3, direction: Vector3, spheres: { Sphere }): number?
	local unit = direction.Unit
	local best: number? = nil
	local bestAlong = math.huge
	for index, sphere in spheres do
		local toCenter = sphere.center - origin
		local along = toCenter:Dot(unit)
		if along > 0 and along < bestAlong and (toCenter - unit * along).Magnitude <= sphere.radius then
			best, bestAlong = index, along
		end
	end
	return best
end

return Observatory
