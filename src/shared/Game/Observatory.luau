--!strict
-- L'observatoire : quelles planètes montrer dans le ciel, à quelle place, ce que dit leur
-- fiche et laquelle le joueur désigne.

local RelicConfig = require(script.Parent.Parent.Config.RelicConfig)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

-- Toutes les planètes se montrent d'un coup, en deux arcs l'un au-dessus de l'autre : les plus
-- anciennes (et plus petites) en bas, les plus récentes au-dessus et un peu plus loin.
local SINGLE_ROW = 6 -- jusque-là, un seul arc
local GAP = math.rad(3.5) -- entre deux planètes voisines
local ROWS = {
	{ distance = 600, elevation = math.rad(3) },
	{ distance = 800, elevation = math.rad(22) }, -- assez loin pour les plus grandes
}
-- Les socles des reliques : à des places fixes, près du bord de la plateforme.
local PEDESTAL_RADIUS = 27
local PEDESTAL_SPACING = math.rad(20)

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

-- Place des planètes de rayons `radii` (dans l'ordre des entrées), vues de la plateforme : de
-- gauche à droite quand on regarde vers -Z. Jusqu'à six, un seul arc ; au-delà, l'arc du bas
-- prend la première moitié (une de plus si leur nombre est impair). Chaque arc est centré et
-- ses planètes s'écartent selon leur taille.
function Observatory.layout(radii: { number }): { Vector3 }
	local count = #radii
	local lower = if count <= SINGLE_ROW then count else math.ceil(count / 2)
	local places: { Vector3 } = {}
	for row, range in { { 1, lower }, { lower + 1, count } } do
		local first, last = range[1], range[2]
		local setting = ROWS[row]
		local widths: { number } = {}
		local total = GAP * math.max(0, last - first)
		for index = first, last do
			widths[index] = 2 * math.asin(math.min(1, radii[index] / setting.distance))
			total += widths[index]
		end
		local flat = math.cos(setting.elevation)
		local azimuth = -total / 2
		for index = first, last do
			local middle = azimuth + widths[index] / 2
			places[index] = Vector3.new(math.sin(middle) * flat, math.sin(setting.elevation), -math.cos(middle) * flat)
				* setting.distance
			azimuth += widths[index] + GAP
		end
	end
	return places
end

-- Place, au sol de la plateforme, du socle de la planète `planet` : en arc au bord, de gauche
-- à droite.
function Observatory.pedestalOffset(planet: number): Vector3
	local azimuth = (planet - (RelicConfig.Pedestals + 1) / 2) * PEDESTAL_SPACING
	return Vector3.new(math.sin(azimuth), 0, -math.cos(azimuth)) * PEDESTAL_RADIUS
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
