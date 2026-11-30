--!strict
-- Un grand panneau dans le jeu (phase 7) : il affiche une page (titre, onglets, lignes avec de
-- gros boutons, comme la fenêtre des menus) directement sur la face d'une pièce. On touche ses
-- boutons sans rien ouvrir : panneaux du lobby (marchand des planètes, autel du rebirth) et
-- panneau des améliorations posé près du portail de chaque planète.

local Players = game:GetService("Players")

local Kit = require(script.Parent.Parent.UI.Kit)
local Window = require(script.Parent.Parent.UI.Window)

export type BoardView = {
	show: (self: BoardView, page: Window.Page) -> (),
	setVisible: (self: BoardView, visible: boolean) -> (),
	destroy: (self: BoardView) -> (),
}

local BoardView = {}

local PIXELS_PER_STUD = 55
local TITLE = 64
local TABS = 54
local ROW = 80
local TALL = 104

-- Le texte complet d'une page : elle n'est redessinée que s'il change.
local function signature(page: Window.Page): string
	local parts = { page.title, page.tab or "" }
	for _, tab in page.tabs or {} do
		table.insert(parts, tab.key)
	end
	for _, row in page.rows do
		table.insert(parts, `{row.title}|{row.detail or ""}|{row.value or ""}`)
		for _, button in row.buttons or {} do
			table.insert(parts, `{button.text}|{button.color:ToHex()}`)
		end
	end
	return table.concat(parts, "\n")
end

-- `part` : la pièce dont la face avant porte le panneau ; `selectTab` : un onglet touché.
-- `pixelsPerStud` : finesse du texte (plus grand : plus de lignes sur un petit panneau).
function BoardView.new(
	part: BasePart,
	selectTab: ((key: string) -> ())?,
	transparency: number?,
	pixelsPerStud: number?
): BoardView
	local gui = Instance.new("SurfaceGui")
	gui.Name = `Board{part.Name}`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = part
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Kit.Colors.Panel
	background.BackgroundTransparency = transparency or 0.05
	background.BorderSizePixel = 0
	background.Parent = gui
	Kit.corner(background, 24)

	local content: Frame? = nil
	local shown = ""
	-- Les actions des boutons de la page affichée, relues à chaque appui.
	local actions: { [string]: () -> () } = {}

	local function draw(page: Window.Page)
		if content then
			content:Destroy()
		end
		table.clear(actions)
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -32, 1, -24)
		frame.Position = UDim2.fromOffset(16, 12)
		frame.BackgroundTransparency = 1
		frame.Parent = background
		content = frame
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame

		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end

		local title = Kit.label(frame, UDim2.new(1, 0, 0, TITLE), UDim2.new(), 46)
		title.Text = page.title
		title.TextColor3 = Kit.Colors.Coins
		title.LayoutOrder = nextOrder()

		if page.tabs and #page.tabs > 1 then
			local tabs = Instance.new("Frame")
			tabs.Size = UDim2.new(1, 0, 0, TABS)
			tabs.BackgroundTransparency = 1
			tabs.LayoutOrder = nextOrder()
			tabs.Parent = frame
			local row = Instance.new("UIListLayout")
			row.FillDirection = Enum.FillDirection.Horizontal
			row.HorizontalAlignment = Enum.HorizontalAlignment.Center
			row.Padding = UDim.new(0, 8)
			row.Parent = tabs
			local width = math.min(220, (frame.AbsoluteSize.X > 0 and frame.AbsoluteSize.X or 900) / #page.tabs - 8)
			for _, tab in page.tabs do
				local key = tab.key
				local button = Kit.button(
					tabs,
					UDim2.fromOffset(width, TABS),
					UDim2.new(),
					if key == page.tab then Kit.Colors.Blue else Kit.Colors.PanelLight,
					function()
						if selectTab then
							selectTab(key)
						end
					end
				)
				button.Text = tab.text
				button.TextSize = 22
			end
		end

		for index, entry in page.rows do
			local height = if entry.tall then TALL else ROW
			local line = Instance.new("Frame")
			line.Size = UDim2.new(1, 0, 0, height)
			line.BackgroundColor3 = Kit.Colors.PanelLight
			line.BackgroundTransparency = if entry.buttons then 0.2 else 1
			line.BorderSizePixel = 0
			line.LayoutOrder = nextOrder()
			line.Parent = frame
			Kit.corner(line, 14)
			local buttons = entry.buttons or {}
			local textWidth = if #buttons > 0 then -250 else -20
			local name = Kit.label(line, UDim2.new(1, textWidth, 0, 36), UDim2.fromOffset(14, 6), 30)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Text = entry.title
			name.TextColor3 = entry.accent or Kit.Colors.Text
			if entry.detail and entry.detail ~= "" then
				local detail = Kit.label(line, UDim2.new(1, textWidth, 1, -44), UDim2.fromOffset(14, 40), 22)
				detail.TextXAlignment = Enum.TextXAlignment.Left
				detail.TextYAlignment = Enum.TextYAlignment.Top
				detail.TextColor3 = Kit.Colors.Soft
				detail.Text = entry.detail
			end
			for position, button in buttons do
				local key = `{index}:{position}`
				actions[key] = button.run
				local made = Kit.button(
					line,
					UDim2.fromOffset(230, (height - 12) / #buttons - 4),
					UDim2.new(1, -240, 0, 6 + (position - 1) * ((height - 12) / #buttons)),
					button.color,
					function()
						local run = actions[key]
						if run then
							run()
						end
					end
				)
				made.Text = button.text
				made.TextSize = 24
			end
		end
	end

	return {
		show = function(_, page: Window.Page)
			local next = signature(page)
			if next ~= shown then
				shown = next
				draw(page)
			end
		end,
		setVisible = function(_, visible: boolean)
			gui.Enabled = visible
		end,
		destroy = function(_)
			gui:Destroy()
		end,
	}
end

return BoardView
