--!strict
-- La boutique Robux : pass, boost et graine du vide, avec ses chances avant l'achat. La graine
-- du vide n'existe pas pour les joueurs concernés par les règles Roblox sur l'aléatoire. Le
-- client ne fait que demander : le serveur ouvre la fenêtre d'achat de Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local StoreConfig = require(Shared.Config.StoreConfig)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local StorePrices = require(script.Parent.Parent.Parent.StorePrices)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

type Row = Window.Row

local StorePage = {}

local function idle() end

function StorePage.buyButton(key: string): Window.Button
	local item = Store.item(key) :: StoreConfig.Item
	if item.Pass and Store.owns(ClientState.data, key) then
		return { text = Locale.text("store.owned"), color = Kit.Colors.Grey, run = idle }
	end
	local price = StorePrices.get(key)
	local text: string
	if StorePrices.testing() then
		text = Locale.text("store.test", { n = item.Price })
	elseif item.Id <= 0 then
		return { text = Locale.text("store.soon"), color = Kit.Colors.Grey, run = idle }
	elseif price == false then
		return { text = Locale.text("store.unavailable"), color = Kit.Colors.Grey, run = idle }
	elseif type(price) == "number" then
		text = Locale.text("store.price", { n = Locale.number(price) })
	else
		-- Prix pas encore reçu : Roblox le montrera avant de confirmer.
		text = Locale.text("button.buy")
	end
	return {
		text = text,
		color = Kit.Colors.Green,
		run = function()
			ClientState.send("buyRobux", key)
		end,
	}
end

local function article(key: string, values: { [string]: any }?): Row
	return {
		key = key,
		title = Locale.text(`store.{key}.name`),
		detail = Locale.text(`store.{key}.desc`, values),
		tall = true,
		buttons = { StorePage.buyButton(key) },
	}
end

local function passes(): { Row }
	local rows: { Row } = {}
	for _, item in StoreConfig.Items do
		if item.Pass and Store.offered(ClientState.restricted, item.Key) then
			table.insert(rows, article(item.Key))
		end
	end
	return rows
end

-- Temps de boost restant, en minutes et secondes.
function StorePage.boostTime(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Secondes restantes de la pluie dorée du serveur (0 : aucune).
function StorePage.rainLeft(): number
	local ends = ReplicatedStorage:GetAttribute("GoldRainEnds")
	if type(ends) ~= "number" then
		return 0
	end
	return math.max(0, ends - workspace:GetServerTimeNow())
end

local function boost(): { Row }
	local left = ClientState.data.boost
	local rows: { Row } = {
		article("boost"),
		{
			title = "",
			detail = if left > 0
				then Locale.text("store.boost.left", { time = StorePage.boostTime(left) })
				else Locale.text("store.boost.none"),
		},
	}
	-- La pluie dorée : tirée au hasard (arc-en-ciel), donc pas pour les joueurs concernés.
	if not ClientState.restricted then
		table.insert(rows, article("goldRain"))
	end
	local rain = StorePage.rainLeft()
	if rain > 0 then
		table.insert(rows, { title = "", detail = Locale.text("store.goldRain.left", { time = StorePage.boostTime(rain) }) })
	end
	return rows
end

local function void(): { Row }
	local outcomes = Store.voidOutcomes()
	local summary = {}
	for _, outcome in outcomes do
		table.insert(summary, `{Locale.text(`rarity.{outcome.rarity}`)} {Locale.percent(outcome.chance)}`)
	end
	local rows: { Row } = {
		-- Les chances sont sur la ligne même du bouton d'achat.
		{
			key = "voidSeed",
			title = Locale.text("store.voidSeed.name"),
			detail = table.concat(summary, " · "),
			tall = true,
			buttons = { StorePage.buyButton("voidSeed") },
		},
		{ title = Locale.text("store.void.odds") },
	}
	for _, outcome in outcomes do
		table.insert(rows, {
			key = outcome.key,
			title = Locale.text(`tree.{outcome.rarity}`),
			accent = LootConfig.RarityColors[outcome.rarity],
			value = Locale.percent(outcome.chance),
		})
	end
	table.insert(rows, {
		title = Locale.text("store.void.owned", { n = ClientState.data.voidSeeds }),
		detail = Locale.text("store.voidSeed.desc"),
		tall = true,
	})
	table.insert(rows, {
		title = Locale.text("tree.unique"),
		accent = LootConfig.RarityColors.unique,
		detail = Locale.text("store.void.unique"),
		tall = true,
	})
	return rows
end

function StorePage.page(tab: string): Window.Page
	local tabs = {
		{ key = "passes", text = Locale.text("store.tab.passes") },
		{ key = "boost", text = Locale.text("store.tab.boost") },
	}
	if not ClientState.restricted then
		table.insert(tabs, { key = "void", text = Locale.text("store.tab.void") })
	elseif tab == "void" then
		tab = "passes"
	end
	local rows = if tab == "boost" then boost() elseif tab == "void" then void() else passes()
	if StorePrices.testing() then
		table.insert(rows, 1, { title = Locale.text("store.testing") })
	end
	return { title = Locale.text("store.title"), tabs = tabs, tab = tab, rows = rows }
end

return StorePage
