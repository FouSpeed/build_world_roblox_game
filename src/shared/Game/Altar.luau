--!strict
-- L'autel du rebirth : niveaux, prix et effets de ce que les points de rebirth achètent, et
-- le niveau de Nexus à remplir pour le prochain rebirth. Utilisé par le serveur et l'interface.

local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)
local PlayerData = require(script.Parent.PlayerData)

local Altar = {}

function Altar.get(key: string): RebirthConfig.AltarUpgrade?
	for _, upgrade in RebirthConfig.Altar do
		if upgrade.Key == key then
			return upgrade
		end
	end
	return nil
end

function Altar.level(data: PlayerData.Data, key: string): number
	return data.altar[key] or 0
end

-- Points du niveau suivant ; nil au niveau maximal ou pour une clé inconnue.
function Altar.price(data: PlayerData.Data, key: string): number?
	local upgrade = Altar.get(key)
	local level = Altar.level(data, key)
	if not upgrade or (upgrade.MaxLevel and level >= upgrade.MaxLevel) then
		return nil
	end
	return upgrade.Price + upgrade.PriceStep * level
end

-- Ce que l'autel ajoute pour un effet (places, ou 0,1 = 10 % de vitesse).
function Altar.bonus(data: PlayerData.Data, effect: string): number
	local total = 0
	for _, upgrade in RebirthConfig.Altar do
		if upgrade.Effect == effect then
			total += Altar.level(data, upgrade.Key) * upgrade.PerLevel
		end
	end
	return total
end

-- Le niveau de Nexus à remplir pour le rebirth numéro `n` (1, 5, 10, 15…).
function Altar.requirement(n: number): number
	if n <= 1 then
		return RebirthConfig.FirstLevel
	end
	return RebirthConfig.LevelsPerRebirth * (n - 1)
end

return Altar
