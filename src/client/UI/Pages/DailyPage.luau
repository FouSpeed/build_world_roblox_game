--!strict
-- Le menu « Cadeau du jour » (bouton 🎁) : la série, puis les 7 cadeaux du tour, avec celui
-- d'aujourd'hui à prendre. Le serveur vérifie la date ; l'heure montrée est celle du serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyConfig = require(Shared.Config.DailyConfig)
local Daily = require(Shared.Game.Daily)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local DailyPage = {}

-- L'heure du serveur, la même pour tous : le jour change à minuit UTC.
function DailyPage.now(): number
	return math.floor(workspace:GetServerTimeNow())
end

-- Ce que contient un cadeau, pour ce joueur : « 💰 1 200 pièces + ⚡ Boost ×2 pendant 30 min ».
function DailyPage.describe(gift: DailyConfig.Gift): string
	local parts = {}
	if gift.Coins then
		local coins = Daily.coins(ClientState.data, gift)
		table.insert(parts, Locale.text("daily.coins", { n = Locale.number(coins) }))
	end
	if gift.Boost then
		table.insert(parts, Locale.text("daily.boost", { time = Locale.duration(gift.Boost) }))
	end
	return table.concat(parts, " + ")
end

function DailyPage.page(claim: () -> ()): Window.Page
	local data = ClientState.data
	local now = DailyPage.now()
	local ready = Daily.available(data, now)
	local streak = Daily.streak(data, now)
	-- La place du cadeau d'aujourd'hui dans le tour (à prendre, ou déjà pris).
	local today = Daily.index(Daily.current(data, now))
	local rows: { Window.Row } = {}

	table.insert(rows, {
		key = "streak",
		title = if streak > 1
			then Locale.text("daily.streak", { n = streak })
			elseif streak == 1 then Locale.text("daily.streakOne")
			else Locale.text("daily.streakNone"),
		accent = Kit.Colors.Coins,
	})
	for day, gift in DailyConfig.Gifts do
		local row: Window.Row = {
			key = `day{day}`,
			title = Locale.text("daily.day", { n = day }),
			detail = DailyPage.describe(gift),
		}
		if day < today or (day == today and not ready) then
			row.value = "✅"
			row.accent = Kit.Colors.Soft
		elseif day == today then
			row.accent = Kit.Colors.Coins
			row.buttons = { { text = Locale.text("daily.take"), color = Kit.Colors.Green, run = claim } }
		elseif day == today + 1 and not ready then
			row.value = Locale.text("daily.tomorrow")
		else
			row.value = "🔒"
		end
		table.insert(rows, row)
	end
	local last = today == #DailyConfig.Gifts and not ready
	table.insert(rows, {
		key = "rule",
		title = "",
		detail = Locale.text(if last then "daily.newRound" else "daily.rule"),
	})
	return { title = Locale.text("daily.title"), rows = rows }
end

return DailyPage
