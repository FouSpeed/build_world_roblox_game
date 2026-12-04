--!strict
-- « Compétences » : un arbre en bois. La racine porte le niveau du joueur, trois branches
-- montent vers les compétences. Toucher un rond montre sa fiche en bas ; les points ne se
-- dépensent que par les boutons (un point dépensé l'est pour toujours).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkillConfig = require(Shared.Config.SkillConfig)
local Economy = require(Shared.Game.Economy)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Icons = require(script.Parent.Parent.Icons)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local SkillPage = {}

local TREE_HEIGHT, CARD_HEIGHT = 296, 112
local NODE = 66

local WOOD = Color3.fromRGB(139, 94, 60)
local LEAF = Color3.fromRGB(70, 150, 80)
local GOLD = Color3.fromRGB(255, 205, 50)
local CLOSED = Color3.fromRGB(120, 116, 138)

local BRANCH_COLORS: { [string]: Color3 } = {
	harvest = Kit.Colors.Green,
	recycle = Kit.Colors.Blue,
	build = Kit.Colors.Orange,
}

-- Le centre de chaque rond dans le dessin (544 de large).
local ROOT = Vector2.new(290, 250)
local PLACES: { [string]: Vector2 } = {
	greenHands = Vector2.new(124, 146),
	treeSlots = Vector2.new(58, 46),
	bigBag = Vector2.new(196, 46),
	fastComposters = Vector2.new(300, 146),
	fastPlacers = Vector2.new(458, 146),
}

-- Ce que la compétence apporte en ce moment.
local function current(key: string): string
	local data = ClientState.data
	if key == "treeSlots" then
		return Locale.text("skills.trees", { n = Economy.treeLimit(data) })
	end
	return Locale.text("skills.now", { n = math.floor(Skills.bonus(data, key) * 100 + 0.5) })
end

-- Un trait de bois épais d'un point à un autre.
local function branch(parent: Frame, from: Vector2, to: Vector2, thickness: number)
	local way = to - from
	local middle = (from + to) / 2
	local line = Kit.frame(
		parent,
		UDim2.fromOffset(way.Magnitude + thickness / 2, thickness),
		UDim2.fromOffset(middle.X, middle.Y),
		Vector2.new(0.5, 0.5)
	)
	line.BackgroundColor3 = WOOD
	line.BackgroundTransparency = 0
	line.Rotation = math.deg(math.atan2(way.Y, way.X))
	line.ZIndex = 2
end

local function disc(parent: Instance, size: number, centre: Vector2, color: Color3): Frame
	local round = Kit.frame(parent, UDim2.fromOffset(size, size), UDim2.fromOffset(centre.X, centre.Y), Vector2.new(0.5, 0.5))
	round.BackgroundColor3 = color
	round.BackgroundTransparency = 0
	local corner = round:FindFirstChildOfClass("UICorner") :: UICorner
	corner.CornerRadius = UDim.new(0.5, 0)
	return round
end

local function ring(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

-- Le rond d'une compétence : dessin, niveau, nom ; cadenas tant qu'elle est fermée.
local function node(parent: Frame, skill: SkillConfig.Skill, selected: boolean, select: (key: string) -> ())
	local data = ClientState.data
	local key = skill.Key
	local centre = PLACES[key]
	local level = Skills.level(data, key)
	local limit = Skills.maxLevel(data, key)
	local open = Skills.unlocked(data, key)

	local button = Kit.button(
		parent,
		UDim2.fromOffset(NODE, NODE),
		UDim2.fromOffset(centre.X, centre.Y),
		if open then Kit.Colors.PanelLight else CLOSED,
		function()
			select(key)
		end
	)
	button.Name = key
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.ZIndex = 3
	local corner = button:FindFirstChildOfClass("UICorner") :: UICorner
	corner.CornerRadius = UDim.new(0.5, 0)
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Transparency = 0
	stroke.Color = if selected then Color3.new(1, 1, 1) elseif open then BRANCH_COLORS[skill.Branch] else CLOSED
	stroke.Thickness = if selected then 7 else 4

	local image = Instance.new("ImageLabel")
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.86, 0.86)
	image.BackgroundTransparency = 1
	image.Parent = button
	local emoji = Kit.label(button, UDim2.fromScale(1, 1), UDim2.new(), 34)
	Icons.skill(image, emoji, key, not open)

	if not open then
		local lockImage = Instance.new("ImageLabel")
		lockImage.AnchorPoint = Vector2.new(0.5, 0.5)
		lockImage.Position = UDim2.fromScale(0.5, 0.5)
		lockImage.Size = UDim2.fromScale(0.5, 0.5)
		lockImage.BackgroundTransparency = 1
		lockImage.ZIndex = 2
		lockImage.Parent = button
		local lockText = Kit.label(button, UDim2.fromScale(1, 1), UDim2.new(), 28)
		lockText.ZIndex = 2
		Icons.show(lockImage, lockText, "auto_locked")
	end

	if open then
		local full = level >= limit
		local pill = Kit.label(button, UDim2.fromOffset(52, 20), UDim2.new(0.5, 0, 1, 0), 15)
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.BackgroundTransparency = 0
		pill.BackgroundColor3 = Kit.Colors.Panel
		pill.TextColor3 = if full then GOLD else Kit.Colors.Text
		pill.Text = `{level}/{limit}`
		pill.ZIndex = 3
		Kit.corner(pill, 10)
	end

	local name = Kit.label(parent, UDim2.fromOffset(132, 20), UDim2.fromOffset(centre.X, centre.Y + NODE / 2 + 12), 16)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.TextScaled = true
	name.TextColor3 = if open then Kit.Colors.Text else Kit.Colors.Soft
	name.Text = Locale.text(`skill.{key}`)
	name.ZIndex = 4
	local size = Instance.new("UITextSizeConstraint")
	size.MaxTextSize = 16
	size.Parent = name
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = Kit.Colors.Panel
	outline.Parent = name
end

local function drawTree(parent: Frame, selected: string, select: (key: string) -> ())
	local data = ClientState.data
	local points = Skills.points(data)

	-- Le feuillage, derrière tout le reste.
	for _, spot in PLACES do
		local leaves = disc(parent, 90, spot, LEAF)
		leaves.BackgroundTransparency = 0.65
		leaves.ZIndex = 1
	end

	branch(parent, Vector2.new(ROOT.X, TREE_HEIGHT), ROOT, 34) -- le tronc
	for _, skill in SkillConfig.Skills do
		local needed = skill.Requires
		local from = if needed then PLACES[needed.Skill] else ROOT
		branch(parent, from, PLACES[skill.Key], if needed then 11 else 17)
	end
	for _, skill in SkillConfig.Skills do
		node(parent, skill, skill.Key == selected, select)
	end

	-- La racine : le niveau du joueur.
	local root = disc(parent, 80, ROOT, WOOD)
	root.ZIndex = 3
	ring(root, GOLD, 4)
	local level = Kit.label(root, UDim2.fromScale(1, 1), UDim2.new(), 22)
	level.Text = Locale.text("skills.level", { n = Economy.level(data.xp) })

	local forever = Kit.label(parent, UDim2.fromOffset(226, 66), UDim2.fromOffset(4, 222), 13)
	forever.TextColor3 = Kit.Colors.Soft
	forever.TextXAlignment = Enum.TextXAlignment.Left
	forever.TextYAlignment = Enum.TextYAlignment.Bottom
	forever.Text = Locale.text("skills.forever")
	forever.ZIndex = 4

	local count = Kit.label(parent, UDim2.fromOffset(190, 50), UDim2.fromOffset(348, 222), 20)
	count.TextColor3 = if points > 0 then GOLD else Kit.Colors.Soft
	count.Text = Locale.text("skills.points", { n = points })
	count.ZIndex = 4

	local all = Kit.button(
		parent,
		UDim2.fromOffset(170, 54),
		UDim2.fromOffset(370, 6),
		if points < 1 then Kit.Colors.Grey else Kit.Colors.Green,
		function()
			if points >= 1 then
				ClientState.send("learnAll")
			end
		end
	)
	all.Text = Locale.text("button.learnAll")
	all.TextSize = 21
	all.ZIndex = 4
end

-- La fiche de la compétence choisie, avec « +1 » et « Max ».
local function drawCard(parent: Frame, key: string)
	local data = ClientState.data
	local card = Kit.frame(parent, UDim2.new(1, 0, 0, CARD_HEIGHT), UDim2.fromOffset(0, TREE_HEIGHT + 8))
	card.BackgroundColor3 = Kit.Colors.PanelLight
	card.BackgroundTransparency = 0

	local skill = assert(Skills.get(key))
	local level = Skills.level(data, key)
	local limit = Skills.maxLevel(data, key)
	local open = Skills.unlocked(data, key)
	local full = level >= limit
	local points = Skills.points(data)

	local title = Kit.label(card, UDim2.new(1, -250, 0, 28), UDim2.fromOffset(14, 8), 22)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = BRANCH_COLORS[skill.Branch]:Lerp(Color3.new(1, 1, 1), 0.35)
	title.Text = `{Locale.text(`skill.{key}`)} · {level}/{limit}`

	local lines = { Locale.text(`skill.{key}.desc`) }
	local needed = skill.Requires
	if not open and needed then
		table.insert(lines, Locale.text("skills.locked", { n = needed.Level, skill = Locale.text(`skill.{needed.Skill}`) }))
	else
		table.insert(lines, current(key))
		if full and not (skill.Cap ~= nil and level >= skill.Cap) then
			table.insert(lines, Locale.text("skills.rebirthMore"))
		end
	end
	local detail = Kit.label(card, UDim2.new(1, -250, 0, 68), UDim2.fromOffset(14, 40), 15)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextColor3 = Kit.Colors.Soft
	detail.Text = table.concat(lines, "\n")

	if not open then
		return
	end
	local function action(text: string, offset: number, width: number, message: string)
		local usable = not full and points >= 1
		local button = Kit.button(
			card,
			UDim2.fromOffset(width, 60),
			UDim2.new(1, -offset, 0.5, -30),
			if usable then Kit.Colors.Green else Kit.Colors.Grey,
			function()
				if usable then
					ClientState.send(message, key)
				end
			end
		)
		button.Text = text
		button.TextSize = 22
	end
	if full then
		action(Locale.text("button.max"), 124, 112, "learn")
	else
		action(Locale.text("button.learn"), 226, 102, "learn")
		action(Locale.text("button.learnMax"), 116, 102, "learnMax")
	end
end

-- `selected` : la compétence dont la fiche est montrée ; `select` en change.
function SkillPage.page(selected: string, select: (key: string) -> ()): Window.Page
	local data = ClientState.data
	local state = { selected, tostring(Skills.points(data)), tostring(Economy.level(data.xp)), tostring(data.rebirths) }
	for _, skill in SkillConfig.Skills do
		table.insert(state, tostring(Skills.level(data, skill.Key)))
	end
	table.insert(state, tostring(Economy.treeLimit(data)))

	return {
		title = Locale.text("skills.title"),
		height = 500,
		rows = {
			{
				title = "",
				custom = {
					height = TREE_HEIGHT + 8 + CARD_HEIGHT,
					state = table.concat(state, ","),
					draw = function(frame: Frame)
						drawTree(frame, selected, select)
						drawCard(frame, selected)
					end,
				},
			},
		},
	}
end

return SkillPage
