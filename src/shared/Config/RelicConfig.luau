--!strict
-- Les reliques : une par bonus. Seules celles posées sur un socle de l'observatoire agissent,
-- et leur bonus vaut partout. Une seule de chaque : un doublon la fait monter d'un niveau.
-- Elles ne s'achètent jamais.

export type Relic = {
	Key: string, -- dit aussi ce que la relique renforce
	Color: Color3,
}

local relics: { Relic } = {
	{ Key = "coins", Color = Color3.fromRGB(255, 205, 50) }, -- pièces des arbres
	{ Key = "leaves", Color = Color3.fromRGB(90, 220, 130) }, -- feuilles des arbres
	{ Key = "recycle", Color = Color3.fromRGB(255, 160, 40) }, -- composteurs
	{ Key = "build", Color = Color3.fromRGB(255, 110, 100) }, -- poseurs, machines et animaux
}

local RelicConfig = {
	Relics = relics,
	-- Retirées en v13 : leurs niveaux passent à la relique de pièces (5 au plus).
	Removed = { "xp", "resource" },
	MaxLevel = 5,
	-- Un socle par relique : celui du numéro d'une planète s'ouvre quand on l'a quittée.
	Pedestals = #relics,
	BaseBonus = 0.25, -- bonus au niveau 1 (0,25 = 25 %) : une relique se sent tout de suite
	BonusPerLevel = 0.25, -- ajouté à chaque niveau suivant (niveau 5 : +125 %)
	DropChance = 0.001, -- par bloc recyclé, en jeu seulement
}

return RelicConfig
