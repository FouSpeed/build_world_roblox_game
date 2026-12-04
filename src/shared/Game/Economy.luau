--!strict
-- Formules d'équilibrage, utilisées par le serveur (qui décide) et par l'interface
-- (qui affiche les mêmes prix). Les valeurs viennent des fichiers de configuration.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)
local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)
local RebirthTree = require(script.Parent.RebirthTree)
local FriendBonus = require(script.Parent.FriendBonus)
local CoreConfig = require(script.Parent.Parent.Config.CoreConfig)
local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local Collection = require(script.Parent.Collection)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local Loot = require(script.Parent.Loot)
local PlanetUpgrades = require(script.Parent.PlanetUpgrades)
local PlayerData = require(script.Parent.PlayerData)
local Relics = require(script.Parent.Relics)
local Skills = require(script.Parent.Skills)
local Store = require(script.Parent.Store)
local Turbo = require(script.Parent.Turbo)

local Economy = {}

-- Vitesse de production : machines, animaux, feuilles et ressources de planète. Le boost la
-- double.
-- Cristaux (un par décollage, remis à zéro au rebirth), rebirths, arbre de rebirth et boost.
function Economy.speed(data: PlayerData.Data): number
	return (1 + data.crystals * GameConfig.Rebirth.SpeedBonusPerCrystal)
		* (1 + data.reborn * RebirthConfig.SpeedBonus)
		* (1 + RebirthTree.bonus(data, "speed"))
		* PlanetUpgrades.factor(data, "all")
		* Store.boostFactor(data)
		* FriendBonus.factor(data)
		* Turbo.factor()
end

function Economy.coinMultiplier(data: PlayerData.Data): number
	return (1 + data.crystals * GameConfig.Rebirth.CoinBonusPerCrystal)
		* (1 + data.reborn * RebirthConfig.CoinBonus)
		* (1 + RebirthTree.bonus(data, "coins"))
		* PlanetUpgrades.factor(data, "all")
end

-- Distance à laquelle le joueur remplit un emplacement fantôme : décollages et arbre de rebirth.
function Economy.buildReach(data: PlayerData.Data): number
	return (GameConfig.Reach.Build + RebirthTree.bonus(data, "buildReach"))
		* (1 + data.crystals * GameConfig.Rebirth.ReachBonusPerCrystal)
end

-- Délai entre deux tuiles posées par le joueur : l'arbre de rebirth le raccourcit.
function Economy.buildInterval(data: PlayerData.Data): number
	return GameConfig.BuildInterval / (1 + RebirthTree.bonus(data, "buildSpeed"))
end

-- Vitesse de marche du joueur : les rebirths l'augmentent (et l'aide TestTurbo).
function Economy.walkFactor(data: PlayerData.Data): number
	return Turbo.walk() * (1 + math.min(data.reborn * RebirthConfig.WalkBonus, RebirthConfig.MaxWalkBonus))
end

-- Secondes de pousse que gagnent les arbres en une seconde.
function Economy.growthSpeed(_data: PlayerData.Data): number
	return Turbo.factor()
end

-- Part de la production normale gardée pendant une absence.
function Economy.offlineEfficiency(data: PlayerData.Data): number
	return GameConfig.Offline.Efficiency + PlanetUpgrades.bonus(data, "offline")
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

-- Créatures : la seule source de pièces (phase 7)

-- Tous les bonus de pièces : cristaux, compétence, améliorations, relique, atout de la planète,
-- pages du carnet, pass et boost (qui se multiplient).
function Economy.coinFactor(data: PlayerData.Data): number
	return Economy.coinMultiplier(data)
		* Collection.factor(data)
		* Skills.factor(data, "greenHands")
		* PlanetUpgrades.factor(data, "coins")
		* Relics.factor(data, "coins")
		* PlanetCatalog.boost(data.planet, "coins")
		* Store.coinFactor(data)
		* Store.boostFactor(data)
		* FriendBonus.factor(data)
		* Turbo.factor()
end

-- Par quoi une variante multiplie la valeur d'une créature (« golden », « rainbow »).
function Economy.variantMultiplier(variant: string?): number
	for _, entry in CreatureConfig.Variants do
		if entry.Key == variant then
			return entry.Multiplier
		end
	end
	return 1
end

-- Améliorations des créatures (achetées en pièces)

function Economy.creatureUpgrade(key: string): { [string]: any }?
	for _, upgrade in CreatureConfig.Upgrades do
		if upgrade.Key == key then
			return upgrade
		end
	end
	return nil
end

function Economy.creatureLevel(data: PlayerData.Data, key: string): number
	return data.creatureUpgrades[key] or 0
end

