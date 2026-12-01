--!strict
-- Les améliorations vendues par le marchand des planètes, toutes payées en Poussière d'étoile
-- (la seule ressource des planètes terminées). Elles sont rangées par famille de planètes : une
-- famille s'ouvre quand l'une de ses planètes est terminée. Elles sont permanentes. `Effect` dit
-- ce qu'elles augmentent :
--   "coins"    pièces des créatures
--   "recycle"  vitesse des composteurs
--   "build"    vitesse des poseurs, machines et animaux
--   "offline"  part de la production gardée hors ligne (ajoutée aux 50 %)
--   "resource" Poussière d'étoile produite par toutes les planètes terminées
--   "all"      vitesse et pièces, tout ensemble
-- Peu d'améliorations, mais fortes (v13 : 28 → 7). Les bonus d'un même effet s'additionnent.
-- `Endless` : aucun niveau maximal.

export type Upgrade = {
	Key: string, -- sert aux traductions et à la sauvegarde : ne pas le changer
	Family: string, -- famille de planètes qui l'ouvre (onglet du marchand)
	Effect: string,
	PerLevel: number, -- 0,05 = +5 % par niveau
	Endless: boolean?,
}

local upgrades: { Upgrade } = {
	{ Key = "humusCoins", Family = "humus", Effect = "coins", PerLevel = 0.20 },
	{ Key = "quartzRecycle", Family = "quartz", Effect = "recycle", PerLevel = 0.20 },
	{ Key = "amberBuild", Family = "amber", Effect = "build", PerLevel = 0.20 },
	{ Key = "pearlOffline", Family = "pearl", Effect = "offline", PerLevel = 0.05 },
	{ Key = "obsidianResource", Family = "obsidian", Effect = "resource", PerLevel = 0.20 },
	-- Sans fin : un peu de tout, à chaque niveau.
	{ Key = "stardustAll", Family = "stardust", Effect = "all", PerLevel = 0.05, Endless = true },
	{ Key = "shardsAll", Family = "shards", Effect = "all", PerLevel = 0.05, Endless = true },
}

-- Retirées en v13 : la Poussière d'étoile dépensée est rendue. `Endless` dit quel prix elles
-- avaient.
local removed: { { Key: string, Endless: boolean? } } = {
	{ Key = "humusLeaves" },
	{ Key = "humusSeeds" },
	{ Key = "humusResource" },
	{ Key = "quartzBuild" },
	{ Key = "quartzBag" },
	{ Key = "quartzResource" },
	{ Key = "amberXp" },
	{ Key = "amberPickup" },
	{ Key = "amberBlocks" },
	{ Key = "amberResource" },
	{ Key = "pearlGrowth" },
	{ Key = "pearlWalk" },
	{ Key = "pearlResource" },
	{ Key = "obsidianCoins" },
	{ Key = "obsidianRecycle" },
	{ Key = "obsidianBuild" },
	{ Key = "stardustCoins", Endless = true },
	{ Key = "stardustLeaves", Endless = true },
	{ Key = "stardustRecycle", Endless = true },
	{ Key = "stardustResource", Endless = true },
	{ Key = "shardsRecycle", Endless = true },
	{ Key = "shardsLeaves", Endless = true },
	{ Key = "shardsBag", Endless = true },
	{ Key = "shardsCoins", Endless = true },
}

local PlanetUpgradeConfig = {
	Upgrades = upgrades,
	Removed = removed,
	MaxLevel = 10,
	-- Le niveau 1 coûte `Price`, chaque niveau suivant `PriceGrowth` fois plus : environ
	-- 41 000 pour les quatre améliorations d'une famille.
	Price = 90,
	PriceGrowth = 1.5,
	EndlessPriceGrowth = 1.2, -- pour les améliorations sans niveau maximal
}

return PlanetUpgradeConfig
