--!strict
-- L'arbre de compétences : trois branches, toutes ouvertes dès le départ. Chaque niveau coûte
-- un point, et un point dépensé l'est définitivement.

export type Skill = {
	Key: string,
	Branch: string,
	PerLevel: number, -- effet ajouté à chaque niveau (une place d'arbre ou une part : 0,04 = 4 %)
	Cap: number?, -- niveau où la compétence s'arrête, quelles que soient les renaissances
}

-- Peu de compétences, mais assez fortes pour qu'on sente chaque point (v13 : 9 → 5).
local skills: { Skill } = {
	{ Key = "treeSlots", Branch = "harvest", PerLevel = 1, Cap = 25 }, -- de 15 à 40 arbres
	{ Key = "greenHands", Branch = "harvest", PerLevel = 0.10 }, -- pièces
	{ Key = "bigBag", Branch = "harvest", PerLevel = 0.15 }, -- capacité du sac
	{ Key = "fastComposters", Branch = "recycle", PerLevel = 0.10 }, -- composteurs
	{ Key = "fastPlacers", Branch = "build", PerLevel = 0.10 }, -- poseurs, machines et animaux
}

-- Retirées en v13 : leurs points sont rendus au joueur.
local removed = { "bonusBlocks", "knowledge", "longArms", "boots" }

local SkillConfig = {
	Branches = { "harvest", "recycle", "build" },
	Skills = skills,
	Removed = removed,
	BaseMaxLevel = 5, -- niveau maximal sans renaissance
	LevelsPerRebirth = 5,
}

return SkillConfig
