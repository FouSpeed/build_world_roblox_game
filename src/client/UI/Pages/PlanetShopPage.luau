--!strict
-- « Marchand des planètes » : les améliorations permanentes payées avec les ressources des
-- planètes terminées. Le serveur vérifie et décide.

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

-- `tab` : la ressource montrée (un onglet par ressource connue) ; nil : la première.
function PlanetShopPage.page(tab: string?): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}
	local listed: { [string]: boolean } = {}
	local tabs: { Window.Tab } = {}
	local shown: string? = nil
	for _, resource in PlanetCatalog.Resources do
		if PlanetUpgrades.unlocked(data, resource) then
			table.insert(tabs, { key = resource, text = Locale.text(`resource.{resource}`) })
			if not shown or resource == tab then
				shown = resource
			end
		end
	end

	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		local resource = upgrade.Resource
		if resource ~= shown then
			continue
		end
		local name = Locale.text(`resource.{resource}`)
		local balance = data.resources[resource] or 0
		-- Un intertitre par ressource, avec ce que le joueur en possède.
		if not listed[resource] then
			listed[resource] = true
			table.insert(rows, {
				title = Locale.text("planetShop.balance", { resource = name, n = Locale.number(balance) }),
			})
		end

		local key = upgrade.Key
		local level = PlanetUpgrades.level(data, key)
		local price = PlanetUpgrades.price(data, key)
		local buttons: { Window.Button }
		if price then
			local color = if balance >= price then Kit.Colors.Green else Kit.Colors.Grey
			buttons = {
				{
					text = Locale.text("price.resource", { n = Locale.number(price), resource = name }),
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
		detail = Locale.text(if next(listed) then "planetShop.forever" else "planetShop.empty"),
	})
	return { title = Locale.text("planetShop.title"), tabs = tabs, tab = shown, rows = rows }
end

return PlanetShopPage
