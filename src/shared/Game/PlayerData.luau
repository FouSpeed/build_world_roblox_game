--!strict
-- Forme des données sauvegardées. Tout doit pouvoir être enregistré tel quel : nombres,
-- textes, booléens, listes sans trou. Ajouter un champ : le mettre dans `template`
-- (il sera ajouté aux anciennes parties). Changer la forme d'un champ : augmenter
-- VERSION et convertir dans `migrate`.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)

local VERSION = 1

export type Machine = {
	id: number,
	kind: string,
	level: number,
	tile: number, -- 0 : pas encore placée
}

export type Tree = { tile: number, kind: string }

export type PastPlanet = { planet: number, trees: { Tree } }

export type Data = {
	version: number,
	planet: number, -- numéro dans PlanetCatalog ; 0 tant que rien n'est commencé
	rebirths: number,
	crystals: number,
	xp: number,
	coins: number,
	leaves: number, -- dans le sac
	hopper: number, -- feuilles déposées, en attente des composteurs
	compost: number, -- feuilles déjà dans le bloc en cours de fabrication
	blocks: number,
	bagLevel: number,
	tiles: { number },
	machines: { Machine },
	nextMachineId: number,
	trees: { Tree },
	history: { PastPlanet }, -- planètes terminées et leurs arbres
	tutorial: number,
	playTime: number,
}

local PlayerData = {
	VERSION = VERSION,
}

function PlayerData.template(): Data
	return {
		version = VERSION,
		planet = 0,
		rebirths = 0,
		crystals = 0,
		xp = 0,
		coins = 0,
		leaves = 0,
		hopper = 0,
		compost = 0,
		blocks = 0,
		bagLevel = 0,
		tiles = {},
		machines = {},
		nextMachineId = 1,
		trees = {},
		history = {},
		tutorial = 1,
		playTime = 0,
	}
end

-- Installe le joueur au début de la planète `index` : ce qui repart à zéro à la
-- renaissance est remis ici, le reste n'est pas touché.
function PlayerData.startPlanet(data: Data, index: number)
	local kind = PlanetCatalog.Planets[index]
	assert(kind, `Planète inconnue : {index}`)
	local n = kind.TilesPerEdge

	data.planet = index
	data.coins = 0
	data.leaves = 0
	data.hopper = 0
	data.compost = 0
	data.blocks = 0
	data.bagLevel = 0

	local tiles = {}
	local face = CubeSphere.faceIndex(kind.Start.Face)
	for j = kind.Start.J[1], kind.Start.J[2] do
		for i = kind.Start.I[1], kind.Start.I[2] do
			table.insert(tiles, CubeSphere.tileId(face, i, j, n))
		end
	end
	data.tiles = tiles

	data.machines = {
		{ id = data.nextMachineId, kind = "basic", level = 1, tile = CubeSphere.refId(kind.Composter, n) },
	}
	data.nextMachineId += 1
	data.trees = { { tile = CubeSphere.refId(kind.Tree, n), kind = "basic" } }
end

-- Met une partie chargée au format actuel et démarre la première planète si besoin.
function PlayerData.migrate(data: Data)
	data.version = VERSION
	if data.planet == 0 then
		PlayerData.startPlanet(data, 1)
	end
end

return PlayerData
