--!strict
-- Visites entre joueurs : qui peut entrer chez qui, et où se retrouve le visiteur. Un
-- visiteur ne fait que regarder (voir PlayerSession, côté serveur).

local Guests = {}

-- Les réglages, dans l'ordre du menu : tout le monde, amis ou personne.
Guests.Settings = { "everyone", "friends", "nobody" }
Guests.Default = "everyone"

function Guests.isSetting(value: any): boolean
	return table.find(Guests.Settings, value) ~= nil
end

-- Vrai si un visiteur peut entrer. Un réglage inconnu ne laisse entrer personne.
function Guests.allows(setting: string, friend: boolean): boolean
	return setting == "everyone" or (setting == "friends" and friend)
end

-- Le visiteur suit le propriétaire : son observatoire s'il s'y trouve, sinon la planète qu'il
-- montre (celle qu'il visite, sinon celle en cours).
function Guests.place(ownerZone: string): string
	return if ownerZone == "observatory" then "observatory" else "planet"
end

-- Les portes ouvertes à un joueur, un caractère par emplacement ("1" : il peut entrer).
function Guests.doors(open: { [number]: boolean }, slots: number): string
	local characters = {}
	for slot = 1, slots do
		characters[slot] = if open[slot] then "1" else "0"
	end
	return table.concat(characters)
end

function Guests.isOpen(doors: any, slot: number): boolean
	return type(doors) == "string" and string.sub(doors, slot, slot) == "1"
end

return Guests
