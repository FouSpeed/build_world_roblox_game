--!strict
-- Le Sommaire : les points expliqués au joueur, dans l'ordre de leur numéro, et ceux qui
-- restent sous cadenas tant qu'il n'y est pas (les mêmes seuils que le reste de l'interface,
-- voir Unlocks). Les textes sont dans Locale (`guide.<clé>.…`).

local PlayerData = require(script.Parent.PlayerData)
local Unlocks = require(script.Parent.Unlocks)

export type Entry = {
	key: string,
	-- Absent : ouvert dès le début.
	unlocked: ((data: PlayerData.Data) -> boolean)?,
}

local Guide = {}

Guide.entries = {
	{ key = "trees" },
	{ key = "blocks" },
	{ key = "composter" },
	{ key = "planets" },
	{ key = "eggs" },
	{ key = "creatures" },
	{ key = "skills", unlocked = Unlocks.skills },
	{ key = "relics", unlocked = Unlocks.observatory },
	{ key = "rebirth", unlocked = Unlocks.planetShop },
	{ key = "comets" },
	{ key = "events" },
	{ key = "travelers" },
	{ key = "offline", unlocked = Unlocks.animals },
	{ key = "gifts" },
	{ key = "social" },
	{ key = "auto" },
} :: { Entry }

-- Le point et son numéro ; nil si la clé n'existe pas.
function Guide.get(key: string): (Entry?, number)
	for number, entry in Guide.entries do
		if entry.key == key then
			return entry, number
		end
	end
	return nil, 0
end

function Guide.isOpen(data: PlayerData.Data, entry: Entry): boolean
	local unlocked = entry.unlocked
	return unlocked == nil or unlocked(data)
end

return Guide
