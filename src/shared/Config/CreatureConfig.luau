--!strict
-- Les créatures à attraper (phase 7) : la seule source de pièces. Une créature par planète ;
-- elles se promènent sur les cases posées et réapparaissent peu à peu.

local CreatureConfig = {
	-- Créature de chaque planète faite à la main, dans l'ordre, puis celle des planètes générées.
	Kinds = { "butterfly", "firefly", "beetle", "fish", "salamander" },
	Generated = "cosmic",

	-- Nombre à la fois, proportionnel à la part de la planète complétée (60 % : trois fois plus
	-- qu'à 20 %). Planète complète : une créature pour `TilesPerCreature` cases, au plus
	-- `MaxCount` (pour la fluidité). Jamais moins de `MinCount`, au tout début.
	MinCount = 3,
	MaxCount = 60,
	TilesPerCreature = 25,
	-- Délai entre deux apparitions avec `RespawnCount` créatures ; il raccourcit en proportion
	-- quand il y en a plus : le nombre d'apparitions par seconde suit la part complétée.
	RespawnSeconds = 2.5,
	RespawnCount = 8,
	-- Une nouvelle créature va sur la case la plus éloignée des autres parmi ce nombre de cases
	-- tirées au hasard : elles se répartissent sur toute la planète.
	SpawnCandidates = 8,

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

	-- Les rares s'enfuient (phase 8) : secondes avant de s'envoler (choix de Claude). Pendant les
	-- `FleeWarning` dernières secondes, elles tremblent et scintillent plus fort.
	Flee = { golden = 8, rainbow = 12 } :: { [string]: number },
	FleeWarning = 3,

	-- La toute première partie : une dorée garantie près du joueur sur la Terre, montrée par le
	-- tutoriel. Elle apparaît `Delay` secondes après le début du jeu, à une distance entre
	-- `MinDistance` et `MaxDistance` studs, et s'enfuit après `Life` secondes ; si elle part, une
	-- autre revient `Retry` secondes plus tard, jusqu'à ce qu'elle soit attrapée.
	Starter = { Delay = 20, Life = 15, Retry = 10, MinDistance = 10, MaxDistance = 18 },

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
