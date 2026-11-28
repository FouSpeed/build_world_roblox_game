--!strict
-- L'arbre de compétences : trois branches, toutes ouvertes dès le départ. Chaque niveau coûte
-- un point, et un point dépensé l'est définitivement.

export type Skill = {
	Key: string,
	Branch: string,
	PerLevel: number, -- effet ajouté à chaque niveau (une place d'arbre ou une part : 0,04 = 4 %)
	Cap: number?, -- niveau où la compétence s'arrête, quelles que soient les renaissances
}

local skills: { Skill } = {
	{ Key = "treeSlots", Branch = "harvest", PerLevel = 1, Cap = 25 }, -- de 15 à 40 arbres
	{ Key = "greenHands", Branch = "harvest", PerLevel = 0.04 }, -- pièces des arbres
	{ Key = "bigBag", Branch = "harvest", PerLevel = 0.05 }, -- capacité du sac
	{ Key = "fastComposters", Branch = "recycle", PerLevel = 0.05 }, -- composteurs et animaux recycleurs
	{ Key = "bonusBlocks", Branch = "recycle", PerLevel = 0.02 }, -- chance d'un bloc de plus
	{ Key = "knowledge", Branch = "recycle", PerLevel = 0.04 }, -- XP
	{ Key = "fastPlacers", Branch = "build", PerLevel = 0.05 }, -- poseurs, machines et animaux
	{ Key = "longArms", Branch = "build", PerLevel = 0.04 }, -- portée de pose du joueur
	{ Key = "boots", Branch = "build", PerLevel = 0.02, Cap = 15 }, -- vitesse de marche
}

local SkillConfig = {
	Branches = { "harvest", "recycle", "build" },
	Skills = skills,
	BaseMaxLevel = 5, -- niveau maximal sans renaissance
	LevelsPerRebirth = 5,
}

return SkillConfig
