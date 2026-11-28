--!strict
-- Formules d'équilibrage, utilisées par le serveur (qui décide) et par l'interface
-- (qui affiche les mêmes prix). Les valeurs viennent de GameConfig.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local PlayerData = require(script.Parent.PlayerData)

local Economy = {}

function Economy.speed(data: PlayerData.Data): number
	return 1 + data.crystals * GameConfig.Rebirth.SpeedBonusPerCrystal
end

function Economy.coinMultiplier(data: PlayerData.Data): number
	return 1 + data.crystals * GameConfig.Rebirth.CoinBonusPerCrystal
end

-- Pièces rapportées chaque seconde par un arbre de ce type.
function Economy.treeIncome(data: PlayerData.Data, kind: string): number
	return GameConfig.Tree.Kinds[kind].CoinsPerSecond * Economy.coinMultiplier(data)
end

-- Pièces rapportées chaque seconde par tous les arbres de la planète en cours.
function Economy.income(data: PlayerData.Data): number
	local total = 0
	for _, tree in data.trees do
		total += Economy.treeIncome(data, tree.kind)
	end
	return total
end

function Economy.bagCapacityAt(level: number, rebirths: number): number
	local bag = GameConfig.Bag
	local base = bag.BaseCapacity + bag.CapacityPerLevel * level
	return math.floor(base * (1 + bag.RebirthBonus * rebirths) + 0.5)
end

function Economy.bagCapacity(data: PlayerData.Data): number
	return Economy.bagCapacityAt(data.bagLevel, data.rebirths)
end

-- nil quand le sac est au niveau maximal.
function Economy.bagPrice(data: PlayerData.Data): number?
	local bag = GameConfig.Bag
	if data.bagLevel >= bag.MaxLevel then
		return nil
	end
	return math.floor(bag.Price * bag.PriceGrowth ^ data.bagLevel + 0.5)
end

function Economy.owned(data: PlayerData.Data, kind: string): number
	local count = 0
	for _, machine in data.machines do
		if machine.kind == kind then
			count += 1
		end
	end
	return count
end

-- nil quand le joueur possède déjà le maximum.
function Economy.machinePrice(data: PlayerData.Data, kind: string): number?
	local config = GameConfig.Machines[kind]
	local count = Economy.owned(data, kind)
	if not config or config.Price <= 0 or count >= config.MaxOwned then
		return nil
	end
	return math.floor(config.Price * config.PriceGrowth ^ count + 0.5)
end

function Economy.upgradePrice(kind: string, level: number): number?
	local config = GameConfig.Machines[kind]
	if not config or level >= config.MaxLevel then
		return nil
	end
	return math.floor(config.UpgradePrice * config.UpgradeGrowth ^ (level - 1) + 0.5)
end

function Economy.machineRate(kind: string, level: number): number
	local config = GameConfig.Machines[kind]
	return config.Rate + config.RatePerLevel * (level - 1)
end

-- Niveau du joueur, XP gagnée dans ce niveau et XP nécessaire pour le suivant.
function Economy.level(xp: number): (number, number, number)
	local level, remaining = 1, xp
	while true do
		local needed = math.floor(GameConfig.Level.BaseXp * GameConfig.Level.Growth ^ (level - 1) + 0.5)
		if remaining < needed then
			return level, math.floor(remaining), needed
		end
		remaining -= needed
		level += 1
	end
end

return Economy
