--!strict
-- Le panneau d'une structure d'œufs ou de graines, au-dessus d'elle quand on s'en approche :
-- nom et prix, une case par rareté avec sa chance, la garantie (œufs), puis trois boutons :
-- Acheter 1 (E), x5 (R) et Auto (œufs) ou Max (graines) (T). Un « ? » ouvre toutes les chances.
-- Les boutons se touchent ou se cliquent ; les touches passent par les invites de StandView.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local Loot = require(Shared.Game.Loot)
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Parent.UI.Kit)

export type Content = {
	title: string,
	odds: { Loot.Outcome },
	info: string,
	locked: boolean,
	-- Le troisième bouton demande un pass que le joueur n'a pas : cadenas, et la boutique au clic.
	passLocked: boolean,
}

export type Actions = {
	one: () -> (),
	batch: () -> (),
	third: () -> (), -- Auto (œufs) ou Max (graines)
	odds: () -> (),
}

export type StandPanel = {
	set: (self: StandPanel, content: Content) -> (),
	setVisible: (self: StandPanel, visible: boolean) -> (),
	-- Œufs : l'ouverture automatique tourne (le bouton devient « Arrêter »).
	setAuto: (self: StandPanel, running: boolean) -> (),
}

local StandPanel = {}

local WIDTH = 344
local HEIGHT = 212
local CELL_WIDTH = 58
local MAX_CELLS = #LootConfig.Rarities
local DARK = Color3.fromRGB(35, 30, 55)

local function fit(label: TextLabel, maxSize: number)
	label.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxSize
	constraint.Parent = label
end

-- « épique » → « Épique » (les accents ne passent pas par string.upper).
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À" }
local function capitalize(text: string): string
	local after = utf8.offset(text, 2) or #text + 1
	local first = string.sub(text, 1, after - 1)
	return (ACCENTS[first] or string.upper(first)) .. string.sub(text, after)
end

-- Chance courte pour une case : 73,3 % ; 3,5 % ; 0,05 % (le « ? » donne les chances exactes).
local function shortPercent(chance: number): string
	local decimals = if chance >= 1 then 1 else math.max(1, 1 - math.floor(math.log10(chance)))
	local text = string.format(`%.{decimals}f`, chance)
	text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	local french = Locale.language == "fr"
	if french then
		text = string.gsub(text, "%.", ",")
	end
	return text .. (if french then " %" else "%")
end

local function outline(label: TextLabel)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Thickness = 2
	stroke.Color = DARK
	stroke.Parent = label
end

