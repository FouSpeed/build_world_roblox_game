--!strict
-- Les planètes du jeu, dans l'ordre des décollages. Distances en studs. Les cinq premières
-- sont décrites dans `Planets`, les suivantes sont générées (voir PlanetGenerator) : toujours
-- passer par `PlanetCatalog.get`.

local CoreConfig = require(script.Parent.CoreConfig)
local CreatureConfig = require(script.Parent.CreatureConfig)
local GeneratedPlanetConfig = require(script.Parent.GeneratedPlanetConfig)
local PlanetGenerator = require(script.Parent.Parent.Planet.PlanetGenerator)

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
	Detail: Color3?, -- petits motifs plats posés sur certaines tuiles
	DetailAlt: Color3?,
}

export type Look = PlanetGenerator.Look

export type PlanetKind = {
	Key: string, -- sert aux traductions ; "generated" pour les planètes générées
	Name: string?, -- nom inventé d'une planète générée
	Perk: string?, -- atout d'une planète générée (voir `boost`)
	Look: Look, -- formes des arbres, du sol, de la machine offerte et des particules
	Family: string, -- famille du marchand des planètes ouverte en la terminant
	Creature: string, -- la créature à attraper (voir CreatureConfig)
	TileReflectance: number?, -- planète 11 : reflets des cases
	GlowTiles: boolean?, -- planète 11 : une case sur deux lumineuse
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
	Board: TileRef, -- le panneau des améliorations, au sol près du portail
	Colors: Colors,
}

