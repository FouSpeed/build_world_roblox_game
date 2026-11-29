--!strict
-- Les prix de la boutique, lus chez Roblox depuis l'appareil du joueur : ils peuvent changer
-- d'un pays à l'autre.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoreConfig = require(Shared.Config.StoreConfig)

-- `robux` : le prix ; faux quand l'article n'est pas en vente ; nil tant qu'on l'ignore.
local prices: { [string]: number | boolean } = {}
local asking: { [string]: boolean } = {}

local StorePrices = {}

function StorePrices.get(key: string): (number | boolean)?
	return prices[key]
end

-- Boutique d'essai de Studio : achats simulés, aux prix prévus.
function StorePrices.testing(): boolean
	return ReplicatedStorage:GetAttribute("StoreTest") == true
end

-- Demande les prix manquants ; `changed` est appelé à chaque réponse.
function StorePrices.fetch(changed: () -> ())
	for _, item in StoreConfig.Items do
		local key = item.Key
		if item.Id <= 0 or prices[key] ~= nil or asking[key] then
			continue
		end
		asking[key] = true
		task.spawn(function()
			local kind = if item.Pass then Enum.InfoType.GamePass else Enum.InfoType.Product
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(item.Id, kind)
			end)
			asking[key] = nil
			if not ok then
				warn(`Prix indisponible ({key}) : {info}`)
				return
			end
			local data = info :: any
			if type(data.PriceInRobux) == "number" and (not item.Pass or data.IsForSale ~= false) then
				prices[key] = data.PriceInRobux
			else
				prices[key] = false
			end
			changed()
		end)
	end
end

return StorePrices
