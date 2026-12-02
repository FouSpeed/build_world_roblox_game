--!strict
-- Les conditions des badges (voir BadgeConfig). Tout se lit dans la partie : un badge créé après
-- coup est remis aux joueurs qui remplissent déjà sa condition.

local BadgeConfig = require(script.Parent.Parent.Config.BadgeConfig)
local CollectionConfig = require(script.Parent.Parent.Config.CollectionConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local PlayerData = require(script.Parent.PlayerData)

type Data = PlayerData.Data

local BadgeRules = {}

-- Au moins une capture de cette variante (« golden », « rainbow »).
local function caughtVariant(data: Data, variant: string): boolean
	for key, count in data.creatureCatches do
		if count > 0 and string.match(key, "/(%w+)$") == variant then
			return true
		end
	end
	return false
end

local function claimedPages(data: Data): number
	local count = 0
	for _, page in CollectionConfig.Pages do
		if data.collectionClaimed[page.Key] then
			count += 1
		end
	end
	return count
end

local conditions: { [string]: (data: Data) -> boolean } = {
	welcome = function()
		return true
	end,
	takeoff = function(data)
		return data.bestPlanet >= 2 or data.reborn > 0
	end,
	golden = function(data)
		return caughtVariant(data, "golden")
	end,
	page = function(data)
		return claimedPages(data) > 0
	end,
	gifts = function(data)
		return data.daily.streak >= BadgeConfig.GiftCount
	end,
	nexus = function(data)
		return PlanetCatalog.coreLevel(data.bestPlanet) ~= nil or data.reborn > 0
	end,
	reborn = function(data)
		return data.reborn > 0
	end,
	giant = function(data)
		for _, size in data.creatureBiggest do
			if size >= BadgeConfig.GiantSize then
				return true
			end
		end
		return false
	end,
	rainbow = function(data)
		return caughtVariant(data, "rainbow")
	end,
	book = function(data)
		return claimedPages(data) == #CollectionConfig.Pages
	end,
}

-- Vrai si la partie remplit la condition de ce badge.
function BadgeRules.earned(data: Data, key: string): boolean
	local condition = conditions[key]
	return condition ~= nil and condition(data)
end

-- Les badges mérités, pas encore remis, qui ont un identifiant Roblox.
function BadgeRules.due(data: Data): { BadgeConfig.Badge }
	local list = {}
	for _, badge in BadgeConfig.Badges do
		if badge.Id > 0 and not data.badges[badge.Key] and BadgeRules.earned(data, badge.Key) then
			table.insert(list, badge)
		end
	end
	return list
end

return BadgeRules
