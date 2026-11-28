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
}

export type PlanetKind = {
	Key: string, -- sert aux traductions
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

local planets: { PlanetKind } = {
	{
		Key = "earth",
		Radius = 50,
		TilesPerEdge = 12,
		CoreRadius = 45,
		Start = { Face = "Top", I = { 3, 8 }, J = { 3, 8 } },
		Spawn = { Face = "Top", I = 5, J = 4 },
		SpawnHeading = Vector3.new(0, 0, -1),
		Tree = { Face = "Top", I = 4, J = 7 },
		Composter = { Face = "Top", I = 8, J = 6 },
		Portal = { Face = "Top", I = 3, J = 3 },
		Colors = {
			TileLight = Color3.fromRGB(118, 201, 66),
			TileDark = Color3.fromRGB(96, 176, 52),
			Side = Color3.fromRGB(140, 94, 56),
			Core = Color3.fromRGB(196, 84, 12),
			Trunk = Color3.fromRGB(133, 88, 52),
			Foliage = Color3.fromRGB(58, 160, 70),
			Leaf = Color3.fromRGB(255, 176, 46),
		},
	},
	{
		Key = "rock",
		Radius = 58,
		TilesPerEdge = 14,
		CoreRadius = 52.5,
		Start = { Face = "Top", I = { 4, 9 }, J = { 4, 9 } },
		Spawn = { Face = "Top", I = 6, J = 5 },
		SpawnHeading = Vector3.new(0, 0, -1),
		Tree = { Face = "Top", I = 5, J = 8 },
		Composter = { Face = "Top", I = 9, J = 7 },
		Portal = { Face = "Top", I = 4, J = 4 },
		Colors = {
			TileLight = Color3.fromRGB(163, 166, 178),
			TileDark = Color3.fromRGB(139, 142, 156),
			Side = Color3.fromRGB(92, 88, 100),
			Core = Color3.fromRGB(14, 92, 160),
			Trunk = Color3.fromRGB(94, 84, 104),
			Foliage = Color3.fromRGB(122, 170, 232),
			Leaf = Color3.fromRGB(140, 226, 255),
		},
	},
}

local PlanetCatalog = {
	Planets = planets,
	-- Formes communes à toutes les planètes.
	TileThickness = 0.4,
	CliffDepth = 2,
	CliffThickness = 0.3,
}

return PlanetCatalog
