--!strict
-- L'observatoire : quelles planètes montrer dans le ciel, à quelle place, ce que dit leur
-- fiche et laquelle le joueur désigne.

local RelicConfig = require(script.Parent.Parent.Config.RelicConfig)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

-- Les planètes font le tour de la plateforme, toutes à la même distance : plus loin que 500
-- studs environ, Roblox ne les affiche plus en qualité graphique automatique.
local DISTANCE = 420
-- Le bord de la plateforme cache ce qui est trop bas : le dessous de chaque planète reste à cet
-- angle sous le regard, et son centre au moins à `LOWEST` au-dessus.
local BOTTOM = math.rad(-4)
local LOWEST = math.rad(3)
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

-- Place des planètes de rayons `radii` (dans l'ordre des entrées), vues de la plateforme : la
-- première devant (vers -Z), les suivantes vers la droite, jusqu'à faire le tour. L'écart entre
-- les bords de deux voisines est le même partout.
function Observatory.layout(radii: { number }): { Vector3 }
	local widths: { number } = {}
	local total = 0
	for index, radius in radii do
		widths[index] = 2 * math.asin(math.min(1, radius / DISTANCE))
		total += widths[index]
	end
	local gap = (2 * math.pi - total) / math.max(1, #radii)
	local places: { Vector3 } = {}
	local azimuth = 0
	for index in radii do
		if index > 1 then
			azimuth += widths[index - 1] / 2 + gap + widths[index] / 2
		end
		local elevation = math.max(LOWEST, widths[index] / 2 + BOTTOM)
		local flat = math.cos(elevation)
		places[index] = Vector3.new(math.sin(azimuth) * flat, math.sin(elevation), -math.cos(azimuth) * flat) * DISTANCE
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
