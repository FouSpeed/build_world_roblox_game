--!strict
-- Le panneau du ciel de la planète (phase 7) : les améliorations payées en pièces, achetées
-- sans quitter sa planète. Composteur, sac, et les trois améliorations des créatures.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local SkyShopPage = {}

local function priceButton(price: number?, action: () -> ()): Window.Button
	if not price then
		return { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end }
	end
	return {
		text = Locale.text("price", { n = Locale.number(price) }),
		color = if ClientState.data.coins >= price then Kit.Colors.Green else Kit.Colors.Grey,
		run = action,
	}
end

-- « 🍂 x/s → 🧱 y/s » pour le composteur à ce niveau, sur la planète en cours.
local function rateText(level: number): string
	local leaves = Economy.machineRate("basic", level)
	return Locale.text("machine.rate", {
		leaves = Locale.decimal(leaves),
		blocks = Locale.decimal(leaves / PlanetCatalog.get(ClientState.data.planet).LeavesPerBlock),
	})
end

function SkyShopPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}

	for _, machine in data.machines do
		if machine.kind == "basic" then
			local id = machine.id
			local price = Economy.upgradePrice("basic", machine.level)
			table.insert(rows, {
				key = "composter",
				title = Locale.text("sky.composter", { level = machine.level }),
				detail = rateText(machine.level) .. (if price then `  ⇒  {rateText(machine.level + 1)}` else ""),
				buttons = {
					priceButton(price, function()
						ClientState.send("upgradeMachine", id)
					end),
				},
			})
		end
	end

	local capacity = Economy.bagCapacity(data)
	local bagPrice = Economy.bagPrice(data)
	table.insert(rows, {
		key = "bag",
		title = Locale.text("sky.bag", { n = capacity }),
		detail = if bagPrice
			then Locale.text("sky.bag.next", { n = Economy.bagCapacityAt(data, data.bagLevel + 1) })
			else Locale.text("sky.max"),
		buttons = {
			priceButton(bagPrice, function()
				ClientState.send("upgradeBag")
			end),
		},
	})

	for _, upgrade in CreatureConfig.Upgrades do
		local key = upgrade.Key
		local level = Economy.creatureLevel(data, key)
		table.insert(rows, {
			key = key,
			title = `{Locale.text(`sky.{key}`)} · {level}/{upgrade.MaxLevel}`,
			detail = Locale.text(`sky.{key}.desc`),
			buttons = {
				priceButton(Economy.creatureUpgradePrice(data, key), function()
					ClientState.send("upgradeCreature", key)
				end),
			},
		})
	end
	return { title = Locale.text("sky.title"), rows = rows }
end

return SkyShopPage