-- Prix du niveau suivant ; nil au niveau maximal ou pour une clé inconnue.
function Economy.creatureUpgradePrice(data: PlayerData.Data, key: string): number?
	local upgrade = Economy.creatureUpgrade(key)
	local level = Economy.creatureLevel(data, key)
	if not upgrade or level >= upgrade.MaxLevel then
		return nil
	end
	return math.floor(upgrade.Price * upgrade.PriceGrowth ^ level + 0.5)
end

local function creatureEffect(data: PlayerData.Data, effect: string): (number, number)
	for _, upgrade in CreatureConfig.Upgrades do
		if upgrade.Effect == effect then
			return Economy.creatureLevel(data, upgrade.Key), upgrade.PerLevel
		end
	end
	return 0, 0
end

-- Créatures de plus en même temps.
function Economy.extraCreatures(data: PlayerData.Data): number
	local level, per = creatureEffect(data, "count")
	return level * per
end

-- Délai avant qu'une nouvelle créature apparaisse.
function Economy.spawnDelay(data: PlayerData.Data): number
	local level, per = creatureEffect(data, "spawn")
	return CreatureConfig.RespawnSeconds * per ^ level / Turbo.factor()
end

-- Par quoi multiplier les chances des créatures rares.
function Economy.rareFactor(data: PlayerData.Data): number
	local level, per = creatureEffect(data, "rare")
	return 1 + level * per
end

-- Ce que rapporte en moyenne une créature, variantes comprises, divisé par une normale.
function Economy.averageVariant(data: PlayerData.Data?): number
	local factor = if data then Economy.rareFactor(data) else 1
	local average = 1
	for _, entry in CreatureConfig.Variants do
		average += entry.Chance * factor * (entry.Multiplier - 1)
	end
	return average
end

-- Éclats de noyau que rapporte le niveau `level` de la planète 11 une fois rempli.
function Economy.shardsFor(level: number): number
	return math.floor(CoreConfig.ShardBase * CoreConfig.ShardGrowth ^ (level - 1) + 0.5)
end

-- Pièces que rapporte une créature attrapée sur la planète en cours ; `size` : sa taille (×1
-- si absente), qui multiplie les pièces.
function Economy.creatureValue(data: PlayerData.Data, variant: string?, size: number?): number
	local planet = math.clamp(data.planet, 1, PlanetCatalog.Count + 1)
	local base = CreatureConfig.BaseValue * CreatureConfig.Growth ^ (planet - 1)
	-- Sur la planète 11, elles rapportent un peu plus à chaque niveau.
	local level = PlanetCatalog.coreLevel(data.planet)
	if level then
		base *= CoreConfig.ValueGrowth ^ (level - 1)
	end
	return math.floor(base * Economy.variantMultiplier(variant) * (size or 1) * Economy.coinFactor(data) + 0.5)
end

-- Pièces rapportées chaque seconde, en moyenne, par les animaux ramasseurs qui attrapent des
-- créatures (sans le joueur). Sert hors ligne.
function Economy.income(data: PlayerData.Data): number
	local power = 0
	local places = Store.maxActive(data)
	for index, key in data.active do
		if index > places then
			break
		end
		local species = PlayerData.parseAnimal(key)
		if Loot.parseSpecies(species) == "collector" then
			power += Economy.animalPower(data, key)
		end
	end
	return power
		* CreatureConfig.AnimalCatch
		* Economy.speed(data)
		* Economy.creatureValue(data)
		* Economy.averageVariant(data)
end

-- Feuilles par seconde d'un arbre, avant le bonus de vitesse.
function Economy.leafRate(kind: string, level: number): number
	return Economy.treeBonus(level) / GameConfig.Tree.Kinds[kind].DropInterval
end

-- Par quoi multiplier les feuilles par seconde d'un arbre : renaissances, améliorations et
-- relique.
function Economy.leafSpeed(data: PlayerData.Data): number
	return Economy.speed(data) * Relics.factor(data, "leaves")
end

-- Part de vitesse de vidage du sac donnée par les arbres plantés sur la planète.
function Economy.treeDepositBonus(trees: { PlayerData.Tree }): number
	local total = 0
	for _, tree in trees do
		total += GameConfig.Tree.Kinds[tree.kind].DepositBonus
	end
	return math.min(total, GameConfig.Tree.MaxDepositBonus)
end

-- Poussière d'étoile produite chaque seconde par les arbres de la planète terminée `planet`.
function Economy.resourceRate(
	data: PlayerData.Data,
	planet: number,
	trees: { PlayerData.Tree },
	clock: number?
): number
	local total = 0
	for _, tree in trees do
		local level = Economy.levelOf(data, tree, clock)
		total += GameConfig.Tree.Kinds[tree.kind].ResourcePerSecond * Economy.treeBonus(level)
	end
	return total
		* Economy.speed(data)
		* PlanetUpgrades.factor(data, "resource")
		* PlanetCatalog.boost(planet, "resource")
