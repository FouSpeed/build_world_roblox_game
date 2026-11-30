--!strict
-- Les améliorations des planètes : niveaux, prix, effets et achat. Utilisé par le serveur (qui
-- décide) et par l'interface.

local CoreConfig = require(script.Parent.Parent.Config.CoreConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(script.Parent.Parent.Config.PlanetUpgradeConfig)
local PlayerData = require(script.Parent.PlayerData)

local PlanetUpgrades = {}

function PlanetUpgrades.get(key: string): PlanetUpgradeConfig.Upgrade?
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		if upgrade.Key == key then
			return upgrade
		end
	end
	return nil
end

function PlanetUpgrades.level(data: PlayerData.Data, key: string): number
	return data.upgrades[key] or 0
end

-- Prix du niveau suivant, dans la ressource de l'amélioration ; nil au niveau maximal ou pour
-- une amélioration inconnue.
function PlanetUpgrades.price(data: PlayerData.Data, key: string): number?
	local upgrade = PlanetUpgrades.get(key)
	local level = PlanetUpgrades.level(data, key)
	if not upgrade or (not upgrade.Endless and level >= PlanetUpgradeConfig.MaxLevel) then
		return nil
	end
	local growth = if upgrade.Endless
		then PlanetUpgradeConfig.EndlessPriceGrowth
		else PlanetUpgradeConfig.PriceGrowth
	return math.floor(PlanetUpgradeConfig.Price * growth ^ level + 0.5)
end

-- Les bonus achetés pour un effet, additionnés (0,15 = 15 %). `resource` : pour l'effet
-- "resource", la ressource produite.
function PlanetUpgrades.bonus(data: PlayerData.Data, effect: string, resource: string?): number
	local total = 0
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		if upgrade.Effect == effect and (effect ~= "resource" or upgrade.Resource == resource) then
			total += PlanetUpgrades.level(data, upgrade.Key) * upgrade.PerLevel
		end
	end
	return total
end

-- 1 + ces bonus : ce par quoi multiplier ce qu'ils renforcent.
function PlanetUpgrades.factor(data: PlayerData.Data, effect: string, resource: string?): number
	return 1 + PlanetUpgrades.bonus(data, effect, resource)
end

-- Une ressource est connue du joueur dès qu'il a terminé une planète qui la produit (les Éclats
-- de noyau : dès un niveau de la planète 11 rempli).
function PlanetUpgrades.unlocked(data: PlayerData.Data, resource: string): boolean
	if resource == CoreConfig.Resource then
		return data.coreBest > 0
	end
	for _, past in data.history do
		if PlanetCatalog.get(past.planet).Resource == resource then
			return true
		end
	end
	return false
end

return PlanetUpgrades
