--!strict
-- Le décor naturel des planètes : quelle case porte quoi, et le ciel de chaque planète (nuages,
-- anneau, lune). Rien n'est gardé ni envoyé : tout se retrouve à partir de la planète et de la
-- case, pareil chez tous les joueurs. Ce n'est que de l'affichage, sans collision.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.CubeSphere)

export type Item = {
	kind: string, -- voir SceneryModels
	turn: number, -- radians
	scale: number,
	x: number, -- écart au centre de la case, en parts de case (-0,3 à 0,3)
	z: number,
}

export type Sky = { ring: boolean, moon: boolean }

-- Part des cases décorées.
local Scenery = {
	Share = { high = 0.1, low = 0.03 }, -- sur la planète où l'on marche
	FarShare = { high = 0.07, low = 0.025 }, -- à l'observatoire
	Clouds = { high = 7, low = 3 },
}

-- Ce qui pousse selon le sol de la planète.
local KINDS: { [string]: { string } } = {
	earth = { "bush", "bush", "flower", "flower", "rock", "pond" },
	rock = { "rock", "rock", "boulder", "crystal" },
	desert = { "rock", "dune", "dune", "shrub" },
	ocean = { "ice", "ice", "mound", "pond" },
	lava = { "spike", "spike", "boulder", "pool" },
	candy = { "lollipop", "gumdrop", "gumdrop", "candycane" },
	mushroom = { "toadstool", "toadstool", "moss", "fern" },
	crystal = { "cluster", "cluster", "diamond", "pearlrock", "frozenpond" },
	cloud = { "cloudpuff", "cloudpuff", "cloudtower", "sunpool", "feather" },
	toy = { "blocks", "blocks", "toyball", "spinningtop", "crayon" },
	cosmic = { "crystal", "crystal", "rock", "mushroom" },
}

function Scenery.kinds(ground: string): { string }
	return KINDS[ground] or KINDS.cosmic
end

-- Un nombre propre à la planète, tiré de son nom.
function Scenery.seed(kind: PlanetCatalog.PlanetKind): number
	local name = kind.Name or kind.Key
	local seed = 0
	for index = 1, #name do
		seed = (seed * 31 + string.byte(name, index)) % 100003
	end
	return seed
end

-- Le décor de la case `tile`, nil pour la plupart. `share` : part des cases décorées.
function Scenery.at(kind: PlanetCatalog.PlanetKind, tile: number, share: number): Item?
	local random = Random.new(Scenery.seed(kind) * 10007 + tile)
	if random:NextNumber() >= share then
		return nil
	end
	local list = Scenery.kinds(kind.Look.Ground)
	return {
		kind = list[random:NextInteger(1, #list)],
		turn = random:NextNumber(0, math.pi * 2),
		scale = random:NextNumber(0.75, 1.25),
		x = random:NextNumber(-0.3, 0.3),
		z = random:NextNumber(-0.3, 0.3),
	}
end

-- Les cases du départ (apparition, composteur, premier arbre, portail, panneau) : jamais de
-- décor là où l'on joue dès le début.
local reserved: { [number]: { [number]: boolean } } = {}

function Scenery.reserved(kind: PlanetCatalog.PlanetKind, tile: number): boolean
	local n = kind.TilesPerEdge
	local set = reserved[n]
	if not set then
		set = {}
		for i = kind.Start.I[1], kind.Start.I[2] do
			for j = kind.Start.J[1], kind.Start.J[2] do
				set[CubeSphere.refId({ Face = kind.Start.Face, I = i, J = j }, n)] = true
			end
		end
		reserved[n] = set
	end
	return (set :: { [number]: boolean })[tile] == true
end

-- Une planète sur trois a un anneau, une sur trois une petite lune.
function Scenery.sky(index: number): Sky
	return { ring = index % 3 == 0, moon = index % 3 == 1 }
end

return Scenery
