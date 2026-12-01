--!strict
-- L'arbre de rebirth (lot 2, chantier 9), dessiné sur le panneau du lobby : à gauche les points,
-- le prochain rebirth et la case choisie avec son bouton ; à droite la grille des cases reliées
-- à leur case parente. On touche une case pour la choisir, puis « Prendre ». Le serveur décide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local RebirthTree = require(Shared.Game.RebirthTree)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.UI.Kit)

export type RebirthTreeView = {
	refresh: (self: RebirthTreeView) -> (),
	setVisible: (self: RebirthTreeView, visible: boolean) -> (),
}

local RebirthTreeView = {}

local PIXELS_PER_STUD = 55
local LEFT = 330 -- largeur de la colonne de gauche
local CELL = 72 -- taille d'une case

local BRANCH_COLORS: { [string]: Color3 } = {
	root = Kit.Colors.Coins,
	speed = Kit.Colors.Orange,
	animals = Kit.Colors.Green,
	build = Kit.Colors.Blue,
	planet = Color3.fromRGB(170, 100, 220),
}
local LOCKED = Color3.fromRGB(48, 44, 78)
local SELECTED = Color3.fromRGB(255, 240, 120)

-- La valeur d'une case telle qu'on l'affiche : 0,1 → 10 (pour cent), 2 → 2.
local function shown(node: RebirthConfig.Node): number
	if node.Effect == "speed" or node.Effect == "coins" or node.Effect == "buildSpeed" then
		return math.floor(node.Value * 100 + 0.5)
	end
	return node.Value
end

