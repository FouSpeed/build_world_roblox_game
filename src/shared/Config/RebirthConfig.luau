--!strict
-- Le rebirth (phase 7) : quand la planète 11 (Nexus) est remplie jusqu'au niveau demandé, le
-- joueur peut repartir de la planète 1, plus fort. Il gagne des points à dépenser à l'autel
-- du rebirth, sur l'île commune.
--
-- À ne pas confondre avec le décollage (passer à la planète suivante), que les données
-- appellent encore `rebirths` pour ne pas changer les sauvegardes.

export type AltarUpgrade = {
	Key: string, -- sert aux traductions et à la sauvegarde : ne pas le changer
	Effect: string, -- "animals" (places d'animaux), "trees" (places d'arbres), "speed"
	PerLevel: number,
	MaxLevel: number?, -- nil : sans fin
	Price: number, -- points du premier niveau
	PriceStep: number, -- points de plus à chaque niveau
}

local RebirthConfig = {
	-- Niveau de Nexus à remplir pour le rebirth n : 1 pour le premier, puis 5 × (n - 1).
	FirstLevel = 1,
	LevelsPerRebirth = 5,

	-- Bonus permanents de chaque rebirth : vitesse (feuilles, recyclage, animaux) et pièces.
	SpeedBonus = 0.5,
	CoinBonus = 0.5,

	-- Les arbres, plantés ou non, ne dépassent jamais cette limite par planète (fluidité).
	MaxTrees = 40,

	-- L'autel : ce que les points de rebirth achètent.
	Altar = {
		{ Key = "altarAnimals", Effect = "animals", PerLevel = 1, MaxLevel = 5, Price = 2, PriceStep = 2 },
		{ Key = "altarTrees", Effect = "trees", PerLevel = 2, MaxLevel = 10, Price = 1, PriceStep = 1 },
		{ Key = "altarSpeed", Effect = "speed", PerLevel = 0.1, Price = 1, PriceStep = 1 },
	} :: { AltarUpgrade },
}

return RebirthConfig
