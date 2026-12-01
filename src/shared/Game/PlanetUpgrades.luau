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

-- Prix du niveau suivant, en Poussière d'étoile ; nil au niveau maximal ou pour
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

-- Les bonus achetés pour un effet, additionnés (0,15 = 15 %). `family` : pour l'effet
-- "resource", la famille de la planète qui produit.
function PlanetUpgrades.bonus(data: PlayerData.Data, effect: string, family: string?): number
	local total = 0
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		if upgrade.Effect == effect and (effect ~= "resource" or upgrade.Family == family) then
			total += PlanetUpgrades.level(data, upgrade.Key) * upgrade.PerLevel
		end
	end
	return total
end

-- 1 + ces bonus : ce par quoi multiplier ce qu'ils renforcent.
function PlanetUpgrades.factor(data: PlayerData.Data, effect: string, family: string?): number
	return 1 + PlanetUpgrades.bonus(data, effect, family)
end

-- Une famille s'ouvre dès que le joueur a terminé une de ses planètes (Nexus : dès un niveau de
-- la planète 11 rempli).
function PlanetUpgrades.unlocked(data: PlayerData.Data, family: string): boolean
	if family == CoreConfig.Family then
		return data.coreBest > 0
	end
	for _, past in data.history do
		if PlanetCatalog.get(past.planet).Family == family then
			return true
		end
	end
	return false
end

return PlanetUpgrades
