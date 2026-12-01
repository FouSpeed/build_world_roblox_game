--!strict
-- La boutique du marchand : machines et sac, graines, œufs (ou achat direct d'animaux pour
-- les joueurs sans tirage au sort), et les chances de chaque tirage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

type Row = Window.Row

-- Tirage dont on montre les chances : un œuf ou une graine.
export type Odds = { egg: boolean, tier: string }

local ShopPage = {}

local function priceButton(price: number?, action: () -> ()): Window.Button
	if not price then
		return { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end }
	end
	local affordable = ClientState.data.coins >= price
	return {
		text = Locale.text("price", { n = Locale.number(price) }),
		color = if affordable then Kit.Colors.Green else Kit.Colors.Grey,
		run = action,
	}
end

-- Le prix (un achat) et « Max » (autant que les pièces le permettent) ; « Maximum » grisé
-- quand tout est acheté.
local function buyButtons(price: number?, action: string, arg: any?): { Window.Button }
	if not price then
		return { { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end } }
	end
	local color = if ClientState.data.coins >= price then Kit.Colors.Green else Kit.Colors.Grey
	return {
		{
			text = Locale.text("price", { n = Locale.number(price) }),
			color = color,
			run = function()
				ClientState.send(action, arg)
			end,
		},
		{
			text = Locale.text("button.buyMax"),
			color = color,
			run = function()
				ClientState.send("buyMax", action, arg)
			end,
		},
	}
end

local function planetKey(): string
	return PlanetCatalog.get(ClientState.data.planet).Key
end

local function rarityName(rarity: string): string
	return Locale.text(`rarity.{rarity}`)
end

local function summary(outcomes: { Loot.Outcome }): string
	local parts = {}
	for _, outcome in outcomes do
		table.insert(parts, `{rarityName(outcome.rarity)} {Locale.percent(outcome.chance)}`)
	end
	return table.concat(parts, " · ")
end

-- « 🍂 x/s → 🧱 y/s » pour une machine de ce niveau, sur la planète en cours.
local function rateText(kind: string, level: number): string
	local leaves = Economy.machineRate(kind, level)
	return Locale.text("machine.rate", {
		leaves = Locale.decimal(leaves),
		blocks = Locale.decimal(leaves / PlanetCatalog.get(ClientState.data.planet).LeavesPerBlock),
	})
end

local function machines(): { Row }
	local data = ClientState.data
	local rows: { Row } = {}

	local capacity = Economy.bagCapacity(data)
	local bagPrice = Economy.bagPrice(data)
	table.insert(rows, {
		title = Locale.text("shop.bag"),
		detail = if bagPrice
			then Locale.text("shop.bag.desc", {
				now = capacity,
				next = Economy.bagCapacityAt(data, data.bagLevel + 1),
			})
			else Locale.text("shop.bag.max", { now = capacity }),
		buttons = buyButtons(bagPrice, "upgradeBag"),
	})

	if #GameConfig.ShopOrder > 0 then
		table.insert(rows, { title = Locale.text("shop.section.buy") })
	end
	for _, kind in GameConfig.ShopOrder do
		table.insert(rows, {
			title = Locale.machineName(kind, planetKey()),
			detail = Locale.text(`machine.{kind}.desc`)
				.. "  "
				.. Locale.text("shop.owned", { n = Economy.owned(data, kind), max = GameConfig.Machines[kind].MaxOwned }),
			buttons = {
				priceButton(Economy.machinePrice(data, kind), function()
					ClientState.send("buy", kind)
				end),
			},
		})
	end

	table.insert(rows, { title = Locale.text("shop.section.upgrade") })
	for _, machine in data.machines do
		local id = machine.id
		table.insert(rows, {
			key = tostring(id),
			title = Locale.text("shop.upgrade", {
				name = Locale.machineName(machine.kind, planetKey()),
				level = machine.level,
			}),
			-- Ce qu'il transforme maintenant, puis au niveau suivant (sans les bonus).
			detail = Locale.text(`machine.{machine.kind}.desc`) .. "\n" .. rateText(machine.kind, machine.level) .. (if Economy.upgradePrice(
					machine.kind,
					machine.level
				)
				then "  ⇒  " .. rateText(machine.kind, machine.level + 1)
				else ""),
			tall = true,
			buttons = buyButtons(Economy.upgradePrice(machine.kind, machine.level), "upgradeMachine", id),
		})
	end
	return rows
