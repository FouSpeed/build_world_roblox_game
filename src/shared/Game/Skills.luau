--!strict
-- Les points et les niveaux de compétence, et ce que chaque compétence ajoute. Utilisé par le
-- serveur (qui décide) et par l'interface.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local SkillConfig = require(script.Parent.Parent.Config.SkillConfig)
local PlanetUpgrades = require(script.Parent.PlanetUpgrades)
local PlayerData = require(script.Parent.PlayerData)
local Relics = require(script.Parent.Relics)
local Turbo = require(script.Parent.Turbo)

local Skills = {}

function Skills.get(key: string): SkillConfig.Skill?
	for _, skill in SkillConfig.Skills do
		if skill.Key == key then
			return skill
		end
	end
	return nil
end

-- XP à gagner pour passer du niveau `level` au suivant.
function Skills.xpNeeded(level: number): number
	local rules = GameConfig.Level
	return math.min(math.floor(rules.BaseXp * rules.Growth ^ (level - 1) + 0.5), rules.MaxCost)
end

-- Niveau du joueur, XP gagnée dans ce niveau et XP nécessaire pour le suivant.
function Skills.playerLevel(xp: number): (number, number, number)
	local level, remaining = 1, xp
	while true do
		local needed = Skills.xpNeeded(level)
		if remaining < needed then
			return level, math.floor(remaining), needed
		end
		remaining -= needed
		level += 1
	end
end

function Skills.level(data: PlayerData.Data, key: string): number
	return data.skills[key] or 0
end

-- Niveau maximal d'une compétence après les renaissances du joueur.
function Skills.maxLevel(data: PlayerData.Data, key: string): number
	local skill = assert(Skills.get(key), `Compétence inconnue : {key}`)
	local limit = SkillConfig.BaseMaxLevel + SkillConfig.LevelsPerRebirth * data.rebirths
	return math.min(limit, skill.Cap or limit)
end

-- Un point par niveau gagné, moins les points déjà dépensés.
function Skills.points(data: PlayerData.Data): number
	local level = Skills.playerLevel(data.xp)
	local spent = 0
	for _, invested in data.skills do
		spent += invested
	end
	return math.max(0, level - 1 - spent)
end

-- Ce que la compétence ajoute à son niveau actuel (0,2 = 20 %).
function Skills.bonus(data: PlayerData.Data, key: string): number
	local skill = assert(Skills.get(key), `Compétence inconnue : {key}`)
	return Skills.level(data, key) * skill.PerLevel
end

-- 1 + le bonus : ce par quoi multiplier une vitesse, une portée ou une capacité.
function Skills.factor(data: PlayerData.Data, key: string): number
	return 1 + Skills.bonus(data, key)
end

-- Toute l'XP gagnée passe par ici : compétence « Savoir », relique et amélioration.
function Skills.addXp(data: PlayerData.Data, amount: number)
	data.xp += amount
		* Skills.factor(data, "knowledge")
		* Relics.factor(data, "xp")
		* PlanetUpgrades.factor(data, "xp")
		* Turbo.factor()
end

-- Blocs offerts pour `blocks` blocs recyclés : chacun a la chance d'en donner un de plus
-- (au-delà de 100 %, un de plus à coup sûr et une chance d'un autre).
function Skills.bonusBlocks(data: PlayerData.Data, blocks: number, random: Random): number
	local chance = Skills.bonus(data, "bonusBlocks") + PlanetUpgrades.bonus(data, "bonusBlocks")
	local expected = blocks * chance
	if expected <= 0 then
		return 0
	end
	return math.floor(expected + random:NextNumber())
end

return Skills
