--!strict
-- L'observatoire : quelles planètes montrer dans le ciel, à quelle place, ce que dit leur
-- fiche et laquelle le joueur désigne.

local RelicConfig = require(script.Parent.Parent.Config.RelicConfig)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

-- Les planètes se montrent en arc, cinq à la fois ; au-delà, on change de page.
local PER_PAGE = 5
local SPACING = math.rad(22) -- entre deux planètes
local DISTANCE = 520
local ELEVATION = math.rad(5)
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

-- Nombre de pages pour `count` planètes (une au moins).
function Observatory.pageCount(count: number): number
	return math.max(1, math.ceil(count / PER_PAGE))
end

-- Les planètes d'une page. La page 1 montre les cinq plus récentes, la suivante les cinq
-- d'avant : seule la plus ancienne page peut en montrer moins.
function Observatory.page(entries: { Entry }, page: number): { Entry }
	local last = #entries - (page - 1) * PER_PAGE
	local first = math.max(1, last - PER_PAGE + 1)
	return table.move(entries, first, last, 1, {})
end

-- Place de la planète numéro `index` sur les `count` d'une page, vue du centre de la
-- plateforme : de gauche à droite quand on regarde vers -Z.
function Observatory.offset(index: number, count: number): Vector3
	local azimuth = (index - (count + 1) / 2) * SPACING
	local flat = math.cos(ELEVATION)
	return Vector3.new(math.sin(azimuth) * flat, math.sin(ELEVATION), -math.cos(azimuth) * flat) * DISTANCE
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
