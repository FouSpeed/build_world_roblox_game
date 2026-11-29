--!strict
-- Les planètes du jeu, dans l'ordre des renaissances. Distances en studs.
-- Une nouvelle planète = une entrée de plus dans `Planets`.

export type FaceName = "Right" | "Left" | "Top" | "Bottom" | "Back" | "Front"

export type TileRef = { Face: FaceName, I: number, J: number }

export type Colors = {
	TileLight: Color3,
	TileDark: Color3,
	Side: Color3,
	Core: Color3,
	Trunk: Color3,
	Foliage: Color3,
	Leaf: Color3,
	Resource: Color3, -- sacs de la ressource, sur la planète terminée
	Detail: Color3?, -- petits motifs plats posés sur certaines tuiles
	DetailAlt: Color3?,
}

export type PlanetKind = {
	Key: string, -- sert aux traductions
	Resource: string, -- ressource produite une fois la planète terminée
	LeavesPerBlock: number, -- feuilles que coûte un bloc de ce matériau
	Radius: number, -- rayon du sol
	TilesPerEdge: number, -- 6 faces × TilesPerEdge² tuiles
	CoreRadius: number,
	-- Rectangle de tuiles posées au départ, bornes comprises.
	Start: { Face: FaceName, I: { number }, J: { number } },
	Spawn: TileRef,
	SpawnHeading: Vector3,
	Tree: TileRef,
	Composter: TileRef,
	Portal: TileRef,
	Colors: Colors,
}

-- À partir de la planète 3, la taille ne change plus : celle de la Roche (1 944 tuiles, le cran
-- au-dessus dépasserait 2 000). La difficulté vient du coût d'un bloc.
local function large(key: string, resource: string, leavesPerBlock: number, colors: Colors): PlanetKind
	return {
		Key = key,
		Resource = resource,
		LeavesPerBlock = leavesPerBlock,
		Radius = 75,
		TilesPerEdge = 18,
		CoreRadius = 69,
		Start = { Face = "Top", I = { 6, 11 }, J = { 6, 11 } },
		Spawn = { Face = "Top", I = 8, J = 7 },
		SpawnHeading = Vector3.new(0, 0, -1),
		Tree = { Face = "Top", I = 7, J = 10 },
		Composter = { Face = "Top", I = 11, J = 9 },
		Portal = { Face = "Top", I = 6, J = 6 },
		Colors = colors,
	}
end

local planets: { PlanetKind } = {
	{
		Key = "earth",
		Resource = "humus",
		LeavesPerBlock = 3,
		Radius = 67,
		TilesPerEdge = 16,
		CoreRadius = 61.5,
		Start = { Face = "Top", I = { 5, 10 }, J = { 5, 10 } },
		Spawn = { Face = "Top", I = 7, J = 6 },
		SpawnHeading = Vector3.new(0, 0, -1),
		Tree = { Face = "Top", I = 6, J = 9 },
		Composter = { Face = "Top", I = 10, J = 8 },
		Portal = { Face = "Top", I = 5, J = 5 },
		Colors = {
			TileLight = Color3.fromRGB(118, 201, 66),
			TileDark = Color3.fromRGB(96, 176, 52),
			Side = Color3.fromRGB(140, 94, 56),
			Core = Color3.fromRGB(196, 84, 12),
			Trunk = Color3.fromRGB(133, 88, 52),
			Foliage = Color3.fromRGB(58, 160, 70),
			Leaf = Color3.fromRGB(255, 176, 46),
			Resource = Color3.fromRGB(166, 104, 54),
		},
	},
	{
		Key = "rock",
		Resource = "quartz",
		LeavesPerBlock = 3,
		Radius = 75,
		TilesPerEdge = 18,
		CoreRadius = 69,
		Start = { Face = "Top", I = { 6, 11 }, J = { 6, 11 } },
		Spawn = { Face = "Top", I = 8, J = 7 },
		SpawnHeading = Vector3.new(0, 0, -1),
		Tree = { Face = "Top", I = 7, J = 10 },
		Composter = { Face = "Top", I = 11, J = 9 },
		Portal = { Face = "Top", I = 6, J = 6 },
		Colors = {
			TileLight = Color3.fromRGB(163, 166, 178),
			TileDark = Color3.fromRGB(139, 142, 156),
			Side = Color3.fromRGB(92, 88, 100),
			Core = Color3.fromRGB(14, 92, 160),
			Trunk = Color3.fromRGB(94, 84, 104),
			Foliage = Color3.fromRGB(122, 170, 232),
			Leaf = Color3.fromRGB(140, 226, 255),
			Resource = Color3.fromRGB(226, 214, 255),
		},
	},
	large("desert", "amber", 6, {
		TileLight = Color3.fromRGB(240, 200, 110),
		TileDark = Color3.fromRGB(224, 160, 82),
		Side = Color3.fromRGB(176, 120, 58),
		Core = Color3.fromRGB(190, 54, 14),
		Trunk = Color3.fromRGB(120, 88, 52),
		Foliage = Color3.fromRGB(74, 150, 78),
		Leaf = Color3.fromRGB(240, 86, 146),
		Resource = Color3.fromRGB(255, 140, 10),
		Detail = Color3.fromRGB(150, 108, 72),
		DetailAlt = Color3.fromRGB(250, 222, 150),
	}),
	large("ocean", "pearl", 10, {
		TileLight = Color3.fromRGB(232, 244, 255),
		TileDark = Color3.fromRGB(58, 186, 196),
		Side = Color3.fromRGB(108, 168, 206),
		Core = Color3.fromRGB(8, 46, 134),
		Trunk = Color3.fromRGB(112, 80, 60),
		Foliage = Color3.fromRGB(42, 112, 98),
		Leaf = Color3.fromRGB(255, 118, 92),
		Resource = Color3.fromRGB(255, 214, 236),
		Detail = Color3.fromRGB(214, 250, 255),
		DetailAlt = Color3.fromRGB(132, 190, 244),
	}),
	large("lava", "obsidian", 15, {
		TileLight = Color3.fromRGB(82, 76, 84),
		TileDark = Color3.fromRGB(52, 46, 54),
		Side = Color3.fromRGB(122, 28, 20),
		Core = Color3.fromRGB(255, 196, 30),
		Trunk = Color3.fromRGB(24, 14, 14),
		Foliage = Color3.fromRGB(255, 108, 28),
		Leaf = Color3.fromRGB(255, 184, 46),
		Resource = Color3.fromRGB(146, 88, 214),
		Detail = Color3.fromRGB(255, 112, 18),
		DetailAlt = Color3.fromRGB(255, 190, 40),
	}),
}

local PlanetCatalog = {
	Planets = planets,
	-- Formes communes à toutes les planètes.
	TileThickness = 0.4,
	CliffDepth = 2,
	CliffThickness = 0.3,
}

return PlanetCatalog
