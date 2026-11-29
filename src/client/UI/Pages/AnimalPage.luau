--!strict
-- « Mes animaux » : choisir ceux qui travaillent et fusionner les identiques.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local LootConfig = require(Shared.Config.LootConfig)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlayerData = require(Shared.Game.PlayerData)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

type Row = Window.Row

local AnimalPage = {}

local function describe(key: string): (string, Color3, string)
	local species = PlayerData.parseAnimal(key)
	local role, rarity = Loot.parseSpecies(species)
	local detail = Locale.text("animals.detail", {
		role = Locale.text(`role.{role}`),
		rarity = Locale.text(`rarity.{rarity}`),
		-- Actions par minute : plus parlant qu'une fraction par seconde.
		n = Locale.decimal(Economy.animalPower(ClientState.data, key) * Economy.speed(ClientState.data) * 60),
	})
	return Locale.animalName(key), LootConfig.RarityColors[rarity :: string], detail
end

function AnimalPage.page(): Window.Page
	local data = ClientState.data
	local places = Store.maxActive(data)
	local rows: { Row } = {
		{ title = Locale.text("animals.active", { n = math.min(#data.active, places), max = places }) },
	}
	local working: { [string]: number } = {}
	for index, key in data.active do
		working[key] = (working[key] or 0) + 1
		local name, color, detail = describe(key)
		if index > places then
			detail = Locale.text("animals.paused")
		end
		table.insert(rows, {
			key = `actif{index}`,
			title = name,
			accent = color,
			detail = detail,
			buttons = {
				{
					text = Locale.text("button.unequip"),
					color = Kit.Colors.Blue,
					run = function()
						ClientState.send("unequip", index)
					end,
				},
			},
		})
	end

	local keys = {}
	for key, count in data.animals do
		if count > 0 then
			table.insert(keys, key)
		end
	end
	-- Les plus rares d'abord, puis les plus étoilés.
	table.sort(keys, function(a, b)
		local speciesA, starsA = PlayerData.parseAnimal(a)
		local speciesB, starsB = PlayerData.parseAnimal(b)
		local _, rarityA = Loot.parseSpecies(speciesA)
		local _, rarityB = Loot.parseSpecies(speciesB)
		local rankA, rankB = Loot.rank(rarityA or ""), Loot.rank(rarityB or "")
		if rankA ~= rankB then
			return rankA > rankB
		end
		if speciesA ~= speciesB then
			return speciesA < speciesB
		end
		return starsA > starsB
	end)

	if #keys == 0 then
		table.insert(rows, {
			title = "",
			detail = Locale.text(if ClientState.restricted then "animals.emptyDirect" else "animals.empty"),
		})
		return { title = Locale.text("animals.title"), rows = rows }
	end

	table.insert(rows, { title = Locale.text("animals.owned") })
	for _, key in keys do
		local count = data.animals[key]
		local _, stars = PlayerData.parseAnimal(key)
		local name, color, detail = describe(key)
		local buttons: { Window.Button } = {}
		if (working[key] or 0) < count then
			local free = #data.active < places
			table.insert(buttons, {
				text = Locale.text("button.equip"),
				color = if free then Kit.Colors.Green else Kit.Colors.Grey,
				run = function()
					ClientState.send("equip", key)
				end,
			})
		end
		if stars < AnimalConfig.MaxStars and count >= AnimalConfig.FusionCount then
			table.insert(buttons, {
				text = Locale.text("button.fuse"),
				color = Kit.Colors.Orange,
				run = function()
					ClientState.send("fuse", key)
				end,
			})
		end
		table.insert(rows, {
			key = key,
			title = `{name} × {count}`,
			accent = color,
			detail = detail,
			buttons = if #buttons > 0 then buttons else nil,
		})
	end
	return { title = Locale.text("animals.title"), rows = rows }
end

return AnimalPage
