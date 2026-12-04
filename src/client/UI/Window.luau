--!strict
-- La fenêtre des menus : un titre, des onglets et une liste de lignes avec de gros boutons.
-- Une page est décrite par des données ; la liste n'est reconstruite que si elle change.
-- Une ligne peut aussi être une grille de cases avec image (l'Index).

local Card = require(script.Parent.Card)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

export type Button = { text: string, color: Color3, run: () -> () }

-- Une case de la grille : un dessin de la planche (`Icons.drawing`), en silhouette noire tant
-- qu'il n'est pas trouvé, son nom et deux ou trois lignes dessous.
export type Tile = {
	cell: number,
	title: string,
	detail: string,
	hidden: boolean,
	border: Color3,
}

local WIDTH, HEIGHT = 580, 430
local TILE_COLUMNS = 3
local TILE_SIZE = Vector2.new(175, 184)
local TILE_GAP = 8
local PLATE = Color3.fromRGB(142, 132, 194) -- assez clair pour que la silhouette noire se voie

-- Une ligne sans détail, valeur ni bouton est un intertitre.
export type Row = {
	key: string?, -- distingue deux lignes au texte identique
	title: string,
	detail: string?,
	value: string?, -- à droite, par exemple une chance
	accent: Color3?, -- couleur du titre
	buttons: { Button }?, -- deux au plus
	tall: boolean?, -- détail sur deux ou trois lignes
	text: string?, -- un paragraphe à la hauteur qu'il lui faut (le titre est ignoré)
	schema: { Card.Step }?, -- trois images reliées par des flèches (le titre est ignoré)
	tiles: { Tile }?, -- une grille de cases (le titre est ignoré)
	custom: Custom?, -- un dessin libre (le titre est ignoré)
}

-- `state` : tout ce que le dessin montre ; il n'est refait que si ce texte change.
export type Custom = { height: number, state: string, draw: (frame: Frame) -> () }

export type Tab = { key: string, text: string }

export type Page = {
	title: string,
	tabs: { Tab }?,
	tab: string?,
	rows: { Row },
	height: number?, -- fenêtre plus haute que d'habitude
}

export type Window = {
	-- `top` : revient en haut de la liste (nouvelle page).
	show: (self: Window, page: Page, top: boolean?) -> (),
	confirm: (self: Window, title: string, body: string, yes: string, later: string, run: () -> ()) -> (),
	hide: (self: Window) -> (),
}

local Window = {}

function Window.new(closed: () -> (), selectTab: (key: string) -> ()): Window
	local gui = Kit.screen("Panels", 3)
	local root = Kit.root(gui)

	local window = Kit.frame(root, UDim2.fromOffset(WIDTH, HEIGHT), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	window.BackgroundTransparency = 0.02
	window.Active = true
	window.Visible = false
	local title = Kit.label(window, UDim2.new(1, -90, 0, 52), UDim2.fromOffset(20, 6), 28)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local closeButton = Kit.button(window, UDim2.fromOffset(52, 48), UDim2.new(1, -62, 0, 8), Kit.Colors.Red, closed)
	closeButton.Text = "X"

	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, -24, 0, 44)
	tabBar.Position = UDim2.fromOffset(12, 62)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = window
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local question = Kit.frame(window, UDim2.new(1, -32, 1, -80), UDim2.fromOffset(16, 66))
	question.BackgroundColor3 = Kit.Colors.PanelLight
	question.Visible = false
	local body = Kit.label(question, UDim2.new(1, -32, 1, -100), UDim2.fromOffset(16, 10), 22)
	local answer: (() -> ())? = nil
	local yes = Kit.button(question, UDim2.new(0.5, -20, 0, 68), UDim2.new(0, 14, 1, -82), Kit.Colors.Green, function()
		if answer then
			answer()
		end
		closed()
	end)
	local later = Kit.button(question, UDim2.new(0.5, -20, 0, 68), UDim2.new(0.5, 6, 1, -82), Kit.Colors.Grey, closed)

	local signature = ""
	-- Les boutons appellent l'action de la dernière page, même sans reconstruction.
	local runs: { [string]: () -> () } = {}

	local function describe(page: Page): string
		local parts = { page.title, page.tab or "" }
		for _, tab in page.tabs or {} do
			table.insert(parts, tab.text)
		end
		for _, row in page.rows do
			table.insert(parts, `{row.key or ""}~{row.title}~{row.detail or "-"}~{row.value or "-"}~{row.text or "-"}`)
			if row.custom then
				table.insert(parts, row.custom.state)
			end
			for _, tile in row.tiles or {} do
				table.insert(parts, `{tile.cell}{tile.title}{tile.detail}{tile.hidden}`)
			end
			for _, step in row.schema or {} do
				table.insert(parts, step.text)
			end
			for _, button in row.buttons or {} do
				table.insert(parts, `{button.text}{button.color:ToHex()}`)
			end
		end
		return table.concat(parts, "|")
	end

	local function clear(container: Instance)
		for _, child in container:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	local function addTabs(page: Page)
		clear(tabBar)
		local tabs = page.tabs or {}
		for index, tab in tabs do
			local color = if tab.key == page.tab then Kit.Colors.Orange else Kit.Colors.PanelLight
			local button = Kit.button(tabBar, UDim2.new(1 / #tabs, -8, 1, 0), UDim2.new(), color, function()
				selectTab(tab.key)
			end)
			button.LayoutOrder = index
			button.Text = tab.text
			button.TextSize = 21
		end
		tabBar.Visible = #tabs > 0
		local top = if #tabs > 0 then 114 else 64
		list.Position = UDim2.fromOffset(12, top)
		list.Size = UDim2.new(1, -24, 1, -top - 12)
	end

	local function addSchema(index: number, steps: { Card.Step })
		local line = Kit.frame(list, UDim2.new(1, -12, 0, 144), UDim2.new())
		line.LayoutOrder = index
		line.BackgroundColor3 = Kit.Colors.PanelLight
		local schema = Instance.new("Frame")
		schema.AnchorPoint = Vector2.new(0.5, 0)
		schema.Position = UDim2.new(0.5, 0, 0, 12)
		schema.Size = UDim2.fromOffset(420, 126)
		schema.BackgroundTransparency = 1
		schema.Parent = line
		Card.drawSchema(schema, steps)
	end

	local function addText(index: number, text: string)
		local line = Kit.label(list, UDim2.new(1, -12, 0, 0), UDim2.new(), 18)
		line.LayoutOrder = index
		line.AutomaticSize = Enum.AutomaticSize.Y
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextColor3 = Kit.Colors.Soft
		line.Text = text
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 12)
		padding.PaddingRight = UDim.new(0, 12)
		padding.Parent = line
	end

	local function addTiles(index: number, tiles: { Tile })
		local rows = math.ceil(#tiles / TILE_COLUMNS)
		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, -12, 0, rows * (TILE_SIZE.Y + TILE_GAP) - TILE_GAP + 4)
		grid.BackgroundTransparency = 1
		grid.LayoutOrder = index
		grid.Parent = list
		local gridLayout = Instance.new("UIGridLayout")
		gridLayout.CellSize = UDim2.fromOffset(TILE_SIZE.X, TILE_SIZE.Y)
		gridLayout.CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP)
		gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gridLayout.Parent = grid
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 2) -- le bord des cases de la première ligne
		padding.Parent = grid

		for position, tile in tiles do
			local box = Kit.frame(grid, UDim2.new(), UDim2.new())
			box.LayoutOrder = position
			box.BackgroundColor3 = Kit.Colors.PanelLight
			box.BackgroundTransparency = 0
			local border = Instance.new("UIStroke")
			border.Thickness = 2
			border.Color = tile.border
			border.Parent = box

			local plate = Kit.frame(box, UDim2.fromOffset(104, 104), UDim2.new(0.5, -52, 0, 8))
			plate.BackgroundColor3 = PLATE
			plate.BackgroundTransparency = 0
			local image = Instance.new("ImageLabel")
			image.Size = UDim2.fromOffset(100, 100)
			image.Position = UDim2.fromOffset(2, 2)
			image.BackgroundTransparency = 1
			Icons.drawing(image, tile.cell)
			if tile.hidden then
				image.ImageColor3 = Color3.new(0, 0, 0)
			end
			image.Parent = plate

			local function fitted(top: number, height: number, size: number, text: string): TextLabel
				local label = Kit.label(box, UDim2.new(1, -10, 0, height), UDim2.fromOffset(5, top), size)
				label.TextScaled = true
				local limit = Instance.new("UITextSizeConstraint")
				limit.MaxTextSize = size
				limit.Parent = label
				label.Text = text
				return label
			end
			fitted(115, 22, 19, tile.title)
			local detail = fitted(138, 42, 15, tile.detail)
			detail.TextColor3 = if tile.hidden then Kit.Colors.Soft else Kit.Colors.Green
		end
	end

	local function addRow(index: number, row: Row)
		local custom = row.custom
		if custom then
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(1, -12, 0, custom.height)
			frame.BackgroundTransparency = 1
			frame.LayoutOrder = index
			frame.Parent = list
			custom.draw(frame)
			return
		end
		if row.tiles then
			addTiles(index, row.tiles)
			return
		elseif row.schema then
			addSchema(index, row.schema)
			return
		elseif row.text then
			addText(index, row.text)
			return
		end
		local heading = row.detail == nil and row.buttons == nil and row.value == nil
		local small = heading or (row.value ~= nil and row.detail == nil)
		-- Ligne haute : les boutons en haut à droite, le détail sur toute la largeur dessous.
		local tall = row.tall == true
		local height = if small then 34 elseif tall then 122 else 76
		local line = Kit.frame(list, UDim2.new(1, -12, 0, height), UDim2.new())
		line.LayoutOrder = index
		line.BackgroundColor3 = Kit.Colors.PanelLight
		line.BackgroundTransparency = if heading then 1 else 0

		local buttons = row.buttons or {}
		local reserved = if #buttons == 2 then 262 elseif #buttons == 1 then 170 elseif row.value then 130 else 12
		local name = Kit.label(line, UDim2.new(1, -reserved - 12, 0, 28), UDim2.fromOffset(12, if small then 3 elseif tall then 18 else 6), 21)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 21
		limit.Parent = name
		name.Text = row.title
		if row.accent then
			name.TextColor3 = row.accent
		end
		if row.detail then
			local top = if row.title == "" then 8 elseif tall then 64 else 36
			local width = if tall then -24 else -reserved - 12
			local detail = Kit.label(line, UDim2.new(1, width, 0, height - top - 4), UDim2.fromOffset(12, top), 16)
			detail.TextXAlignment = Enum.TextXAlignment.Left
			detail.TextYAlignment = Enum.TextYAlignment.Top
			detail.TextColor3 = Kit.Colors.Soft
			detail.Text = row.detail
		end
		if row.value then
			local value = Kit.label(line, UDim2.fromOffset(120, 28), UDim2.new(1, -130, 0, 3), 20)
			value.TextXAlignment = Enum.TextXAlignment.Right
			value.Text = row.value
		end
		for position, button in buttons do
			local width = if #buttons == 2 then 120 else 154
			local offset = (#buttons - position + 1) * (width + 6)
			local id = `{index}:{position}`
			local created = Kit.button(
				line,
				UDim2.fromOffset(width, if tall then 52 else 60),
				UDim2.new(1, -offset - 2, if tall then 0 else 0.5, if tall then 6 else -30),
				button.color,
				function()
					if runs[id] then
						runs[id]()
					end
				end
			)
			created.Text = button.text
			created.TextSize = 20
		end
	end

	return {
		show = function(_, page: Page, top: boolean?)
			question.Visible = false
			list.Visible = true
			window.Visible = true
			table.clear(runs)
			for index, row in page.rows do
				for position, button in row.buttons or {} do
					runs[`{index}:{position}`] = button.run
				end
			end
			if top then
				list.CanvasPosition = Vector2.zero
			end
			local wanted = describe(page)
			if wanted == signature then
				return
			end
			signature = wanted
			window.Size = UDim2.fromOffset(WIDTH, page.height or HEIGHT)
			title.Text = page.title
			addTabs(page)
			clear(list)
			for index, row in page.rows do
				addRow(index, row)
			end
		end,

		confirm = function(_, heading: string, text: string, accept: string, refuse: string, run: () -> ())
			signature = ""
			window.Size = UDim2.fromOffset(WIDTH, HEIGHT)
			window.Visible = true
			title.Text = heading
			tabBar.Visible = false
			list.Visible = false
			question.Visible = true
			body.Text = text
			yes.Text = accept
			later.Text = refuse
			answer = run
		end,

		hide = function(_)
			window.Visible = false
			signature = ""
		end,
	}
end

return Window
