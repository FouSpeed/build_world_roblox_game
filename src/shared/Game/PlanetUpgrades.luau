--!strict
-- Les améliorations des planètes : niveaux, prix, effets et achat. Utilisé par le serveur (qui
-- décide) et par l'interface.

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

-- Prix du niveau suivant, dans la ressource de l'amélioration ; nil au niveau maximal.
function PlanetUpgrades.price(data: PlayerData.Data, key: string): number?
	local level = PlanetUpgrades.level(data, key)
	if level >= PlanetUpgradeConfig.MaxLevel then
		return nil
	end
	return math.floor(PlanetUpgradeConfig.Price * PlanetUpgradeConfig.PriceGrowth ^ level + 0.5)
end

-- 1 + les bonus achetés pour un effet. `resource` : pour l'effet "resource", la ressource
-- produite.
function PlanetUpgrades.factor(data: PlayerData.Data, effect: string, resource: string?): number
	local total = 1
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		if upgrade.Effect == effect and (effect ~= "resource" or upgrade.Resource == resource) then
			total += PlanetUpgrades.level(data, upgrade.Key) * upgrade.PerLevel
		end
	end
	return total
end

-- Une ressource est connue du joueur dès qu'il a terminé une planète qui la produit.
function PlanetUpgrades.unlocked(data: PlayerData.Data, resource: string): boolean
	for _, past in data.history do
		if PlanetCatalog.Planets[past.planet].Resource == resource then
			return true
		end
	end
	return false
end

return PlanetUpgrades
