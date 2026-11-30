--!strict
-- Les améliorations vendues par le marchand des planètes, payées avec la ressource d'une
-- planète terminée. Elles sont permanentes. `Effect` dit ce qu'elles augmentent :
--   "coins"    pièces des créatures, partout
--   "leaves"   feuilles des arbres, partout
--   "seeds"    chances qu'une graine tombe, partout (la rareté ne change pas)
--   "resource" production de sa ressource par les planètes qui la donnent
--   "recycle"  vitesse des composteurs et des animaux recycleurs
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
	Resource: string, -- ressource qui la paie
	Effect: string,
	PerLevel: number, -- 0,05 = +5 % par niveau
	Endless: boolean?,
}

local upgrades: { Upgrade } = {
	{ Key = "humusCoins", Resource = "humus", Effect = "coins", PerLevel = 0.05 },
	{ Key = "humusLeaves", Resource = "humus", Effect = "leaves", PerLevel = 0.05 },
	{ Key = "humusSeeds", Resource = "humus", Effect = "seeds", PerLevel = 0.05 },
	{ Key = "humusResource", Resource = "humus", Effect = "resource", PerLevel = 0.05 },
	-- Quartz : l'atelier
	{ Key = "quartzRecycle", Resource = "quartz", Effect = "recycle", PerLevel = 0.05 },
	{ Key = "quartzBuild", Resource = "quartz", Effect = "build", PerLevel = 0.05 },
	{ Key = "quartzBag", Resource = "quartz", Effect = "bag", PerLevel = 0.05 },
	{ Key = "quartzResource", Resource = "quartz", Effect = "resource", PerLevel = 0.05 },
	-- Ambre : l'aventure
	{ Key = "amberXp", Resource = "amber", Effect = "xp", PerLevel = 0.05 },
	{ Key = "amberPickup", Resource = "amber", Effect = "pickup", PerLevel = 0.05 },
	{ Key = "amberBlocks", Resource = "amber", Effect = "bonusBlocks", PerLevel = 0.01 },
	{ Key = "amberResource", Resource = "amber", Effect = "resource", PerLevel = 0.05 },
	-- Perle : le repos
	{ Key = "pearlOffline", Resource = "pearl", Effect = "offline", PerLevel = 0.02 },
	{ Key = "pearlGrowth", Resource = "pearl", Effect = "growth", PerLevel = 0.05 },
	{ Key = "pearlWalk", Resource = "pearl", Effect = "walk", PerLevel = 0.01 },
	{ Key = "pearlResource", Resource = "pearl", Effect = "resource", PerLevel = 0.05 },
	-- Obsidienne : la puissance
	{ Key = "obsidianCoins", Resource = "obsidian", Effect = "coins", PerLevel = 0.05 },
	{ Key = "obsidianRecycle", Resource = "obsidian", Effect = "recycle", PerLevel = 0.05 },
	{ Key = "obsidianBuild", Resource = "obsidian", Effect = "build", PerLevel = 0.05 },
	{ Key = "obsidianResource", Resource = "obsidian", Effect = "resource", PerLevel = 0.05 },
	-- Poussière d'étoile : sans fin, par petits pas
	{ Key = "stardustCoins", Resource = "stardust", Effect = "coins", PerLevel = 0.02, Endless = true },
	{ Key = "stardustLeaves", Resource = "stardust", Effect = "leaves", PerLevel = 0.02, Endless = true },
	{ Key = "stardustRecycle", Resource = "stardust", Effect = "recycle", PerLevel = 0.02, Endless = true },
	{ Key = "stardustResource", Resource = "stardust", Effect = "resource", PerLevel = 0.02, Endless = true },
	-- Éclats de noyau (planète 11, phase 7) : sans fin, ils accélèrent le remplissage.
	{ Key = "shardsRecycle", Resource = "shards", Effect = "recycle", PerLevel = 0.02, Endless = true },
	{ Key = "shardsLeaves", Resource = "shards", Effect = "leaves", PerLevel = 0.02, Endless = true },
	{ Key = "shardsBag", Resource = "shards", Effect = "bag", PerLevel = 0.02, Endless = true },
	{ Key = "shardsCoins", Resource = "shards", Effect = "coins", PerLevel = 0.02, Endless = true },
}

local PlanetUpgradeConfig = {
	Upgrades = upgrades,
	MaxLevel = 10,
	-- Le niveau 1 coûte `Price`, chaque niveau suivant `PriceGrowth` fois plus : environ
	-- 41 000 pour les quatre améliorations d'une ressource, soit 3 à 4 jours.
	Price = 90,
	PriceGrowth = 1.5,
	EndlessPriceGrowth = 1.2, -- pour les améliorations sans niveau maximal
}

return PlanetUpgradeConfig
