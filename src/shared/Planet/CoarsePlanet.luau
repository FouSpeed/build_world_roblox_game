--!strict
-- Version simplifiée d'une planète pour la voir de loin : 4 × 4 grandes tuiles par face.
-- Une grande tuile apparaît dès qu'au moins la moitié des petites qu'elle couvre sont posées.

local CubeSphere = require(script.Parent.CubeSphere)

local CoarsePlanet = {
	TilesPerEdge = 4,
}

-- Texte de "0" et de "1", un caractère par grande tuile.
function CoarsePlanet.encode(tiles: { number }, tilesPerEdge: number): string
	local coarse = CoarsePlanet.TilesPerEdge
	local count = CubeSphere.tileCount(coarse)
	local placed = table.create(count, 0)
	local total = table.create(count, 0)

	local set: { [number]: boolean } = {}
	for _, tile in tiles do
		set[tile] = true
	end
	for tile = 1, CubeSphere.tileCount(tilesPerEdge) do
		local faceIndex, i, j = CubeSphere.fromId(tile, tilesPerEdge)
		local ci = math.floor((i + 0.5) / tilesPerEdge * coarse)
		local cj = math.floor((j + 0.5) / tilesPerEdge * coarse)
		local id = CubeSphere.tileId(faceIndex, ci, cj, coarse)
		total[id] += 1
		if set[tile] then
			placed[id] += 1
		end
	end

	local characters = table.create(count, "0")
	for id = 1, count do
		if placed[id] * 2 >= total[id] then
			characters[id] = "1"
		end
	end
	return table.concat(characters)
end

return CoarsePlanet
