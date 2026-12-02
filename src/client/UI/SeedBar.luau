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
	-- Graines plantées une par une (planète pleine) : « Planter tout » devient « Arrêter ».
	setRunning: (self: SeedBar, running: boolean) -> (),
}

local SeedBar = {}

local BUTTON_WIDTH = 112
local BAR_WIDTH = 560
local ARROW_WIDTH = 32
local GAP = 6
local PAD = 4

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
	-- Graines, plantables partout : tirages (Simple à Stellaire) ou raretés choisies.
	local seeds: { Entry } = {}
	for seed, count in data.seeds do
		if count > 0 then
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

	-- Au-dessus des boutons du bas (planter, annuler) et de la barre des bonus, entre le
	-- joystick et le saut.
	-- « Planter tout » reste fixe à gauche ; les cases défilent à côté, avec des flèches quand
	-- elles ne tiennent pas toutes (une liste centrée qui déborde cacherait ses premières cases).
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(BAR_WIDTH, 74)
	bar.Position = UDim2.new(0.5, 0, 1, -124)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.Parent = root
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	barLayout.Padding = UDim.new(0, GAP)
	barLayout.SortOrder = Enum.SortOrder.LayoutOrder
	barLayout.Parent = bar

	local all = Kit.button(bar, UDim2.fromOffset(BUTTON_WIDTH, 62), UDim2.new(), Kit.Colors.Orange, plantAll)
	all.LayoutOrder = 0
	all.Text = Locale.text("button.plantAll")
	all.TextSize = 19

	local list = Instance.new("ScrollingFrame")
	list.LayoutOrder = 2
	list.Size = UDim2.fromOffset(0, 74)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.X
	list.Parent = bar
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	-- Marge pour que la bordure des cases ne soit pas coupée par le bord.
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, PAD)
	padding.PaddingRight = UDim.new(0, PAD)
	padding.PaddingTop = UDim.new(0, PAD)
	padding.Parent = list

	local windowWidth = 0
	local contentWidth = 0

	local function maxScroll(): number
		return math.max(0, contentWidth - windowWidth)
	end

	local function scrollTo(x: number)
		list.CanvasPosition = Vector2.new(math.clamp(x, 0, maxScroll()), 0)
	end

	local function arrow(text: string, order: number, direction: number): TextButton
		local button = Kit.button(bar, UDim2.fromOffset(ARROW_WIDTH, 62), UDim2.new(), Kit.Colors.Panel, function()
			-- Une page à la fois, en gardant une case de repère.
			scrollTo(list.CanvasPosition.X + direction * math.max(BUTTON_WIDTH, windowWidth - BUTTON_WIDTH))
		end)
		button.LayoutOrder = order
		button.Text = text
		button.TextSize = 22
		button.Visible = false
		return button
	end
	local left = arrow("◀", 1, -1)
	local right = arrow("▶", 3, 1)

	-- Les flèches s'éteignent au bout de la liste.
	local function refreshArrows()
		local x = list.CanvasPosition.X
		left.TextTransparency = if x > 1 then 0 else 0.7
		right.TextTransparency = if x < maxScroll() - 1 then 0 else 0.7
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(refreshArrows)

	local buttons: { TextButton } = {}
	local current: { Entry } = {}
	local signature = ""
	local hasEntries = false
	local shown = false

	local function refreshVisible()
		bar.Visible = shown and hasEntries
	end

	-- Largeur de la zone des cases, flèches ou non selon ce qui déborde.
	local function resizeList(count: number, selectedIndex: number?)
		contentWidth = count * BUTTON_WIDTH + math.max(0, count - 1) * GAP + 2 * PAD
		local room = BAR_WIDTH - BUTTON_WIDTH - GAP
		local overflow = contentWidth > room
		if overflow then
			room -= 2 * (ARROW_WIDTH + GAP)
		end
		windowWidth = math.min(contentWidth, room)
		list.Size = UDim2.fromOffset(windowWidth, 74)
		left.Visible = overflow
		right.Visible = overflow
		if selectedIndex then
			-- La case choisie reste en vue.
			local start = PAD + (selectedIndex - 1) * (BUTTON_WIDTH + GAP)
			local x = list.CanvasPosition.X
			if start < x or start + BUTTON_WIDTH > x + windowWidth then
				scrollTo(start - PAD)
			end
		end
		scrollTo(list.CanvasPosition.X)
		refreshArrows()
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
			local selectedIndex: number? = nil
			for index, entry in entries do
				if entry.key == selected then
					selectedIndex = index
				end
				local button = buttons[index]
				if not button then
					local position = index
					button = Kit.button(list,UDim2.fromOffset(BUTTON_WIDTH, 62), UDim2.new(), Kit.Colors.Green, function()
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
			resizeList(#entries, selectedIndex)
			refreshVisible()
		end,

		setVisible = function(_, visible: boolean)
			shown = visible
			refreshVisible()
		end,
		setRunning = function(_, running: boolean)
			all.Text = Locale.text(if running then "button.stopExtra" else "button.plantAll")
			all.BackgroundColor3 = if running then Kit.Colors.Red else Kit.Colors.Orange
		end,
	}
end

return SeedBar
