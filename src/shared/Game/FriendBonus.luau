--!strict
-- Le bonus d'amis (phase 8) : +10 % de vitesse et de pièces par ami Roblox présent sur le même
-- serveur, 3 amis au plus. Le nombre d'amis n'est pas sauvegardé : il est gardé ici, à côté de la
-- partie, et vaut 0 tant que le serveur ne l'a pas compté. Il ne compte pas hors ligne.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)

local FriendBonus = {}

-- Partie → amis présents. Clés faibles : une partie oubliée part avec son compte.
local counts: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

function FriendBonus.set(data: any, count: number)
	counts[data] = if count > 0 then count else nil
end

function FriendBonus.count(data: any): number
	return counts[data] or 0
end

-- Amis qui comptent dans le bonus (le plafond appliqué).
function FriendBonus.counted(data: any): number
	return math.min(FriendBonus.count(data), GameConfig.Friends.Max)
end

-- Le bonus en pour cent (0, 10, 20 ou 30).
function FriendBonus.percent(data: any): number
	return math.round(FriendBonus.counted(data) * GameConfig.Friends.PerFriend * 100)
end

-- Par quoi le bonus multiplie la vitesse et les pièces.
function FriendBonus.factor(data: any): number
	return 1 + FriendBonus.counted(data) * GameConfig.Friends.PerFriend
end

return FriendBonus