end

local function seedCount(seed: string): number
	local data = ClientState.data
	return data.seeds[seed] or 0
end

-- Type d'œuf ou de graine pas encore ouvert : sa planète n'a jamais été atteinte.
local function lockedButton(planet: number): Window.Button
	return { text = Locale.text("stand.locked", { n = planet }), color = Kit.Colors.Grey, run = function() end }
end

-- Planète la plus loin atteinte : elle ouvre les œufs et les graines (gardée au rebirth).
local function bestPlanet(): number
	return ClientState.data.bestPlanet or 1
end

-- Achat direct d'une rareté : seulement si un tirage ouvert peut la donner.
local function directButtons(price: number?, action: string, arg: any?): { Window.Button }
	if price then
		return buyButtons(price, action, arg)
	end
	local first = LootConfig.Tiers[#LootConfig.Tiers].Planet
	for _, tier in LootConfig.Tiers do
		local rarity = if action == "buyAnimal" then select(2, Loot.parseSpecies(arg)) else arg
		if rarity and tier.Odds[rarity] then
			first = math.min(first, tier.Planet)
		end
	end
	return { lockedButton(first) }
end

local function detailsButton(show: () -> ()): Window.Button
	return { text = Locale.text("button.details"), color = Kit.Colors.Blue, run = show }
end

local function seeds(showOdds: (Odds) -> ()): { Row }
	local rows: { Row } = {
		{ title = Locale.text("shop.seeds.note") },
	}
	local function owned(seed: string): string
		return Locale.text("shop.seeds.owned", { n = seedCount(seed) })
	end
	if ClientState.restricted then
		for _, rarity in LootConfig.Rarities do
			table.insert(rows, {
				title = Locale.text(`seed.{rarity}`),
				accent = LootConfig.RarityColors[rarity],
				detail = Locale.text("shop.seeds.direct", { rarity = rarityName(rarity) }) .. "\n" .. owned(rarity),
				buttons = directButtons(Economy.directSeedPrice(rarity, bestPlanet()), "buySeed", rarity),
			})
		end
		return rows
	end
	for _, tier in LootConfig.Tiers do
		local locked = not Loot.unlocked(tier.Key, bestPlanet())
		table.insert(rows, {
			title = `{Locale.text(`seed.{tier.Key}`)} · {owned(tier.Key)}`,
			detail = summary(Loot.rarityOutcomes(tier.Key)),
			tall = true,
			buttons = {
				if locked
					then lockedButton(tier.Planet)
					else priceButton(tier.SeedPrice, function()
						ClientState.send("buySeed", tier.Key)
					end),
				detailsButton(function()
					showOdds({ egg = false, tier = tier.Key })
				end),
			},
		})
	end
	return rows
end

local function eggs(showOdds: (Odds) -> ()): { Row }
	local data = ClientState.data
	local rows: { Row } = {}
	if data.eggsTotal == 0 then
		table.insert(rows, { title = Locale.text("shop.eggs.first") })
	end
	for _, tier in LootConfig.Tiers do
		local opened = data.eggs[tier.Key] or 0
		local guaranteed = Loot.isGuaranteed(opened)
		local guarantee = if guaranteed
			then Locale.text("shop.eggs.guaranteeNext", { rarity = rarityName(tier.Guarantee) })
			else Locale.text("shop.eggs.guarantee", {
				rarity = rarityName(tier.Guarantee),
				n = Loot.untilGuaranteed(opened),
			})
		table.insert(rows, {
			title = Locale.text(`egg.{tier.Key}`),
			-- Les chances du prochain œuf, avec la garantie.
			detail = summary(Loot.rarityOutcomes(tier.Key, guaranteed, data.eggsTotal == 0)) .. "\n" .. guarantee,
			tall = true,
			buttons = {
				if not Loot.unlocked(tier.Key, bestPlanet())
					then lockedButton(tier.Planet)
					else priceButton(tier.EggPrice, function()
						ClientState.send("buyEgg", tier.Key)
					end),
				detailsButton(function()
					showOdds({ egg = true, tier = tier.Key })
				end),
			},
		})
	end
	return rows
end

local function directAnimals(): { Row }
	local rows: { Row } = { { title = Locale.text("shop.animals.note") } }
	for _, rarity in LootConfig.Rarities do
		for _, role in AnimalConfig.Roles do
			local species = Loot.species(role, rarity)
			table.insert(rows, {
				title = `{Locale.animalName(species)} · {rarityName(rarity)}`,
				accent = LootConfig.RarityColors[rarity],
				detail = `{Locale.text(`role.{role}`)} · {Locale.text(`role.{role}.desc`)}`,
				buttons = directButtons(Economy.directAnimalPrice(rarity, bestPlanet()), "buyAnimal", species),
			})
		end
	end
	return rows
end

function ShopPage.page(tab: string, showOdds: (Odds) -> ()): Window.Page
	local rows = if tab == "seeds"
		then seeds(showOdds)
		elseif tab == "eggs" then (if ClientState.restricted then directAnimals() else eggs(showOdds))
		else machines()
	-- Le marchand ne vend plus que le composteur et le sac ; les œufs et les graines se vendent
	-- sur leurs structures de l'île (ces pages servent aux joueurs qui choisissent leur rareté).
	local title = if tab == "seeds"
		then Locale.text("shop.tab.seeds")
		elseif tab == "eggs" then Locale.text(if ClientState.restricted then "shop.tab.animals" else "shop.tab.eggs")
		else Locale.text("shop.title")
	return { title = title, rows = rows }
end

-- Toutes les issues d'un tirage et leurs chances, avant l'achat.
function ShopPage.odds(odds: Odds, back: () -> ()): Window.Page
	local tier = assert(Loot.tier(odds.tier), "type inconnu")
	local name = Locale.text(if odds.egg then `egg.{tier.Key}` else `seed.{tier.Key}`)
	local rows: { Row } = {
		{
			title = name,
			detail = "",
			buttons = { { text = Locale.text("button.back"), color = Kit.Colors.Grey, run = back } },
		},
	}
	local function heading(text: string)
		table.insert(rows, { title = text })
	end
	local function outcomes(list: { Loot.Outcome }, animals: boolean)
		for _, outcome in list do
			local label = if animals
				then `{Locale.animalName(outcome.key)} · {rarityName(outcome.rarity)}`
				else Locale.text(`tree.{outcome.rarity}`)
			table.insert(rows, {
				key = outcome.key,
				title = label,
				accent = LootConfig.RarityColors[outcome.rarity],
				value = Locale.percent(outcome.chance),
			})
		end
	end

	if odds.egg then
		local data = ClientState.data
		local opened = data.eggs[tier.Key] or 0
		local guaranteed = Loot.isGuaranteed(opened)
		local first = data.eggsTotal == 0
		heading(Locale.text(
			if first then "odds.nextFirst" elseif guaranteed then "odds.nextGuaranteed" else "odds.next"
		))
		outcomes(Loot.eggOutcomes(tier.Key, guaranteed, first), true)
		if first or guaranteed then
			heading(Locale.text("odds.usual"))
			outcomes(Loot.eggOutcomes(tier.Key), true)
		end
		if not guaranteed then
			heading(Locale.text("odds.guaranteed", { rarity = rarityName(tier.Guarantee) }))
			outcomes(Loot.eggOutcomes(tier.Key, true), true)
		end
	else
		heading(Locale.text("odds.seed"))
		outcomes(Loot.rarityOutcomes(tier.Key), false)
	end
	table.insert(rows, { title = "", detail = Locale.text("odds.rounded") })

	return { title = Locale.text("odds.title", { name = name }), rows = rows }
end

return ShopPage