function StandPanel.new(adornee: BasePart, kind: string, actions: Actions): StandPanel
	local board = Instance.new("BillboardGui")
	board.Name = "StandPanel"
	board.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	-- Le bas du panneau est posé sur le comptoir (l'enseigne est 8 studs plus haut) : il reste
	-- bas à l'écran, quitte à cacher l'œuf ou la graine.
	board.SizeOffset = Vector2.new(0, 0.5)
	board.StudsOffsetWorldSpace = Vector3.new(0, -8, 0)
	board.AlwaysOnTop = true
	board.Active = true
	board.LightInfluence = 0
	board.MaxDistance = 80
	board.ResetOnSpawn = false
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	board.Enabled = false
	board.Adornee = adornee

	local frame = Kit.frame(board, UDim2.fromScale(1, 1), UDim2.new())
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Color = Color3.new(1, 1, 1)
	border.Transparency = 0.5
	border.Thickness = 2
	border.Parent = frame

	local title = Kit.label(frame, UDim2.new(1, -60, 0, 30), UDim2.fromOffset(14, 8), 22)
	title.TextXAlignment = Enum.TextXAlignment.Left
	fit(title, 22)

	local more = Kit.button(frame, UDim2.fromOffset(30, 30), UDim2.new(1, -40, 0, 8), Kit.Colors.PanelLight, actions.odds)
	more.Text = "?"
	more.TextSize = 20

	-- La grille des raretés, centrée.
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, -16, 0, 66)
	grid.Position = UDim2.fromOffset(8, 44)
	grid.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	type Cell = { frame: Frame, name: TextLabel, chance: TextLabel }
	local cells: { Cell } = {}
	for index = 1, MAX_CELLS do
		local cell = Instance.new("Frame")
		cell.LayoutOrder = index
		cell.Size = UDim2.fromOffset(CELL_WIDTH, 66)
		cell.BorderSizePixel = 0
		cell.Visible = false
		cell.Parent = grid
		Kit.corner(cell, 10)
		local name = Kit.label(cell, UDim2.new(1, -6, 0, 22), UDim2.fromOffset(3, 4), 14)
		fit(name, 14)
		outline(name)
		local chance = Kit.label(cell, UDim2.new(1, -6, 0, 32), UDim2.fromOffset(3, 28), 20)
		fit(chance, 20)
		outline(chance)
		cells[index] = { frame = cell, name = name, chance = chance }
	end

	local info = Kit.label(frame, UDim2.new(1, -24, 0, 22), UDim2.fromOffset(12, 116), 16)
	info.TextColor3 = Kit.Colors.Soft
	fit(info, 16)

	-- Les trois boutons, chacun avec sa touche dans le coin (au clavier seulement).
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -16, 0, 60)
	row.Position = UDim2.fromOffset(8, 144)
	row.Parent = frame
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = row

	local hints: { TextLabel } = {}
	local function button(order: number, key: string, text: string, color: Color3, onClick: () -> ()): TextButton
		local b = Kit.button(row, UDim2.fromOffset(100, 54), UDim2.new(), color, onClick)
		b.LayoutOrder = order
		b.Text = text
		b.TextSize = 20
		local hint = Kit.label(b, UDim2.fromOffset(18, 18), UDim2.fromOffset(4, 3), 13)
		hint.Text = key
		hint.TextColor3 = Kit.Colors.Text
		hint.BackgroundColor3 = DARK
		hint.BackgroundTransparency = 0.35
		Kit.corner(hint, 5)
		table.insert(hints, hint)
		return b
	end

	local colors = { Kit.Colors.Green, Kit.Colors.Blue, Kit.Colors.Orange }
	local thirdKey = if kind == "egg" then "stand.auto" else "button.buyMax"
	local buttons = {
		button(1, "E", Locale.text("stand.buyOne"), colors[1], actions.one),
		button(2, "R", Locale.text("stand.batch", { n = LootConfig.Batch }), colors[2], actions.batch),
		button(3, "T", Locale.text(thirdKey), colors[3], actions.third),
	}

	local function refreshHints()
		local keyboard = UserInputService.KeyboardEnabled
		for _, hint in hints do
			hint.Visible = keyboard
		end
	end
	refreshHints()
	UserInputService.LastInputTypeChanged:Connect(refreshHints)

	board.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local locked = false
	local running = false
	local passLocked = false

	-- Le texte du troisième bouton : Auto, Arrêter ou Max, avec un cadenas sans le pass.
	local function thirdText()
		local key = if running and kind == "egg" then "stand.autoStop" else thirdKey
		buttons[3].Text = (if passLocked then "🔒 " else "") .. Locale.text(key)
	end

	local function paintButtons()
		for index, b in buttons do
			b.BackgroundColor3 = if locked then Kit.Colors.Grey else colors[index]
			b.AutoButtonColor = not locked
		end
		if running and not locked then
			buttons[3].BackgroundColor3 = Kit.Colors.Red
		elseif passLocked and not locked then
			buttons[3].BackgroundColor3 = Kit.Colors.Stardust
		end
	end

	return {
		set = function(_, content: Content)
			title.Text = content.title
			info.Text = content.info
			for index, cell in cells do
				local outcome = content.odds[index]
				cell.frame.Visible = outcome ~= nil
				if outcome then
					cell.frame.BackgroundColor3 = LootConfig.RarityColors[outcome.rarity] or Kit.Colors.Grey
					cell.name.Text = capitalize(Locale.text(`rarity.{outcome.rarity}`))
					cell.chance.Text = shortPercent(outcome.chance)
				end
			end
			locked = content.locked
			passLocked = content.passLocked
			thirdText()
			paintButtons()
		end,

		setVisible = function(_, visible: boolean)
			board.Enabled = visible
		end,

		setAuto = function(_, on: boolean)
			running = on
			thirdText()
			paintButtons()
		end,
	}
end

return StandPanel
