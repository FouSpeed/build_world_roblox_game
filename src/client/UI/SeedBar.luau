--!strict
-- La barre de graines, en bas de l'écran sur sa planète : « Planter tout », puis une case par
-- graine ou par arbre rangé. On touche une case pour choisir quoi planter, puis une case verte
-- de la planète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local StoreConfig = require(Shared.Config.StoreConfig)
local Loot = require(Shared.Game.Loot)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Kit = require(script.Parent.Kit)

-- Ce qu'on peut planter : une graine (`seed`) ou un arbre rangé (`stored`, son numéro).
export type Entry = {
	key: string,
	text: string,
	count: number,
	color: Color3,
	seed: string?,
	stored: number?,
	kind: string?, -- espèce de l'arbre rangé
}

export type SeedBar = {
	-- Montre ces cases ; `selected` : la clé de celle en cours de plantation.
	set: (self: SeedBar, entries: { Entry }, selected: string?) -> (),
	setVisible: (self: SeedBar, visible: boolean) -> (),
}

local SeedBar = {}

local BUTTON_WIDTH = 112

-- Ce que le joueur peut planter sur la planète où il se trouve, le meilleur d'abord.
function SeedBar.entries(): { Entry }
	local data = ClientState.data
	local planet = if ClientState.visit then ClientState.visit.planet else data.planet
	local list: { Entry } = {}
	-- Arbres rangés de cette planète (et arbres uniques), regroupés par espèce.
	local groups: { [string]: Entry } = {}
	for _, stored in data.storedTrees do
		if PlayerData.sameHome(stored.planet, planet) or stored.kind == "unique" then
			local group = groups[stored.kind]
			if group then
				group.count += 1
			else
				group = {
					key = `stored:{stored.kind}`,
					text = Locale.text(`tree.{stored.kind}`),
					count = 1,
					color = LootConfig.RarityColors[stored.kind] or Kit.Colors.Green,
					stored = stored.id,
					kind = stored.kind,
				}
				groups[stored.kind] = group
				table.insert(list, group)
			end
		end
	end
	table.sort(list, function(a, b)
		return Loot.rank(a.kind :: string) > Loot.rank(b.kind :: string)
	end)
	-- Graines de cette planète : tirages (Simple à Stellaire) ou raretés choisies.
	local prefix = PlayerData.seedPrefix(planet)
	local seeds: { Entry } = {}
	for key, count in data.seeds do
		if count > 0 and string.sub(key, 1, #prefix) == prefix then
			local seed = string.sub(key, #prefix + 1)
			local tier = Loot.tier(seed)
			table.insert(seeds, {
				key = `seed:{seed}`,
				text = Locale.text(`seed.{seed}`),
				count = count,
				color = if tier then Kit.Colors.Green else (LootConfig.RarityColors[seed] or Kit.Colors.Green),
				seed = seed,
			})
		end
	end
	local function quality(entry: Entry): number
		local seed = entry.seed :: string
		for index, tier in LootConfig.Tiers do
			if tier.Key == seed then
				return index
			end
		end
		return 10 + Loot.rank(seed)
	end
	table.sort(seeds, function(a, b)
		return quality(a) > quality(b)
	end)
	for _, entry in seeds do
		table.insert(list, entry)
	end
	if data.voidSeeds > 0 and not ClientState.restricted then
		table.insert(list, {
			key = "void",
			text = Locale.text("seed.void"),
			count = data.voidSeeds,
			color = Color3.fromRGB(150, 80, 230),
			seed = StoreConfig.VoidSeed.Key,
		})
	end
	return list
end

function SeedBar.new(pick: (Entry) -> (), plantAll: () -> ()): SeedBar
	local gui = Kit.screen("SeedBar", 1)
	local root = Kit.root(gui)

	-- Au-dessus des boutons du bas (planter, annuler), entre le joystick et le saut.
	local bar = Instance.new("ScrollingFrame")
	bar.Size = UDim2.fromOffset(560, 70)
	bar.Position = UDim2.new(0.5, 0, 1, -92)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.BackgroundTransparency = 1
	bar.BorderSizePixel = 0
	bar.ScrollingDirection = Enum.ScrollingDirection.X
	bar.ScrollBarThickness = 4
	bar.CanvasSize = UDim2.new()
	bar.AutomaticCanvasSize = Enum.AutomaticSize.X
	bar.Visible = false
	bar.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local all = Kit.button(bar, UDim2.fromOffset(BUTTON_WIDTH, 62), UDim2.new(), Kit.Colors.Orange, plantAll)
	all.LayoutOrder = 0
	all.Text = Locale.text("button.plantAll")
	all.TextSize = 19

	local buttons: { TextButton } = {}
	local current: { Entry } = {}
	local signature = ""
	local hasEntries = false
	local shown = false

	local function refreshVisible()
		bar.Visible = shown and hasEntries
	end

	return {
		set = function(_, entries: { Entry }, selected: string?)
			local parts = { selected or "" }
			for _, entry in entries do
				table.insert(parts, `{entry.key}={entry.count}`)
			end
			local next = table.concat(parts, ",")
			if next == signature then
				return
			end
			signature = next
			current = entries
			hasEntries = #entries > 0
			for index, entry in entries do
				local button = buttons[index]
				if not button then
					local position = index
					button = Kit.button(bar, UDim2.fromOffset(BUTTON_WIDTH, 62), UDim2.new(), Kit.Colors.Green, function()
						local chosen = current[position]
						if chosen then
							pick(chosen)
						end
					end)
					button.TextSize = 16
					buttons[index] = button
				end
				button.LayoutOrder = index
				button.Visible = true
				button.Text = `{entry.text}\n×{entry.count}`
				button.BackgroundColor3 = entry.color
				local stroke = button:FindFirstChildWhichIsA("UIStroke")
				if stroke then
					-- La case choisie est bordée de blanc.
					stroke.Transparency = if entry.key == selected then 0 else 0.6
					stroke.Thickness = if entry.key == selected then 4 else 2
				end
			end
			for index = #entries + 1, #buttons do
				buttons[index].Visible = false
			end
			refreshVisible()
		end,

		setVisible = function(_, visible: boolean)
			shown = visible
			refreshVisible()
		end,
	}
end

return SeedBar
