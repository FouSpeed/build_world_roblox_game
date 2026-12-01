--!strict
-- « Marchand des planètes » : les améliorations permanentes payées en Poussière d'étoile, un
-- onglet par famille de planètes terminée. Le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local PlanetShopPage = {}

-- `tab` : la famille montrée (un onglet par famille ouverte) ; nil : la première.
function PlanetShopPage.page(tab: string?): Window.Page
	local data = ClientState.data
	local balance = data.stardust
	local rows: { Window.Row } = {}
	local tabs: { Window.Tab } = {}
	local shown: string? = nil
	for _, family in PlanetCatalog.Families do
		if PlanetUpgrades.unlocked(data, family) then
			table.insert(tabs, { key = family, text = Locale.text(`family.{family}`) })
			if not shown or family == tab then
				shown = family
			end
		end
	end
	-- En tête, ce que le joueur possède.
	if shown then
		table.insert(rows, {
			title = Locale.text("planetShop.balance", { n = Locale.number(balance) }),
		})
	end

	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		if upgrade.Family ~= shown then
			continue
		end
		local key = upgrade.Key
		local level = PlanetUpgrades.level(data, key)
		local price = PlanetUpgrades.price(data, key)
		local buttons: { Window.Button }
		if price then
			local color = if balance >= price then Kit.Colors.Green else Kit.Colors.Grey
			buttons = {
				{
					text = Locale.text("price.stardust", { n = Locale.number(price) }),
					color = color,
					run = function()
						ClientState.send("buyUpgrade", key)
					end,
				},
				{
					text = Locale.text("button.buyMax"),
					color = color,
					run = function()
						ClientState.send("buyMax", "buyUpgrade", key)
					end,
				},
			}
		else
			buttons = { { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end } }
		end
		local now = Locale.text("planetShop.now", { n = math.floor(level * upgrade.PerLevel * 100 + 0.5) })
		local progress = if upgrade.Endless
			then Locale.text("planetShop.level", { n = level })
			else `{level}/{PlanetUpgradeConfig.MaxLevel}`
		table.insert(rows, {
			key = key,
			title = `{Locale.text(`upgrade.{key}`)} · {progress}`,
			detail = `{Locale.text(`upgrade.{key}.desc`)}\n{now}`,
			buttons = buttons,
		})
	end

	table.insert(rows, {
		title = "",
		detail = Locale.text(if shown then "planetShop.forever" else "planetShop.empty"),
	})
	return { title = Locale.text("planetShop.title"), tabs = tabs, tab = shown, rows = rows }
end

return PlanetShopPage