function RebirthTreeView.new(part: BasePart): RebirthTreeView
	local gui = Instance.new("SurfaceGui")
	gui.Name = `RebirthTree{part.Name}`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = part
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Kit.Colors.Panel
	background.BackgroundTransparency = 0.05
	background.BorderSizePixel = 0
	background.Parent = gui
	Kit.corner(background, 24)

	-- Colonne de gauche
	local left = Instance.new("Frame")
	left.Size = UDim2.new(0, LEFT, 1, -24)
	left.Position = UDim2.fromOffset(16, 12)
	left.BackgroundTransparency = 1
	left.Parent = background

	local function line(y: number, height: number, size: number, color: Color3): TextLabel
		local label = Kit.label(left, UDim2.new(1, 0, 0, height), UDim2.fromOffset(0, y), size)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = color
		return label
	end
	local title = line(0, 50, 40, Kit.Colors.Coins)
	title.Text = Locale.text("rtree.title")
	local points = line(56, 40, 32, Kit.Colors.Text)
	local count = line(98, 30, 20, Kit.Colors.Soft)
	local nextRun = line(130, 52, 20, Kit.Colors.Soft)

	local card = Kit.frame(left, UDim2.new(1, 0, 0, 290), UDim2.fromOffset(0, 190))
	card.BackgroundColor3 = Kit.Colors.PanelLight
	card.BackgroundTransparency = 0.2
	local name = Kit.label(card, UDim2.new(1, -24, 0, 64), UDim2.fromOffset(12, 10), 28)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextYAlignment = Enum.TextYAlignment.Top
	local detail = Kit.label(card, UDim2.new(1, -24, 0, 110), UDim2.fromOffset(12, 78), 21)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextColor3 = Kit.Colors.Soft

	local selected = "root"
	local buy = Kit.button(card, UDim2.new(1, -24, 0, 76), UDim2.new(0, 12, 1, -88), Kit.Colors.Grey, function()
		if RebirthTree.canBuy(ClientState.data, selected) then
			ClientState.send("buyNode", selected)
		end
	end)
	buy.TextSize = 26

	-- Grille de droite
	local grid = Instance.new("Frame")
	grid.Size = UDim2.new(1, -LEFT - 48, 1, -24)
	grid.Position = UDim2.new(0, LEFT + 32, 0, 12)
	grid.BackgroundTransparency = 1
	grid.Parent = background

	local function center(col: number, row: number): UDim2
		return UDim2.fromScale((col - 0.5) / RebirthConfig.Columns, (row - 0.5) / RebirthConfig.Rows)
	end

	-- Un trait droit (horizontal ou vertical) entre deux points de la grille.
	local function segment(a: UDim2, b: UDim2): Frame
		local link = Instance.new("Frame")
		link.BorderSizePixel = 0
		link.AnchorPoint = Vector2.new(0.5, 0.5)
		link.ZIndex = 1
		link.BackgroundColor3 = LOCKED
		link.Position = UDim2.fromScale((a.X.Scale + b.X.Scale) / 2, (a.Y.Scale + b.Y.Scale) / 2)
		link.Size = UDim2.new(math.abs(a.X.Scale - b.X.Scale), 10, math.abs(a.Y.Scale - b.Y.Scale), 10)
		link.Parent = grid
		return link
	end

	local refresh: () -> ()
	local links: { [string]: Frame } = {} -- le trait qui mène à la case, allumé quand elle est prise
	-- Les traits de l'embranchement sous une case (sa descente et la barre), allumés avec elle.
	local hubs: { { key: string, frame: Frame } } = {}
	local cells: { [string]: TextButton } = {}
	for _, node in RebirthConfig.Tree do
		local parent = node.Parent and RebirthTree.get(node.Parent)
		if parent then
			local a, b = center(node.Col, node.Row), center(parent.Col, parent.Row)
			if parent.Col == node.Col or parent.Row == node.Row then
				links[node.Key] = segment(a, b)
			else
				-- Embranchement : le parent descend à mi-chemin, une barre rejoint la colonne de
				-- la case, qui descend jusqu'à elle.
				local middle = (a.Y.Scale + b.Y.Scale) / 2
				local elbow = UDim2.fromScale(a.X.Scale, middle)
				local under = UDim2.fromScale(b.X.Scale, middle)
				links[node.Key] = segment(elbow, a)
				table.insert(hubs, { key = parent.Key, frame = segment(b, under) })
				table.insert(hubs, { key = parent.Key, frame = segment(under, elbow) })
			end
		end
		local key = node.Key
		local cell = Kit.button(grid, UDim2.fromOffset(CELL, CELL), center(node.Col, node.Row), LOCKED, function()
			selected = key
			refresh()
		end)
		cell.AnchorPoint = Vector2.new(0.5, 0.5)
		cell.ZIndex = 2
		cell.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 19
		limit.Parent = cell
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 4)
		padding.PaddingRight = UDim.new(0, 4)
		padding.Parent = cell
		cell.Text = Locale.text(`rtree.{node.Effect}.short`, { n = shown(node) })
		cells[key] = cell
	end

	local signature = ""
	function refresh()
		local data = ClientState.data
		if not data or not data.rebirthTree then
			return
		end
		local level = PlanetCatalog.coreLevel(data.planet)
		local filled = if level then level - 1 else 0
		local required = RebirthTree.requirement(data.reborn + 1)
		local parts = { selected, tostring(data.rebirthPoints), tostring(data.reborn), tostring(filled) }
		for _, node in RebirthConfig.Tree do
			table.insert(parts, RebirthTree.state(data, node.Key))
		end
		local wanted = table.concat(parts, "|")
		if wanted == signature then
			return
		end
		signature = wanted

		points.Text = Locale.text("rtree.points", { n = data.rebirthPoints })
		count.Text = Locale.text("rtree.count", {
			n = data.reborn,
			bonus = math.floor(data.reborn * RebirthConfig.SpeedBonus * 100 + 0.5),
		})
		nextRun.Text = Locale.text("rtree.next", { level = required, n = filled })

		for _, node in RebirthConfig.Tree do
			local state = RebirthTree.state(data, node.Key)
			local color = BRANCH_COLORS[node.Branch] or Kit.Colors.Grey
			local cell = cells[node.Key]
			cell.BackgroundColor3 = if state == "owned" then color elseif state == "open" then Kit.Colors.PanelLight else LOCKED
			cell.TextColor3 = if state == "locked" then Kit.Colors.Grey else Kit.Colors.Text
			local stroke = cell:FindFirstChildOfClass("UIStroke")
			if stroke then
				local chosen = node.Key == selected
				stroke.Color = if chosen then SELECTED elseif state == "open" then color else Color3.new(1, 1, 1)
				stroke.Thickness = if chosen then 6 elseif state == "open" then 4 else 2
				stroke.Transparency = if chosen or state == "open" then 0 else 0.7
			end
			local link = links[node.Key]
			if link then
				link.BackgroundColor3 = if state == "owned" then color else LOCKED
			end
		end
		for _, hub in hubs do
			local owner = RebirthTree.get(hub.key)
			local owned = owner and RebirthTree.state(data, hub.key) == "owned"
			hub.frame.BackgroundColor3 = if owner and owned then BRANCH_COLORS[owner.Branch] or Kit.Colors.Grey else LOCKED
		end

		local node = RebirthTree.get(selected)
		if node then
			local state = RebirthTree.state(data, selected)
			name.Text = Locale.text(`rtree.{node.Effect}`, { n = shown(node) })
			name.TextColor3 = BRANCH_COLORS[node.Branch] or Kit.Colors.Text
			local text = Locale.text(`rtree.{node.Effect}.desc`)
			if state == "locked" then
				text ..= "\n" .. Locale.text("rtree.locked")
			end
			if RebirthTree.complete(data) then
				text = Locale.text("rtree.complete", {
					n = math.floor(data.rebirthPoints * RebirthConfig.SpeedPerSparePoint * 100 + 0.5),
				})
			end
			detail.Text = text
			buy.Text = if state == "owned" then Locale.text("rtree.taken") else Locale.text("rtree.buy")
			buy.BackgroundColor3 = if RebirthTree.canBuy(data, selected) then Kit.Colors.Green else Kit.Colors.Grey
		end
	end

	return {
		refresh = function(_)
			refresh()
		end,
		setVisible = function(_, visible: boolean)
			gui.Enabled = visible
		end,
	}
end

return RebirthTreeView
