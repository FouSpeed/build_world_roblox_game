--!strict
-- Les créatures à attraper (phase 7) : la seule source de pièces. Une créature par planète ;
-- elles se promènent sur les cases posées et réapparaissent peu à peu.

local CreatureConfig = {
	-- Créature de chaque planète faite à la main, dans l'ordre, puis celle des planètes générées.
	Kinds = { "butterfly", "firefly", "beetle", "fish", "salamander" },
	Generated = "cosmic",

	-- Nombre à la fois : une créature pour `TilesPerCreature` cases, entre Min et Max.
	MinCount = 8,
	MaxCount = 15,
	TilesPerCreature = 130,
	RespawnSeconds = 2.5, -- délai avant qu'une créature en remplace une attrapée

	-- Promenade : de petits trajets entre deux pauses.
	Speed = 3, -- studs par seconde
	Hop = 9, -- longueur maximale d'un trajet
	PauseMin = 0.6,
	PauseMax = 2.2,

	-- Pièces d'une créature normale sur la planète 1, puis ×Growth à chaque planète.
	BaseValue = 15,
	Growth = 2,

	-- Variantes rares, tirées à l'apparition. Elles ne s'achètent jamais.
	Variants = {
		{ Key = "golden", Chance = 1 / 50, Multiplier = 10 },
		{ Key = "rainbow", Chance = 1 / 500, Multiplier = 50 },
	},

	TouchReach = 7, -- attrapée en passant tout près (comme l'aimant à feuilles)
	TapReach = 16, -- attrapée en appuyant dessus, à cette distance au plus

	-- Les animaux ramasseurs attrapent aussi : une créature pour `1 / AnimalCatch` actions, dans
	-- ce rayon autour d'eux. Hors ligne, ce sont eux qui rapportent les pièces.
	AnimalCatch = 0.12,
	AnimalReach = 30,

	-- Améliorations achetées en pièces, dans le ciel de la planète. Elles suivent le joueur au
	-- décollage et repartent à zéro au rebirth, comme le composteur. Prix du niveau suivant :
	-- Price × PriceGrowth^niveau.
	Upgrades = {
		-- +1 créature en même temps par niveau.
		{ Key = "creatureCount", Effect = "count", PerLevel = 1, MaxLevel = 10, Price = 60, PriceGrowth = 1.7 },
		-- Apparition plus rapide : le délai est multiplié par 0,85 à chaque niveau.
		{ Key = "creatureSpawn", Effect = "spawn", PerLevel = 0.85, MaxLevel = 10, Price = 45, PriceGrowth = 1.65 },
		-- Créatures rares (dorées, arc-en-ciel) plus fréquentes : +20 % de chances par niveau.
		{ Key = "creatureRare", Effect = "rare", PerLevel = 0.2, MaxLevel = 10, Price = 120, PriceGrowth = 1.8 },
	},
}

return CreatureConfig
