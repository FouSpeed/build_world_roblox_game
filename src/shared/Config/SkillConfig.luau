--!strict
-- L'arbre de compétences : trois branches qui partent d'une racine. Une compétence avec
-- `Requires` reste fermée tant qu'une autre n'a pas assez de niveaux. Chaque niveau coûte un
-- point, et un point dépensé l'est définitivement.

export type Skill = {
	Key: string,
	Branch: string,
	PerLevel: number, -- effet ajouté à chaque niveau (une place d'arbre ou une part : 0,04 = 4 %)
	Cap: number?, -- niveau où la compétence s'arrête, quelles que soient les renaissances
	Requires: { Skill: string, Level: number }?, -- à atteindre avant d'ouvrir celle-ci
}

-- Peu de compétences, mais assez fortes pour qu'on sente chaque point (v13 : 9 → 5).
local afterHands = { Skill = "greenHands", Level = 2 }
local skills: { Skill } = {
	{ Key = "treeSlots", Branch = "harvest", PerLevel = 1, Cap = 25, Requires = afterHands }, -- de 15 à 40 arbres
	{ Key = "greenHands", Branch = "harvest", PerLevel = 0.10 }, -- pièces
	{ Key = "bigBag", Branch = "harvest", PerLevel = 0.15, Requires = afterHands }, -- capacité du sac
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