end

-- Arbres plantés au plus sur une planète : les compétences ajoutent des places.
function Economy.treeLimit(data: PlayerData.Data): number
	local limit = GameConfig.Tree.Limit + Skills.bonus(data, "treeSlots") + RebirthTree.bonus(data, "trees")
	return math.min(limit, RebirthConfig.MaxTrees)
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

-- Par quoi multiplier la vitesse des composteurs : compétence,
-- relique, améliorations et atout de la planète en cours.
function Economy.recycleFactor(data: PlayerData.Data): number
	return Skills.factor(data, "fastComposters")
		* Relics.factor(data, "recycle")
		* PlanetUpgrades.factor(data, "recycle")
		* PlanetCatalog.boost(data.planet, "recycle")
end

-- La même chose pour les poseurs, machines et animaux.
function Economy.buildFactor(data: PlayerData.Data): number
	return Skills.factor(data, "fastPlacers")
		* Relics.factor(data, "build")
		* PlanetUpgrades.factor(data, "build")
		* PlanetCatalog.boost(data.planet, "build")
end

-- Et pour les ramasseurs, machines et animaux (aucun bonus à part depuis la v13).
function Economy.pickupFactor(_data: PlayerData.Data): number
	return 1
end

-- Actions par seconde d'un animal avec les bonus de son rôle.
function Economy.animalPower(data: PlayerData.Data, key: string): number
	local species = PlayerData.parseAnimal(key)
	local role = Loot.parseSpecies(species)
	local factor = 1
	if role == "placer" then
		factor = Economy.buildFactor(data)
	elseif role == "collector" then
		factor = Economy.pickupFactor(data)
	end
	return Economy.animalRate(key) * factor
end

-- Prix des tirages

-- Arrondit un prix à deux chiffres significatifs, vers le haut.
local function roundPrice(price: number): number
	local unit = 10 ^ math.max(0, math.floor(math.log10(price)) - 1)
	return math.ceil(price / unit - 1e-6) * unit
end

-- Prix de l'achat direct d'une rareté, pour les joueurs sans tirage au sort : ce que coûte en
-- moyenne cette rareté avec le tirage le plus avantageux (prix ÷ chance), parmi les tirages
-- ouverts (`bestPlanet`, planète la plus loin atteinte ; tous si absent). Aucun : pas en vente.
local function directPrice(rarity: string, priceOf: (LootConfig.Tier) -> number, bestPlanet: number?): number?
	local best: number? = nil
	for _, tier in LootConfig.Tiers do
		local chance = tier.Odds[rarity]
		if chance and (not bestPlanet or bestPlanet >= tier.Planet) then
			local expected = priceOf(tier) / (chance / 100)
			best = if best then math.min(best, expected) else expected
		end
	end
	return if best then roundPrice(best) else nil
end

function Economy.directAnimalPrice(rarity: string, bestPlanet: number?): number?
	return directPrice(rarity, function(tier)
		return tier.EggPrice
	end, bestPlanet)
end

function Economy.directSeedPrice(rarity: string, bestPlanet: number?): number?
	return directPrice(rarity, function(tier)
		return tier.SeedPrice
	end, bestPlanet)
end

-- Sac et machines

-- Capacité qu'aurait le sac à ce niveau d'amélioration.
function Economy.bagCapacityAt(data: PlayerData.Data, level: number): number
	local bag = GameConfig.Bag
	local base = bag.BaseCapacity + bag.CapacityPerLevel * level
	local rebirths = 1 + bag.RebirthBonus * data.rebirths
	return math.floor(base * rebirths * Skills.factor(data, "bigBag") + 0.5)
end

function Economy.bagCapacity(data: PlayerData.Data): number
	return Economy.bagCapacityAt(data, data.bagLevel)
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
	if not config then
		return 0
	end
	return config.Rate + config.RatePerLevel * (level - 1)
end

-- Feuilles transformées chaque seconde par le composteur posé, bonus compris : ce qu'affiche son panneau.
function Economy.compostRate(data: PlayerData.Data): number
	local total = 0
	for _, machine in data.machines do
		if machine.tile ~= 0 and machine.kind == "basic" then
			total += Economy.machineRate(machine.kind, machine.level)
		end
	end
	return total * Economy.speed(data) * Economy.recycleFactor(data)
end

-- Niveau du joueur, XP gagnée dans ce niveau et XP nécessaire pour le suivant.
function Economy.level(xp: number): (number, number, number)
	return Skills.playerLevel(xp)
end

return Economy
