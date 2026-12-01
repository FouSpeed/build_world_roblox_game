--!strict
-- Les tirages au sort : toutes les issues possibles et leurs chances. Le serveur tire avec ces
-- listes et le client affiche les mêmes, avant l'achat.

local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)

-- `chance` est en pour cent ; la somme d'une liste fait 100.
export type Outcome = { key: string, rarity: string, chance: number }

local Loot = {}

function Loot.tier(key: string): LootConfig.Tier?
	for _, tier in LootConfig.Tiers do
		if tier.Key == key then
			return tier
		end
	end
	return nil
end

-- Ce type d'œuf et de graine est-il ouvert, pour la planète la plus loin atteinte ?
function Loot.unlocked(tierKey: string, bestPlanet: number): boolean
	local tier = Loot.tier(tierKey)
	return tier ~= nil and bestPlanet >= tier.Planet
end

function Loot.rank(rarity: string): number
	return table.find(LootConfig.Rarities, rarity) or 0
end

function Loot.species(role: string, rarity: string): string
	return `{role}_{rarity}`
end

-- Rôle et rareté d'une espèce ; nil si elle n'existe pas.
function Loot.parseSpecies(species: string): (string?, string?)
	local role, rarity = string.match(species, "^(%a+)_(%a+)$")
	if not role or not rarity or not AnimalConfig.Looks[species] then
		return nil, nil
	end
	return role, rarity
end

-- Chances par rareté d'un œuf ou d'une graine, de la plus fréquente à la plus rare.
-- `guaranteed` : on retire les raretés sous la garantie et on garde les proportions du reste.
-- `first` : le tout premier œuf, au moins `LootConfig.FirstEggMinimum`, de la même façon.
function Loot.rarityOutcomes(tierKey: string, guaranteed: boolean?, first: boolean?): { Outcome }
	local tier = assert(Loot.tier(tierKey), `Type inconnu : {tierKey}`)
	local minimum = if guaranteed then Loot.rank(tier.Guarantee) else 1
	if first then
		minimum = math.max(minimum, Loot.rank(LootConfig.FirstEggMinimum))
	end
	local total = 0
	for rank, rarity in LootConfig.Rarities do
		if rank >= minimum then
			total += tier.Odds[rarity] or 0
		end
	end
	local list: { Outcome } = {}
	for rank, rarity in LootConfig.Rarities do
		local chance = tier.Odds[rarity]
		if rank >= minimum and chance then
			table.insert(list, { key = rarity, rarity = rarity, chance = chance / total * 100 })
		end
	end
	return list
end

-- Chances par espèce d'un œuf. Les trois rôles se partagent la chance de leur rareté, sauf
-- pour le tout premier œuf, qui donne toujours un ramasseur, au moins Rare.
function Loot.eggOutcomes(tierKey: string, guaranteed: boolean?, first: boolean?): { Outcome }
	local roles = if first then { "collector" } else AnimalConfig.Roles
	local list: { Outcome } = {}
	for _, outcome in Loot.rarityOutcomes(tierKey, guaranteed, first) do
		for _, role in roles do
			table.insert(list, {
				key = Loot.species(role, outcome.rarity),
				rarity = outcome.rarity,
				chance = outcome.chance / #roles,
			})
		end
	end
	return list
end

-- Vrai si le prochain œuf de ce type est un œuf garanti (`opened` : œufs déjà ouverts).
function Loot.isGuaranteed(opened: number): boolean
	return (opened + 1) % LootConfig.GuaranteeEvery == 0
end

-- Nombre d'œufs de ce type à ouvrir pour obtenir le prochain œuf garanti, lui compris.
function Loot.untilGuaranteed(opened: number): number
	return LootConfig.GuaranteeEvery - opened % LootConfig.GuaranteeEvery
end

function Loot.pick(outcomes: { Outcome }, random: Random): Outcome
	local roll = random:NextNumber(0, 100)
	for _, outcome in outcomes do
		roll -= outcome.chance
		if roll < 0 then
			return outcome
		end
	end
	return outcomes[#outcomes]
end

-- Quelle graine tombe d'un arbre de cette rareté et de ce niveau : seulement les types
-- ouverts (`bestPlanet`, planète la plus loin atteinte ; tous si absent).
function Loot.dropOutcomes(treeKind: string, level: number, bestPlanet: number?): { Outcome }
	local drop = LootConfig.Drop
	local bonus = (drop.RarityBonus[treeKind] or 0) + (level - 1) / drop.LevelsPerBonus
	local list: { Outcome } = {}
	local total = 0
	for index, tier in LootConfig.Tiers do
		if not bestPlanet or bestPlanet >= tier.Planet then
			local weight = drop.Weights[tier.Key] * (1 + bonus) ^ (index - 1)
			total += weight
			table.insert(list, { key = tier.Key, rarity = "", chance = weight })
		end
	end
	for _, outcome in list do
		outcome.chance = outcome.chance / total * 100
	end
	return list
end

-- Chance affichée : assez de décimales pour les règles Roblox (au moins quatre après le
-- premier chiffre non nul), sans zéros inutiles.
function Loot.formatChance(chance: number, decimalComma: boolean?): string
	local decimals = if chance >= 1 then 4 else 4 - math.floor(math.log10(chance))
	local text = string.format(`%.{decimals}f`, chance)
	if string.find(text, ".", 1, true) then
		text = (string.gsub((string.gsub(text, "0+$", "")), "%.$", ""))
	end
	if decimalComma then
		text = (string.gsub(text, "%.", ","))
	end
	return text
end

return Loot
