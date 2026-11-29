--!strict
-- « Marchand des planètes » : les améliorations permanentes payées avec les ressources des
-- planètes terminées. Le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local PlanetShopPage = {}

function PlanetShopPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}
	local listed: { [string]: boolean } = {}

	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		local resource = upgrade.Resource
		if not PlanetUpgrades.unlocked(data, resource) then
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
		local button: Window.Button
		if price then
			button = {
				text = Locale.text("price.resource", { n = Locale.number(price), resource = name }),
				color = if balance >= price then Kit.Colors.Green else Kit.Colors.Grey,
				run = function()
					ClientState.send("buyUpgrade", key)
				end,
			}
		else
			button = { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end }
		end
		local now = Locale.text("planetShop.now", { n = math.floor(level * upgrade.PerLevel * 100 + 0.5) })
		local progress = if upgrade.Endless
			then Locale.text("planetShop.level", { n = level })
			else `{level}/{PlanetUpgradeConfig.MaxLevel}`
		table.insert(rows, {
			key = key,
			title = `{Locale.text(`upgrade.{key}`)} · {progress}`,
			detail = `{Locale.text(`upgrade.{key}.desc`)}\n{now}`,
			buttons = { button },
		})
	end

	table.insert(rows, {
		title = "",
		detail = Locale.text(if next(listed) then "planetShop.forever" else "planetShop.empty"),
	})
	return { title = Locale.text("planetShop.title"), rows = rows }
end

return PlanetShopPage
