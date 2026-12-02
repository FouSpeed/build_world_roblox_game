--!strict
-- Le cadeau du jour et la série de connexions (voir DailyConfig). `now` est une date en secondes
-- (os.time sur le serveur, l'heure du serveur sur le client) : le serveur décide, le client ne
-- fait qu'afficher.

local DailyConfig = require(script.Parent.Parent.Config.DailyConfig)
local Economy = require(script.Parent.Economy)
local PlayerData = require(script.Parent.PlayerData)

type Data = PlayerData.Data

-- Ce que le joueur vient de recevoir.
export type Given = { streak: number, coins: number, boost: number }

local Daily = {}

-- Le numéro du jour (UTC) de cette date.
function Daily.today(now: number): number
	return now // DailyConfig.DaySeconds
end

-- Vrai si le cadeau du jour n'a pas encore été pris.
function Daily.available(data: Data, now: number): boolean
	return Daily.today(now) > data.daily.day
end

-- La série telle qu'on la montre : 0 si elle est cassée (aucun cadeau hier ni aujourd'hui).
function Daily.streak(data: Data, now: number): number
	if data.daily.day >= Daily.today(now) - 1 then
		return data.daily.streak
	end
	return 0
end

-- Le jour de la série du cadeau d'aujourd'hui : celui à prendre, ou celui déjà pris.
function Daily.current(data: Data, now: number): number
	local today = Daily.today(now)
	local day = data.daily.day
	if day >= today then
		return math.max(1, data.daily.streak)
	elseif day == today - 1 then
		return data.daily.streak + 1
	end
	return 1
end

-- La place (1 à 7) d'un jour de la série dans le tour des cadeaux.
function Daily.index(streak: number): number
	return (math.max(1, streak) - 1) % #DailyConfig.Gifts + 1
end

function Daily.gift(streak: number): DailyConfig.Gift
	return DailyConfig.Gifts[Daily.index(streak)]
end

-- Les pièces d'un cadeau pour ce joueur, sur sa planète en cours.
function Daily.coins(data: Data, gift: DailyConfig.Gift): number
	return (gift.Coins or 0) * Economy.creatureValue(data)
end

-- Donne le cadeau du jour ; nil s'il est déjà pris.
function Daily.claim(data: Data, now: number): Given?
	if not Daily.available(data, now) then
		return nil
	end
	local streak = Daily.current(data, now)
	local gift = Daily.gift(streak)
	local coins = Daily.coins(data, gift)
	local boost = gift.Boost or 0
	data.coins += coins
	data.boost += boost
	data.daily = { day = Daily.today(now), streak = streak }
	return { streak = streak, coins = coins, boost = boost }
end

return Daily
