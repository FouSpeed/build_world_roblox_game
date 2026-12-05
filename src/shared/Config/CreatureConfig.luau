--!strict
-- Les créatures à attraper (phase 7) : la seule source de pièces. Trois sortes par planète ;
-- elles se promènent sur les cases posées et réapparaissent peu à peu.

local CreatureConfig = {
	-- Créature de chaque planète faite à la main, dans l'ordre, puis celle des planètes générées.
	Kinds = { "butterfly", "firefly", "beetle", "fish", "salamander" },
	Generated = "cosmic",

	-- Chantier 4 : trois sortes par planète (clé : la créature de la planète ci-dessus, ou
	-- "comet" pour la planète 11), de la plus courante à la plus rare, tirées selon `Weights`.
	-- Toutes rapportent autant ; seuls l'allure et la rareté changent.
	Species = {
		butterfly = { "butterfly", "ladybug", "snail" },
		firefly = { "firefly", "bee", "ladybug" },
		beetle = { "beetle", "frog", "snail" },
		fish = { "fish", "frog", "bee" },
		salamander = { "salamander", "beetle", "firefly" },
		cosmic = { "cosmic", "jelly", "firefly" },
		comet = { "comet", "cosmic", "jelly" },
		candy = { "gummy", "sugarmouse", "cupcake" },
		mushroom = { "shroomling", "hedgehog", "moth" },
		crystal = { "gemmouse", "geodeturtle", "crystalfox" },
		cloud = { "cloudsheep", "swallow", "skywhale" },
		toy = { "teddy", "windupbot", "paperplane" },
	} :: { [string]: { string } },
	Weights = { 3, 2, 1 },
	-- Vitesse de chaque sorte, par rapport à `Speed` (1 si absente).
	SpeciesSpeed = { teddy = 0.9, windupbot = 0.7, paperplane = 1.6,cloudsheep = 0.8, swallow = 1.5, skywhale = 0.7, gemmouse = 1.2, geodeturtle = 0.6, crystalfox = 1.1, hedgehog = 0.8, moth = 1.2, sugarmouse = 1.3, snail = 0.5, ladybug = 0.8, jelly = 0.7, bee = 1.4 } :: { [string]: number },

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

	-- Variantes rares, tirées à l'apparition, de la moins rare à la plus rare. Elles ne
	-- s'achètent pas une par une ; la pluie dorée (StoreConfig.GoldRain) les impose un moment.
	Variants = {
		{ Key = "golden", Chance = 1 / 50, Multiplier = 10 },
		{ Key = "rainbow", Chance = 1 / 500, Multiplier = 50 },
	},

	-- Taille de chaque créature (chantier 4), tirée à l'apparition : ×exp(N(0, Spread)), sans
	-- limite. Avec 0,3 : deux sur trois entre ×0,74 et ×1,35, une sur huit sous ×0,7, ×2 une
	-- fois sur 100 environ, ×3 une fois sur 8 000, ×4 une fois sur 500 000. Elle multiplie les
	-- pièces (+5 % en moyenne) ; une grosse va moins vite (÷ racine de la taille).
	-- Au-delà de `Notable`, la taille est montrée à la capture.
	Size = { Spread = 0.3, Notable = 1.5 },
	-- Longueur en cm d'une créature de taille ×1, pour l'afficher.
	Lengths = {
		butterfly = 6,
		ladybug = 0.8,
		snail = 3,
		firefly = 1.5,
		bee = 1.4,
		beetle = 4,
		frog = 7,
		fish = 25,
		salamander = 15,
		cosmic = 10,
		jelly = 30,
		comet = 50,
		gummy = 5,
		sugarmouse = 8,
		cupcake = 7,
		shroomling = 12,
		hedgehog = 22,
		moth = 9,
		gemmouse = 9,
		geodeturtle = 28,
		crystalfox = 60,
		cloudsheep = 40,
		swallow = 18,
		skywhale = 150,
		teddy = 30,
		windupbot = 15,
		paperplane = 25,
	} :: { [string]: number },
	-- Toutes les sortes, dans l'ordre des statues de l'île et des statistiques.
	All = { "butterfly", "ladybug", "snail", "firefly", "bee", "beetle", "frog", "fish", "salamander", "cosmic", "jelly", "comet", "gummy", "sugarmouse", "cupcake", "shroomling", "hedgehog", "moth", "gemmouse", "geodeturtle", "crystalfox", "cloudsheep", "swallow", "skywhale", "teddy", "windupbot", "paperplane" },

	-- Records de la semaine (la plus grosse de chaque sorte attrapée par un joueur lui-même) :
	-- un magasin trié de Roblox par sorte et par semaine (lundi 0 h UTC), relu une sorte à la
	-- fois toutes les `ReadSeconds` secondes (Roblox limite les lectures).
	Records = { Store = "Biggest_v1", ReadSeconds = 20 },

	-- Combos : une capture du joueur moins de `Window` secondes après la précédente fait monter
	-- le combo ; chaque palier ajoute `Step` aux pièces, jusqu'à `Max` paliers (+50 %).
	Combo = { Window = 3, Step = 0.1, Max = 5 },

	-- Chasse à la rare : après `GoldenPity` créatures attrapées sans dorée ni arc-en-ciel, la
	-- prochaine qui apparaît est dorée (gardé dans la sauvegarde).
	GoldenPity = 60,

	-- La créature recherchée : une des sortes de la planète ; en attraper `Goals[rang]` (rang
	-- dans `Species`) rapporte `Reward` créatures normales. La suivante vient `Pause` secondes
	-- après. Seulement après le premier décollage.
	Wanted = { Goals = { 5, 4, 3 }, Reward = 10, Pause = 20 },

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

	-- Un visiteur aide son ami : la créature rapporte ses pièces au propriétaire, et le visiteur
	-- reçoit `HelperShare` de ce qu'elle lui vaudrait chez lui. La dorée du début reste à
	-- celui qui apprend.
	HelperShare = 0.5,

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
