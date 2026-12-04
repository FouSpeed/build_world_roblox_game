--!strict
-- Ce que le joueur voit selon son avancement : chaque système apparaît quand il devient utile,
-- pour ne pas tout montrer d'un coup à un débutant. Ce n'est que de l'affichage : les règles du
-- jeu (prix, achats) restent vérifiées par le serveur.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(script.Parent.Parent.Config.PlanetUpgradeConfig)
local Economy = require(script.Parent.Economy)
local PlanetUpgrades = require(script.Parent.PlanetUpgrades)
local PlayerData = require(script.Parent.PlayerData)

type Data = PlayerData.Data

local Unlocks = {}

-- A déjà décollé au moins une fois (gardé au rebirth).
local function tookOff(data: Data): boolean
	return data.bestPlanet >= 2 or data.reborn > 0
end

-- Le marchand des planètes (Poussière d'étoile) : au premier décollage.
function Unlocks.planetShop(data: Data): boolean
	return tookOff(data)
end

-- La carte qui présente la Poussière d'étoile : à l'arrivée du tout premier décollage.
function Unlocks.stardustCard(data: Data): boolean
	return data.reborn == 0 and data.planet == 2 and next(data.upgrades) == nil
end

-- Le guidage vers le marchand des planètes : de quoi payer une première amélioration, et aucune
-- encore achetée.
function Unlocks.stardustGuide(data: Data): boolean
	if next(data.upgrades) ~= nil then
		return false
	end
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		local price = PlanetUpgrades.price(data, upgrade.Key)
		if price and data.stardust >= price and PlanetUpgrades.unlocked(data, upgrade.Family) then
			return true
		end
	end
	return false
end

-- L'observatoire (planètes terminées, reliques) : au premier décollage.
function Unlocks.observatory(data: Data): boolean
	return tookOff(data)
end

-- L'arbre de rebirth : en arrivant sur Nexus, là où le rebirth devient possible.
function Unlocks.altar(data: Data): boolean
	return data.reborn > 0 or PlanetCatalog.coreLevel(data.bestPlanet) ~= nil
end

-- La carte qui présente le rebirth : à l'arrivée au premier niveau de Nexus, jamais rené.
function Unlocks.rebirthCard(data: Data): boolean
	return data.reborn == 0 and PlanetCatalog.coreLevel(data.planet) == 1
end

-- Les compétences : au premier niveau gagné, quand il y a un point à dépenser.
function Unlocks.skills(data: Data): boolean
	return Economy.level(data.xp) >= 2 or next(data.skills) ~= nil
end

-- Les boutons 🎁 (cadeau du jour) et 📖 (carnet) se voient dès le début ; leurs annonces (carte du
-- cadeau, nouvelle trouvaille) attendent la fin du tutoriel pour ne pas le gêner.
function Unlocks.announcements(data: Data): boolean
	return data.tutorial >= 6 or tookOff(data)
end

-- Les animaux : au premier œuf ouvert.
function Unlocks.animals(data: Data): boolean
	return data.eggsTotal > 0 or next(data.animals) ~= nil
end

return Unlocks
