--!strict
-- Adapte une partie enregistrée quand la taille d'une planète change : la planète garde le
-- même pourcentage de construction (une planète terminée reste terminée), et les arbres et les
-- machines restent posés sur la tuile libre la plus proche de leur ancien emplacement.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)

local Resize = {}

-- Les tuiles posées au départ d'une planète.
function Resize.startTiles(index: number): { number }
	local kind = PlanetCatalog.get(index)
	local n = kind.TilesPerEdge
	local face = CubeSphere.faceIndex(kind.Start.Face)
	local tiles = {}
	for j = kind.Start.J[1], kind.Start.J[2] do
		for i = kind.Start.I[1], kind.Start.I[2] do
			table.insert(tiles, CubeSphere.tileId(face, i, j, n))
		end
	end
	return tiles
end

-- Les nouvelles tuiles posées : le même pourcentage, d'un seul tenant, en reprenant d'abord
-- le départ puis les endroits qui étaient posés.
local function remapTiles(index: number, tiles: { number }, oldN: number): { number }
	local kind = PlanetCatalog.get(index)
	local n = kind.TilesPerEdge
	local total, oldTotal = CubeSphere.tileCount(n), CubeSphere.tileCount(oldN)
	if #tiles >= oldTotal then
		local all = table.create(total)
		for tile = 1, total do
			all[tile] = tile
		end
		return all
	end
	local target = math.clamp(math.floor(#tiles / oldTotal * total), 1, total - 1)

	local wasPlaced: { [number]: boolean } = {}
	for _, tile in tiles do
		wasPlaced[tile] = true
	end
	local atStart: { [number]: boolean } = {}
	for _, tile in Resize.startTiles(index) do
		atStart[tile] = true
	end
	local spawn = CubeSphere.refId(kind.Spawn, n)
	local spawnUp = CubeSphere.center(spawn, n)
	local function score(tile: number): number
		local up = CubeSphere.center(tile, n)
		local faceIndex, i, j = CubeSphere.locate(up, oldN)
		local group = if atStart[tile] then 0 elseif wasPlaced[CubeSphere.tileId(faceIndex, i, j, oldN)] then 1 else 2
		-- Le groupe d'abord, puis la proximité du départ (de 0 à 2).
		return group * 10 + (1 - up:Dot(spawnUp))
	end

	local neighbors = CubeSphere.neighbors(n)
	local result = {}
	local chosen: { [number]: boolean } = {}
	local candidates: { [number]: number } = { [spawn] = score(spawn) }
	while #result < target do
		local best, bestScore = nil :: number?, math.huge
		for tile, value in candidates do
			if value < bestScore or (value == bestScore and best and tile < best) then
				best, bestScore = tile, value
			end
		end
		assert(best, "planète sans tuile voisine")
		candidates[best] = nil
		chosen[best] = true
		table.insert(result, best)
		for _, neighbor in neighbors[best] do
			if not chosen[neighbor] and not candidates[neighbor] then
				candidates[neighbor] = score(neighbor)
			end
		end
	end
	return result
end

-- Renvoie une fonction qui donne la tuile posée et libre la plus proche d'une ancienne tuile.
local function relocator(index: number, tiles: { number }, oldN: number): (number) -> number?
	local kind = PlanetCatalog.get(index)
	local n = kind.TilesPerEdge
	local used: { [number]: boolean } = {
		[CubeSphere.refId(kind.Spawn, n)] = true,
		[CubeSphere.refId(kind.Portal, n)] = true,
		[CubeSphere.refId(kind.Board, n)] = true,
	}
	return function(oldTile: number): number?
		local wanted = CubeSphere.center(oldTile, oldN)
		local best, bestDot = nil :: number?, -2
		for _, tile in tiles do
			if not used[tile] then
				local dot = CubeSphere.center(tile, n):Dot(wanted)
				if dot > bestDot then
					best, bestDot = tile, dot
				end
			end
		end
		if best then
			used[best] = true
		end
		return best
	end
end

function Resize.apply(data: any)
	local kind = PlanetCatalog.get(data.planet)
	if kind and data.tilesPerEdge ~= kind.TilesPerEdge then
		local oldN = data.tilesPerEdge
		data.tiles = remapTiles(data.planet, data.tiles, oldN)
		local place = relocator(data.planet, data.tiles, oldN)
		for _, machine in data.machines do
			if machine.tile ~= 0 then
				machine.tile = place(machine.tile) or 0
			end
		end
		local kept = {}
		for _, tree in data.trees do
			local tile = place(tree.tile)
			if tile then
				tree.tile = tile
				table.insert(kept, tree)
			else
				-- Plus de place : l'arbre va dans l'inventaire, rien n'est perdu.
				table.insert(data.storedTrees, {
					id = tree.id,
					kind = tree.kind,
					planet = data.planet,
					growth = data.clock - tree.birth,
				})
			end
		end
		data.trees = kept
		data.tilesPerEdge = kind.TilesPerEdge
	end

	-- Les planètes terminées restent entières ; seuls leurs arbres changent de tuile.
	for _, past in data.history do
		local pastKind = PlanetCatalog.get(past.planet)
		if pastKind and past.tilesPerEdge ~= pastKind.TilesPerEdge then
			local n = pastKind.TilesPerEdge
			local all = table.create(CubeSphere.tileCount(n))
			for tile = 1, CubeSphere.tileCount(n) do
				all[tile] = tile
			end
			local place = relocator(past.planet, all, past.tilesPerEdge)
			for _, tree in past.trees do
				tree.tile = place(tree.tile) or tree.tile
			end
			past.tilesPerEdge = n
		end
	end
end

return Resize
