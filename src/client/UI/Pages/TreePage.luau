--!strict
-- « Mes arbres » : planter ses graines et ses arbres rangés, en enlever.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local StoreConfig = require(Shared.Config.StoreConfig)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlayerData = require(Shared.Game.PlayerData)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

type Row = Window.Row

export type Actions = {
	plantSeed: (seed: string) -> (),
	plantTree: (id: number, kind: string) -> (),
	removeTrees: () -> (),
}

local TreePage = {}

-- Les graines tirées au sort puis les graines d'une rareté choisie.
local function seedKinds(): { string }
	local list = {}
	for _, tier in LootConfig.Tiers do
		table.insert(list, tier.Key)
	end
	for _, rarity in LootConfig.Rarities do
		table.insert(list, rarity)
	end
	return list
end

function TreePage.page(actions: Actions): Window.Page
	local data = ClientState.data
	-- La planète où l'on plante : celle visitée, sinon celle en cours.
	local planet, trees = ClientState.plot()
	local limit = Economy.treeLimit(data)
	local room = #trees < limit

	local function plantButton(run: () -> ()): Window.Button
		return {
			text = Locale.text("button.plant"),
			color = if room then Kit.Colors.Green else Kit.Colors.Grey,
			run = if room then run else function() end,
		}
	end
	-- Une graine se plante même sans place : l'arbre tiré peut remplacer le plus faible.
	local function seedButton(run: () -> ()): Window.Button
		return {
			text = Locale.text("button.plant"),
			color = if room then Kit.Colors.Green else Kit.Colors.Orange,
			run = run,
		}
	end

	local rows: { Row } = { { title = Locale.text("trees.planted", { n = #trees, max = limit }) } }
	if #trees > 0 then
		table.insert(rows, {
			title = Locale.text("trees.remove"),
			detail = Locale.text("trees.remove.desc"),
			buttons = { { text = Locale.text("button.choose"), color = Kit.Colors.Blue, run = actions.removeTrees } },
		})
	end

	table.insert(rows, { title = Locale.text("trees.seeds") })
	if not room then
		table.insert(rows, { key = "full", title = "", detail = Locale.text("trees.full") })
	end
	local seeds = 0
	-- La graine du vide se plante sur toutes les planètes.
	if data.voidSeeds > 0 then
		seeds += 1
		local blocked = ClientState.restricted
		local odds = {}
		for _, outcome in Store.voidOutcomes() do
			table.insert(odds, `{Locale.text(`rarity.{outcome.rarity}`)} {Locale.percent(outcome.chance)}`)
		end
		table.insert(rows, {
			key = StoreConfig.VoidSeed.Key,
			title = `{Locale.text("seed.void")} × {data.voidSeeds}`,
			accent = LootConfig.RarityColors.unique,
			detail = if blocked then Locale.text("trees.void.blocked") else table.concat(odds, " · "),
			tall = true,
			buttons = {
				if blocked
					then { text = Locale.text("button.plant"), color = Kit.Colors.Grey, run = function() end }
					else seedButton(function()
						actions.plantSeed(StoreConfig.VoidSeed.Key)
					end),
			},
		})
	end
	for _, seed in seedKinds() do
		local count = data.seeds[seed] or 0
		if count > 0 then
			seeds += 1
			local fixed = Loot.rank(seed) > 0
			table.insert(rows, {
				key = seed,
				title = `{Locale.text(`seed.{seed}`)} × {count}`,
				accent = if fixed then LootConfig.RarityColors[seed] else nil,
				detail = if fixed
					then Locale.text("shop.seeds.direct", { rarity = Locale.text(`rarity.{seed}`) })
					else Locale.text("trees.seed.random"),
				buttons = {
					seedButton(function()
						actions.plantSeed(seed)
					end),
				},
			})
		end
	end
	if seeds == 0 then
		local key = if ClientState.visit then "trees.noSeeds.visit" else "trees.noSeeds"
		table.insert(rows, { title = "", detail = Locale.text(key) })
	end

	local stored, elsewhere = {}, 0
	for _, tree in data.storedTrees do
		-- L'arbre unique se replante sur toutes les planètes.
		if PlayerData.sameHome(tree.planet, planet) or tree.kind == "unique" then
			table.insert(stored, tree)
		else
			elsewhere += 1
		end
	end
	if #stored > 0 then
		table.insert(rows, { title = Locale.text("trees.stored") })
		-- Les plus rares d'abord : l'arbre unique, puis du céleste au basique.
		local function order(kind: string): number
			return if kind == "unique" then #LootConfig.Rarities + 1 else Loot.rank(kind)
		end
		table.sort(stored, function(a, b)
			local first, second = order(a.kind), order(b.kind)
			if first ~= second then
				return first > second
			end
			if a.growth ~= b.growth then
				return a.growth > b.growth
			end
			return a.id < b.id
		end)
		for _, tree in stored do
			local level = Economy.treeLevel(tree.growth)
			local detail
			if ClientState.visit then
				-- Sur une planète terminée, un arbre apporte de la Poussière d'étoile.
				local planted = { id = tree.id, tile = 0, kind = tree.kind, birth = -tree.growth }
				detail = Locale.text("trees.stored.desc.resource", {
					level = level,
					n = Locale.decimal(Economy.resourceRate(data, planet, { planted }, 0) * 60),
				})
			else
				detail = Locale.text("trees.stored.desc", {
					level = level,
					n = Locale.decimal(Economy.leafRate(tree.kind, level) * Economy.leafSpeed(data)),
				})
				detail ..= " · " .. Locale.text("tree.deposit", { n = math.floor(GameConfig.Tree.Kinds[tree.kind].DepositBonus * 100 + 0.5) })
			end
			table.insert(rows, {
				key = tostring(tree.id),
				title = Locale.text(`tree.{tree.kind}`),
				accent = LootConfig.RarityColors[tree.kind],
				detail = detail,
				buttons = {
					plantButton(function()
						actions.plantTree(tree.id, tree.kind)
					end),
				},
			})
		end
	end

	if elsewhere > 0 then
		table.insert(rows, {
			title = "",
			detail = Locale.text("trees.elsewhere", { trees = elsewhere }),
		})
	end

	return { title = Locale.text("trees.title"), rows = rows }
end

return TreePage
