--!strict
-- Réglages de la planète du prototype (phase 0).

export type FaceName = "Right" | "Left" | "Top" | "Bottom" | "Back" | "Front"

-- Rectangle de tuiles sur une face : I et J vont de 0 à TilesPerEdge - 1, bornes comprises.
export type TileRect = {
	Face: FaceName,
	I: { number },
	J: { number },
}

export type Layout = {
	Filled: { TileRect },
	Holes: { TileRect },
}

export type PlanetDefinition = {
	Center: Vector3,
	Radius: number, -- rayon du sol, en studs
	TilesPerEdge: number, -- 6 faces × TilesPerEdge² emplacements
	TileThickness: number,
	CliffDepth: number,
	CliffThickness: number,
	CoreRadius: number,
	Spawn: { Face: FaceName, I: number, J: number, Heading: Vector3 },
	Layout: Layout,
	Colors: {
		GrassLight: Color3,
		GrassDark: Color3,
		Spawn: Color3,
		Soil: Color3,
		Core: Color3,
	},
}

-- Pyramide à l'envers sur la face droite : des bords en escalier pour tester le glissement.
local function staircase(): { TileRect }
	local rows = {}
	for step = 0, 5 do
		table.insert(rows, { Face = "Right" :: FaceName, I = { step, 11 - step }, J = { 11 - step, 11 - step } })
	end
	return rows
end

local filled: { TileRect } = {
	{ Face = "Top", I = { 0, 11 }, J = { 0, 11 } }, -- grande zone de départ
	{ Face = "Front", I = { 4, 7 }, J = { 0, 11 } }, -- anneau pour le tour complet
	{ Face = "Bottom", I = { 4, 7 }, J = { 0, 11 } },
	{ Face = "Back", I = { 4, 7 }, J = { 0, 11 } },
}
for _, row in staircase() do
	table.insert(filled, row)
end

local PlanetConfig: PlanetDefinition = {
	Center = Vector3.new(0, 0, 0),
	Radius = 50,
	TilesPerEdge = 12,
	TileThickness = 0.4,
	CliffDepth = 2,
	CliffThickness = 0.3,
	CoreRadius = 45,

	Spawn = { Face = "Top", I = 5, J = 3, Heading = Vector3.new(0, 0, -1) },

	Layout = {
		Filled = filled,
		Holes = {
			{ Face = "Top", I = { 2, 3 }, J = { 7, 8 } }, -- trou carré
			{ Face = "Top", I = { 8, 8 }, J = { 4, 4 } }, -- trou d'une tuile
			{ Face = "Bottom", I = { 5, 6 }, J = { 5, 6 } }, -- deux passages d'une tuile
			{ Face = "Back", I = { 6, 7 }, J = { 4, 7 } }, -- passage rétréci
		},
	},

	Colors = {
		GrassLight = Color3.fromRGB(118, 201, 66),
		GrassDark = Color3.fromRGB(96, 176, 52),
		Spawn = Color3.fromRGB(255, 212, 64),
		Soil = Color3.fromRGB(140, 94, 56),
		Core = Color3.fromRGB(214, 96, 18),
	},
}

return PlanetConfig
