--!strict
-- Les achats Robux dans la partie : effets des pass et du boost, et ce qu'ajoute un produit.
--
-- `data.passes` dit quels pass le joueur possède : le serveur le redemande à Roblox à chaque
-- connexion et après un achat. La valeur gardée ne sert que si Roblox ne répond pas.

local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local StoreConfig = require(script.Parent.Parent.Config.StoreConfig)
local RebirthTree = require(script.Parent.RebirthTree)
local Loot = require(script.Parent.Loot)
local PlayerData = require(script.Parent.PlayerData)

local Store = {}

function Store.item(key: string): StoreConfig.Item?
	for _, item in StoreConfig.Items do
		if item.Key == key then
			return item
		end
	end
	return nil
end

-- L'article qui porte cet identifiant Roblox. Les identifiants non remplis ne désignent rien.
function Store.itemById(id: number, pass: boolean): StoreConfig.Item?
	for _, item in StoreConfig.Items do
		if item.Id > 0 and item.Id == id and item.Pass == pass then
			return item
		end
	end
	return nil
end

function Store.owns(data: PlayerData.Data, pass: string): boolean
	return data.passes[pass] == true
end

function Store.boosted(data: PlayerData.Data): boolean
	return data.boost > 0
end

-- Par quoi le boost multiplie feuilles, pièces, vitesses et ressources.
function Store.boostFactor(data: PlayerData.Data): number
	return if Store.boosted(data) then StoreConfig.Boost.Factor else 1
end

-- Pièces des créatures (seule source de pièces) doublées par le pass « pièces ×2 » (le boost
-- est compté à part).
function Store.coinFactor(data: PlayerData.Data): number
	return if Store.owns(data, "coins") then StoreConfig.CoinFactor else 1
end

-- Animaux au travail au plus.
function Store.maxActive(data: PlayerData.Data): number
	return AnimalConfig.MaxActive
		+ (if Store.owns(data, "animals") then StoreConfig.ExtraAnimals else 0)
		+ RebirthTree.bonus(data, "animals") -- les places prises dans l'arbre de rebirth
end

-- Rayon dans lequel le joueur ramasse feuilles et sacs de ressource.
function Store.pickupReach(data: PlayerData.Data): number
	return GameConfig.Reach.Pickup * (if Store.owns(data, "pickup") then StoreConfig.ReachFactor else 1)
end

-- Durée d'absence comptée au plus, production et niveaux des arbres.
function Store.offlineSeconds(data: PlayerData.Data): number
	return if Store.owns(data, "offline") then StoreConfig.OfflineSeconds else GameConfig.Offline.MaxSeconds
end

-- Vrai si « Max » peut répéter cet achat pour ce joueur (les graines demandent leur pass).
function Store.canMax(data: PlayerData.Data, action: string): boolean
	local pass = StoreConfig.MaxPasses[action]
	return pass == nil or Store.owns(data, pass)
end

-- Vrai si cet article est montré à ce joueur dans la boutique.
function Store.offered(restricted: boolean, key: string): boolean
	return not (restricted and StoreConfig.Random[key])
end

-- Les arbres que peut donner la graine du vide et leurs chances.
function Store.voidOutcomes(): { Loot.Outcome }
	local list: { Loot.Outcome } = {}
	for _, odds in StoreConfig.VoidSeed.Odds do
		table.insert(list, { key = odds.kind, rarity = odds.kind, chance = odds.chance })
	end
	return list
end

-- Vrai si cet article peut être proposé à ce joueur. `restricted` : concerné par les règles
-- Roblox sur l'aléatoire, qui retirent de la boutique les articles tirés au hasard.
function Store.canBuy(data: PlayerData.Data, restricted: boolean, key: string): boolean
	local item = Store.item(key)
	if not item or not Store.offered(restricted, key) then
		return false
	end
	return not (item.Pass and Store.owns(data, key))
end

-- Nombre de tirages de la taille d'une créature sur l'île de ce joueur (la plus grosse gagne).
function Store.sizeRolls(data: PlayerData.Data): number
	return if Store.owns(data, "bigCreatures") then StoreConfig.BigCreatures.Rolls else 1
end

-- Nouvelle fin de la pluie dorée (temps du serveur) après un achat à l'instant `now` : la
-- durée s'ajoute à ce qui reste.
function Store.extendRain(ends: number, now: number): number
	return math.max(ends, now) + StoreConfig.GoldRain.Seconds
end

-- Ajoute à la partie ce qu'un produit apporte. Faux si ce n'est pas un produit connu.
function Store.grant(data: PlayerData.Data, key: string): boolean
	if key == "boost" then
		data.boost += StoreConfig.Boost.Seconds
	elseif key == "goldRain" then
		data.goldRains += 1 -- lancée pour le serveur dès que la partie est ouverte
	elseif key == "voidSeed" then
		data.voidSeeds += 1
	else
		return false
	end
	return true
end

return Store
