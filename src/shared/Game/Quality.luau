--!strict
-- Qualité de l'affichage, haute ou basse. Le choix est gardé pour chaque type d'appareil
-- (téléphone ou tablette tactile, ou ordinateur) : un même joueur peut jouer en basse sur son
-- téléphone et en haute sur son ordinateur. Sans choix, un appareil tactile est en basse.

local Quality = {}

Quality.Devices = { "touch", "computer" }
Quality.Levels = { "high", "low" }

-- Côté de chaque tuile, en tuiles par arête de face, pour une planète terminée de
-- l'observatoire en qualité basse (au plus celui de la planète).
Quality.ObservatoryEdgeLow = 6

function Quality.isDevice(value: any): boolean
	return table.find(Quality.Devices, value) ~= nil
end

function Quality.isLevel(value: any): boolean
	return table.find(Quality.Levels, value) ~= nil
end

-- Le niveau voulu sur cet appareil : le choix gardé, sinon celui par défaut.
function Quality.resolve(saved: { [string]: string }?, device: string): string
	local chosen = if saved then saved[device] else nil
	if chosen and Quality.isLevel(chosen) then
		return chosen
	end
	return if device == "touch" then "low" else "high"
end

-- Enregistre un choix ; faux s'il n'est pas valable.
function Quality.choose(saved: { [string]: string }, device: any, level: any): boolean
	if not Quality.isDevice(device) or not Quality.isLevel(level) then
		return false
	end
	saved[device] = level
	return true
end

-- Tuiles par arête dessinées à l'observatoire pour une planète terminée.
function Quality.observatoryEdge(tilesPerEdge: number, low: boolean): number
	return if low then math.min(tilesPerEdge, Quality.ObservatoryEdgeLow) else tilesPerEdge
end

return Quality
