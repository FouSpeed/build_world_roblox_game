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
	{ Key = "recycle", Color = Color3.fromRGB(255, 160, 40) }, -- composteurs et animaux recycleurs
	{ Key = "build", Color = Color3.fromRGB(255, 110, 100) }, -- poseurs, machines et animaux
	{ Key = "xp", Color = Color3.fromRGB(185, 120, 250) }, -- XP
	{ Key = "resource", Color = Color3.fromRGB(90, 185, 255) }, -- ressource de planète
}

local RelicConfig = {
	Relics = relics,
	MaxLevel = 5,
	-- Un socle par relique : celui du numéro d'une planète s'ouvre quand on l'a quittée.
	Pedestals = #relics,
	BaseBonus = 0.10, -- bonus au niveau 1 (0,1 = 10 %)
	BonusPerLevel = 0.05, -- ajouté à chaque niveau suivant
	DropChance = 0.001, -- par bloc recyclé, en jeu seulement
}

return RelicConfig