-- Les dix planètes (phase 7) : chacune un cran plus grande que la précédente, de 486 tuiles
-- (planète 1) à 1 944 (planète 10, le cran au-dessus dépasserait 2 000). Le coût d'un bloc
-- bouge peu : la difficulté vient de la taille. Réglé sur des parties simulées (tests/PaceTests).
local COUNT = 10
local TILES_PER_EDGE = { 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local LEAVES_PER_BLOCK = { 3, 3, 3, 3, 3, 3, 3, 3, 3, 3 }

-- Les grandes planètes ont des carreaux plus grands (pas plus nombreux) : jusqu'à PLAIN_EDGE
-- tuiles par arête un carreau fait environ 6,5 studs, puis il s'élargit un peu à chaque cran.
-- Au plus +25 % : au-delà, deux planètes voisines autour de l'île se toucheraient presque.
local PLAIN_EDGE = 12
local STRETCH_PER_STEP = 0.03
local MAX_STRETCH = 0.25

-- De combien les carreaux d'une planète de `n` tuiles par arête sont agrandis (1 : pas du tout).
-- La marche, les animaux et la chute des feuilles suivent, pour garder le même rythme.
local function stretch(n: number): number
	return 1 + math.clamp((n - PLAIN_EDGE) * STRETCH_PER_STEP, 0, MAX_STRETCH)
end

-- Taille et places de départ d'une planète de `n` tuiles par arête. Le départ, le composteur,
-- l'arbre et le portail occupent un carré de 6 × 6 tuiles sur la face du haut.
local function shaped(kind: PlanetKind, n: number): PlanetKind
	local s = n // 2 - 3
	kind.TilesPerEdge = n
	kind.Radius = n * 25 / 6 * stretch(n)
	kind.CoreRadius = kind.Radius - 6
	kind.Start = { Face = "Top", I = { s, s + 5 }, J = { s, s + 5 } }
	kind.Spawn = { Face = "Top", I = s + 2, J = s + 1 }
	kind.SpawnHeading = Vector3.new(0, 0, -1)
	kind.Tree = { Face = "Top", I = s + 1, J = s + 4 }
	kind.Composter = { Face = "Top", I = s + 5, J = s + 3 }
	kind.Portal = { Face = "Top", I = s, J = s }
	kind.Board = { Face = "Top", I = s + 3, J = s }
	return kind
end

local function made(key: string, family: string, colors: Colors): PlanetKind
	return {
		Key = key,
		Look = { Tree = key, Ground = key, Machine = key, Air = key },
		Family = family,
		Creature = CreatureConfig.Generated,
		Colors = colors,
	} :: any
end

-- La planète 11 au niveau `level` : plus grande à chaque niveau jusqu'à la taille maximale, puis
-- plus chère ; ses couleurs tournent et ses blocs s'embellissent par paliers.
local function core(level: number): PlanetKind
	local tiers = CoreConfig.Tiers
	local n = math.min(CoreConfig.FirstTilesPerEdge + level - 1, CoreConfig.MaxTilesPerEdge)
	local grown = math.max(0, level - 1 - (CoreConfig.MaxTilesPerEdge - CoreConfig.FirstTilesPerEdge))
	local hue = (0.72 + 0.045 * (level - 1)) % 1 -- violet d'abord, puis tout le cercle des couleurs
	local rich = level >= tiers.Rich
	local saturation = if rich then 0.85 else 0.55
	local kind = made("core", CoreConfig.Family, {
		TileLight = Color3.fromHSV(hue, saturation, if rich then 0.95 else 0.85),
		TileDark = Color3.fromHSV(hue, saturation, if rich then 0.66 else 0.6),
		Side = Color3.fromHSV(hue, 0.5, 0.35),
		Core = Color3.fromHSV((hue + 0.5) % 1, 0.8, 1),
		Trunk = Color3.fromRGB(60, 50, 90),
		Foliage = Color3.fromHSV((hue + 0.15) % 1, 0.6, 1),
		Leaf = Color3.fromHSV((hue + 0.1) % 1, 0.7, 1),
		Detail = Color3.fromHSV((hue + 0.5) % 1, 0.6, 1),
		DetailAlt = Color3.fromRGB(255, 255, 255),
	})
	kind.Look = {
		Tree = "cosmic",
		Ground = if level >= tiers.Motifs then "cosmic" else "earth",
		Machine = "cosmic",
		Air = if level >= tiers.Sparkle then "cosmic" else "earth",
	}
	kind.Creature = "comet"
	kind.TileReflectance = if level >= tiers.Shine then 0.25 else nil
	kind.GlowTiles = level >= tiers.Glow
	kind.LeavesPerBlock = math.floor(CoreConfig.LeavesPerBlock * CoreConfig.LeavesGrowth ^ grown + 0.5)
	return shaped(kind, n)
end

local planets: { PlanetKind } = {
	made("earth", "humus", {
		TileLight = Color3.fromRGB(118, 201, 66),
		TileDark = Color3.fromRGB(96, 176, 52),
		Side = Color3.fromRGB(140, 94, 56),
		Core = Color3.fromRGB(196, 84, 12),
		Trunk = Color3.fromRGB(133, 88, 52),
		Foliage = Color3.fromRGB(58, 160, 70),
		Leaf = Color3.fromRGB(255, 176, 46),
	}),
	made("rock", "quartz", {
		TileLight = Color3.fromRGB(163, 166, 178),
		TileDark = Color3.fromRGB(139, 142, 156),
		Side = Color3.fromRGB(92, 88, 100),
		Core = Color3.fromRGB(14, 92, 160),
		Trunk = Color3.fromRGB(94, 84, 104),
		Foliage = Color3.fromRGB(122, 170, 232),
		Leaf = Color3.fromRGB(140, 226, 255),
	}),
	made("desert", "amber", {
		TileLight = Color3.fromRGB(240, 200, 110),
		TileDark = Color3.fromRGB(224, 160, 82),
		Side = Color3.fromRGB(176, 120, 58),
		Core = Color3.fromRGB(190, 54, 14),
		Trunk = Color3.fromRGB(120, 88, 52),
		Foliage = Color3.fromRGB(74, 150, 78),
		Leaf = Color3.fromRGB(240, 86, 146),
		Detail = Color3.fromRGB(150, 108, 72),
		DetailAlt = Color3.fromRGB(250, 222, 150),
	}),
	made("ocean", "pearl", {
		TileLight = Color3.fromRGB(232, 244, 255),
		TileDark = Color3.fromRGB(58, 186, 196),
		Side = Color3.fromRGB(108, 168, 206),
		Core = Color3.fromRGB(8, 46, 134),
		Trunk = Color3.fromRGB(112, 80, 60),
		Foliage = Color3.fromRGB(42, 112, 98),
		Leaf = Color3.fromRGB(255, 118, 92),
		Detail = Color3.fromRGB(214, 250, 255),
		DetailAlt = Color3.fromRGB(132, 190, 244),
	}),
	made("lava", "obsidian", {
		TileLight = Color3.fromRGB(82, 76, 84),
		TileDark = Color3.fromRGB(52, 46, 54),
		Side = Color3.fromRGB(122, 28, 20),
		Core = Color3.fromRGB(255, 196, 30),
		Trunk = Color3.fromRGB(24, 14, 14),
		Foliage = Color3.fromRGB(255, 108, 28),
		Leaf = Color3.fromRGB(255, 184, 46),
		Detail = Color3.fromRGB(255, 112, 18),
		DetailAlt = Color3.fromRGB(255, 190, 40),
	}),
}
for index, kind in planets do
	kind.LeavesPerBlock = LEAVES_PER_BLOCK[index]
	kind.Creature = CreatureConfig.Kinds[index]
	shaped(kind, TILES_PER_EDGE[index])
end

local PlanetCatalog = {
	stretch = stretch,
	Planets = planets, -- celles faites à la main
	Count = COUNT, -- planètes à construire avant la planète 11
	-- Les familles de planètes du marchand (une par onglet), dans l'ordre.
	Families = { "humus", "quartz", "amber", "pearl", "obsidian", GeneratedPlanetConfig.Family, CoreConfig.Family },
	-- Formes communes à toutes les planètes.
	TileThickness = 0.4,
	CliffDepth = 2,
	CliffThickness = 0.3,
}

local generated: { [number]: PlanetKind } = {}

-- La planète « d'origine » des graines et des arbres : tous les niveaux de la planète 11
-- partagent les leurs.
function PlanetCatalog.home(index: number): number
	return if index > COUNT then COUNT + 1 else index
end

-- Le niveau de la planète 11 que représente ce numéro (11 : niveau 1) ; nil pour les autres.
function PlanetCatalog.coreLevel(index: number): number?
	if type(index) == "number" and index % 1 == 0 and index > COUNT then
		return index - COUNT
	end
	return nil
end

-- La planète numéro `index` ; nil si ce n'est pas un numéro de planète.
function PlanetCatalog.get(index: number): PlanetKind
	local known = planets[index] or generated[index]
	if known then
		return known
	end
	if type(index) ~= "number" or index % 1 ~= 0 or index < GeneratedPlanetConfig.First then
		return nil :: any
	end
	local level = PlanetCatalog.coreLevel(index)
	if level then
		local kind = core(level)
		generated[index] = kind
		return kind
	end
	local traits = PlanetGenerator.traits(index)
	local kind = made("generated", GeneratedPlanetConfig.Family, (traits.colors :: any) :: Colors)
	kind.Name = traits.name
	-- Planètes 6 à 10 : chacune un atout différent, dans l'ordre de la liste.
	kind.Perk = GeneratedPlanetConfig.Perks[index - GeneratedPlanetConfig.First + 1] or traits.perk
	kind.Look = traits.look
	local theme = GeneratedPlanetConfig.Themes[index]
	if theme then
		kind.Creature = theme.Look
	end
	kind.LeavesPerBlock = LEAVES_PER_BLOCK[index]
	shaped(kind, TILES_PER_EDGE[index])
	generated[index] = kind
	return kind
end

-- Par quoi l'atout de la planète `index` multiplie `effect` : 1 si elle ne l'a pas.
function PlanetCatalog.boost(index: number, effect: string): number
	local kind = PlanetCatalog.get(index)
	if kind and kind.Perk == effect then
		return 1 + GeneratedPlanetConfig.PerkBonus
	end
	return 1
end

return PlanetCatalog
