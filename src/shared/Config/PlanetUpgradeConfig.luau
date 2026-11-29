--!strict
-- Les améliorations vendues par le marchand des planètes, payées avec la ressource d'une
-- planète terminée. Elles sont permanentes. `Effect` dit ce qu'elles augmentent :
--   "coins"    pièces des arbres, partout
--   "leaves"   feuilles des arbres, partout
--   "seeds"    chances qu'une graine tombe, partout (la rareté ne change pas)
--   "resource" production de sa ressource par les planètes qui la donnent

export type Upgrade = {
	Key: string, -- sert aux traductions et à la sauvegarde : ne pas le changer
	Resource: string, -- ressource qui la paie
	Effect: string,
	PerLevel: number, -- 0,05 = +5 % par niveau
}

local upgrades: { Upgrade } = {
	{ Key = "humusCoins", Resource = "humus", Effect = "coins", PerLevel = 0.05 },
	{ Key = "humusLeaves", Resource = "humus", Effect = "leaves", PerLevel = 0.05 },
	{ Key = "humusSeeds", Resource = "humus", Effect = "seeds", PerLevel = 0.05 },
	{ Key = "humusResource", Resource = "humus", Effect = "resource", PerLevel = 0.05 },
}

local PlanetUpgradeConfig = {
	Upgrades = upgrades,
	MaxLevel = 10,
	-- Le niveau 1 coûte `Price`, chaque niveau suivant `PriceGrowth` fois plus : environ
	-- 41 000 pour les quatre améliorations de l'Humus, soit 3 à 4 jours.
	Price = 90,
	PriceGrowth = 1.5,
}

return PlanetUpgradeConfig
