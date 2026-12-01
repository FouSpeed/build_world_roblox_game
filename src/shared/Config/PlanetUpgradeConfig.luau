--!strict
-- Les améliorations vendues par le marchand des planètes, toutes payées en Poussière d'étoile
-- (la seule ressource des planètes terminées). Elles sont rangées par famille de planètes : une
-- famille s'ouvre quand l'une de ses planètes est terminée. Elles sont permanentes. `Effect` dit
-- ce qu'elles augmentent :
--   "coins"    pièces des créatures, partout
--   "leaves"   feuilles des arbres, partout
--   "seeds"    chances qu'une graine tombe, partout (la rareté ne change pas)
--   "resource" Poussière d'étoile produite par les planètes de sa famille
--   "recycle"  vitesse des composteurs
--   "build"    vitesse des poseurs, machines et animaux
--   "pickup"   vitesse des ramasseurs, machines et animaux
--   "bag"      capacité du sac
--   "xp"       XP gagnée
--   "bonusBlocks" chances d'obtenir un bloc de plus
--   "offline"  part de la production gardée hors ligne (ajoutée aux 50 %)
--   "growth"   vitesse de pousse des arbres (leurs niveaux)
--   "walk"     vitesse de marche
-- Les bonus d'un même effet s'additionnent. `Endless` : aucun niveau maximal.

export type Upgrade = {
	Key: string, -- sert aux traductions et à la sauvegarde : ne pas le changer
	Family: string, -- famille de planètes qui l'ouvre (onglet du marchand)
	Effect: string,
	PerLevel: number, -- 0,05 = +5 % par niveau
	Endless: boolean?,
}

local upgrades: { Upgrade } = {
	{ Key = "humusCoins", Family = "humus", Effect = "coins", PerLevel = 0.05 },
	{ Key = "humusLeaves", Family = "humus", Effect = "leaves", PerLevel = 0.05 },
	{ Key = "humusSeeds", Family = "humus", Effect = "seeds", PerLevel = 0.05 },
	{ Key = "humusResource", Family = "humus", Effect = "resource", PerLevel = 0.05 },
	-- Quartz : l'atelier
	{ Key = "quartzRecycle", Family = "quartz", Effect = "recycle", PerLevel = 0.05 },
	{ Key = "quartzBuild", Family = "quartz", Effect = "build", PerLevel = 0.05 },
	{ Key = "quartzBag", Family = "quartz", Effect = "bag", PerLevel = 0.05 },
	{ Key = "quartzResource", Family = "quartz", Effect = "resource", PerLevel = 0.05 },
	-- Ambre : l'aventure
	{ Key = "amberXp", Family = "amber", Effect = "xp", PerLevel = 0.05 },
	{ Key = "amberPickup", Family = "amber", Effect = "pickup", PerLevel = 0.05 },
	{ Key = "amberBlocks", Family = "amber", Effect = "bonusBlocks", PerLevel = 0.01 },
	{ Key = "amberResource", Family = "amber", Effect = "resource", PerLevel = 0.05 },
	-- Perle : le repos
	{ Key = "pearlOffline", Family = "pearl", Effect = "offline", PerLevel = 0.02 },
	{ Key = "pearlGrowth", Family = "pearl", Effect = "growth", PerLevel = 0.05 },
	{ Key = "pearlWalk", Family = "pearl", Effect = "walk", PerLevel = 0.01 },
	{ Key = "pearlResource", Family = "pearl", Effect = "resource", PerLevel = 0.05 },
	-- Obsidienne : la puissance
	{ Key = "obsidianCoins", Family = "obsidian", Effect = "coins", PerLevel = 0.05 },
	{ Key = "obsidianRecycle", Family = "obsidian", Effect = "recycle", PerLevel = 0.05 },
	{ Key = "obsidianBuild", Family = "obsidian", Effect = "build", PerLevel = 0.05 },
	{ Key = "obsidianResource", Family = "obsidian", Effect = "resource", PerLevel = 0.05 },
	-- Poussière d'étoile : sans fin, par petits pas
	{ Key = "stardustCoins", Family = "stardust", Effect = "coins", PerLevel = 0.02, Endless = true },
	{ Key = "stardustLeaves", Family = "stardust", Effect = "leaves", PerLevel = 0.02, Endless = true },
	{ Key = "stardustRecycle", Family = "stardust", Effect = "recycle", PerLevel = 0.02, Endless = true },
	{ Key = "stardustResource", Family = "stardust", Effect = "resource", PerLevel = 0.02, Endless = true },
	-- Éclats de noyau (planète 11, phase 7) : sans fin, ils accélèrent le remplissage.
	{ Key = "shardsRecycle", Family = "shards", Effect = "recycle", PerLevel = 0.02, Endless = true },
	{ Key = "shardsLeaves", Family = "shards", Effect = "leaves", PerLevel = 0.02, Endless = true },
	{ Key = "shardsBag", Family = "shards", Effect = "bag", PerLevel = 0.02, Endless = true },
	{ Key = "shardsCoins", Family = "shards", Effect = "coins", PerLevel = 0.02, Endless = true },
}

local PlanetUpgradeConfig = {
	Upgrades = upgrades,
	MaxLevel = 10,
	-- Le niveau 1 coûte `Price`, chaque niveau suivant `PriceGrowth` fois plus : environ
	-- 41 000 pour les quatre améliorations d'une famille.
	Price = 90,
	PriceGrowth = 1.5,
	EndlessPriceGrowth = 1.2, -- pour les améliorations sans niveau maximal
}

return PlanetUpgradeConfig
