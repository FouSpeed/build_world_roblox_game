--!strict
-- Formules d'équilibrage, utilisées par le serveur (qui décide) et par l'interface
-- (qui affiche les mêmes prix). Les valeurs viennent des fichiers de configuration.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local Loot = require(script.Parent.Loot)
local PlayerData = require(script.Parent.PlayerData)

local Economy = {}

function Economy.speed(data: PlayerData.Data): number
	return 1 + data.crystals * GameConfig.Rebirth.SpeedBonusPerCrystal
end

function Economy.coinMultiplier(data: PlayerData.Data): number
	return 1 + data.crystals * GameConfig.Rebirth.CoinBonusPerCrystal
end

-- Arbres

-- Niveau d'un arbre qui a poussé pendant `growth` secondes.
function Economy.treeLevel(growth: number): number
	local tree = GameConfig.Tree
	local steps = (math.max(0, growth) / tree.LevelSeconds) ^ (1 / tree.LevelExponent)
	return math.floor(steps + 1e-6) + 1
end

-- Temps de pousse nécessaire pour atteindre un niveau.
function Economy.growthFor(level: number): number
	local tree = GameConfig.Tree
	return tree.LevelSeconds * (level - 1) ^ tree.LevelExponent
end

-- Niveau d'un arbre planté. `clock` : horloge des arbres, celle de la partie par défaut.
function Economy.levelOf(data: PlayerData.Data, tree: PlayerData.Tree, clock: number?): number
	return Economy.treeLevel((clock or data.clock) - tree.birth)
end

function Economy.treeBonus(level: number): number
	return 1 + GameConfig.Tree.BonusPerLevel * (level - 1)
end

-- Taille affichée d'un arbre.
function Economy.treeScale(level: number): number
	local tree = GameConfig.Tree
	local scale, last = tree.Stages[1].Scale, 1
	for _, stage in tree.Stages do
		if level >= stage.Level then
			scale, last = stage.Scale, stage.Level
		end
	end
	if last == tree.Stages[#tree.Stages].Level then
		scale += (level - last) * tree.ScalePerLevelAfter
	end
	return math.min(scale, tree.MaxScale)
end

-- Pièces rapportées chaque seconde par un arbre de ce type et de ce niveau.
function Economy.treeIncome(data: PlayerData.Data, kind: string, level: number): number
	return GameConfig.Tree.Kinds[kind].CoinsPerSecond * Economy.treeBonus(level) * Economy.coinMultiplier(data)
end

-- Pièces rapportées chaque seconde par tous les arbres de la planète en cours.
function Economy.income(data: PlayerData.Data, clock: number?): number
	local total = 0
	for _, tree in data.trees do
		total += Economy.treeIncome(data, tree.kind, Economy.levelOf(data, tree, clock))
	end
	return total
end

-- Feuilles par seconde d'un arbre, avant le bonus de vitesse.
function Economy.leafRate(kind: string, level: number): number
	return Economy.treeBonus(level) / GameConfig.Tree.Kinds[kind].DropInterval
end

function Economy.treeLimit(_data: PlayerData.Data): number
	return GameConfig.Tree.Limit -- l'arbre de compétences l'augmentera (phase 3)
end

function Economy.groundLeafCap(treeCount: number): number
	local tree = GameConfig.Tree
	return math.min(tree.GroundLeavesLimit, tree.MaxGroundLeaves + tree.GroundLeavesPerTree * math.max(0, treeCount - 1))
end

-- Animaux

-- Actions par seconde d'un animal ("espèce:étoiles"), avant le bonus de vitesse.
function Economy.animalRate(key: string): number
	local species, stars = PlayerData.parseAnimal(key)
	local _, rarity = Loot.parseSpecies(species)
	if not rarity then
		return 0
	end
	return AnimalConfig.Rates[rarity] * (1 + AnimalConfig.StarBonus * stars)
end

-- Prix des tirages

-- Arrondit un prix à deux chiffres significatifs, vers le haut.
local function roundPrice(price: number): number
	local unit = 10 ^ math.max(0, math.floor(math.log10(price)) - 1)
	return math.ceil(price / unit - 1e-6) * unit
end

-- Prix de l'achat direct d'une rareté, pour les joueurs sans tirage au sort : ce que coûte en
-- moyenne cette rareté avec le tirage le plus avantageux (prix ÷ chance).
local function directPrice(rarity: string, priceOf: (LootConfig.Tier) -> number): number?
	local best: number? = nil
	for _, tier in LootConfig.Tiers do
		local chance = tier.Odds[rarity]
		if chance then
			local expected = priceOf(tier) / (chance / 100)
			best = if best then math.min(best, expected) else expected
		end
	end
	return if best then roundPrice(best) else nil
end

function Economy.directAnimalPrice(rarity: string): number?
	return directPrice(rarity, function(tier)
		return tier.EggPrice
	end)
end

function Economy.directSeedPrice(rarity: string): number?
	return directPrice(rarity, function(tier)
		return tier.SeedPrice
	end)
end

-- Sac et machines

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
