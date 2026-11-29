--!strict
-- Une carte au milieu de l'écran : le résultat d'un œuf, une fusion, le bilan d'une
-- absence ou une relique reçue. Elle se ferme avec son bouton, ou seule au bout d'un moment.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type Content = {
	title: string,
	name: string?,
	color: Color3?,
	body: string,
	seconds: number?, -- fermeture automatique
	-- Un second bouton, à côté de celui qui ferme la carte.
	action: { text: string, run: () -> () }?,
	tag: string?, -- pour refermer cette sorte de carte quand elle n'a plus lieu d'être
	preview: Model?, -- objet construit autour de l'origine, montré dans la carte
}

export type Card = {
	-- Affiche la carte tout de suite, à la place de celle qui est ouverte.
	show: (self: Card, content: Content) -> (),
	-- Affiche la carte quand aucune autre n'est ouverte. Elle n'est jamais perdue : une carte
	-- montrée par-dessus ne fait que la faire attendre.
	queue: (self: Card, content: Content) -> (),
	-- Ferme la carte affichée si elle porte cette étiquette.
	close: (self: Card, tag: string) -> (),
}

local Card = {}

function Card.new(): Card
	local gui = Kit.screen("Card", 5)
	local root = Kit.root(gui)

	local panel = Kit.frame(root, UDim2.fromOffset(420, 300), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.BackgroundTransparency = 0.02
	panel.Active = true
	panel.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Parent = panel
	local pop = Instance.new("UIScale")
	pop.Parent = panel

	local title = Kit.label(panel, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 12), 28)
	local name = Kit.label(panel, UDim2.new(1, -24, 0, 48), UDim2.fromOffset(12, 56), 34)
	local body = Kit.label(panel, UDim2.new(1, -32, 0, 116), UDim2.fromOffset(16, 104), 21)

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.new(1, -32, 0, 136)
	viewport.Position = UDim2.fromOffset(16, 104)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(170, 170, 190)
	viewport.LightDirection = Vector3.new(-0.5, -1, -0.7)
	viewport.Visible = false
	viewport.Parent = panel
	local lens = Instance.new("Camera")
	lens.FieldOfView = 30
	lens.CFrame = CFrame.lookAt(Vector3.new(0, 0.8, 9), Vector3.zero)
	lens.Parent = viewport
	viewport.CurrentCamera = lens

	local token = 0
	local current: Content? = nil
	local waiting: { Content } = {}
	local kept: { [Content]: boolean } = {} -- cartes à ne pas perdre (voir `queue`)
	local present: (content: Content) -> ()

	local function hide()
		token += 1
		if current then
			if current.preview then
				current.preview.Parent = nil
			end
			kept[current] = nil
			current = nil
		end
		panel.Visible = false
		local following = table.remove(waiting, 1)
		if following then
			present(following)
		end
	end
	local button = Kit.button(panel, UDim2.fromOffset(180, 60), UDim2.new(0.5, -90, 1, -72), Kit.Colors.Green, hide)
	local action = Kit.button(panel, UDim2.fromOffset(180, 60), UDim2.new(0.5, 10, 1, -72), Kit.Colors.Green, function()
		local run = current and current.action and current.action.run
		hide()
		if run then
			run()
		end
	end)

	function present(content: Content)
		token += 1
		local mine = token
		current = content
		local second = content.action
		action.Visible = second ~= nil
		action.Text = if second then second.text else ""
		button.Text = Locale.text(if second then "button.close" else "button.ok")
		button.Position = UDim2.new(0.5, if second then -190 else -90, 1, -72)
		button.BackgroundColor3 = if second then Kit.Colors.Grey else Kit.Colors.Green
		title.Text = content.title
		name.Visible = content.name ~= nil
		name.Text = content.name or ""
		name.TextColor3 = content.color or Kit.Colors.Text
		body.Text = content.body
		local top = if content.name then 108 else 62
		local height = if content.name then 112 else 156
		local preview = content.preview
		viewport.Visible = preview ~= nil
		if preview then
			-- Une carte plus haute : l'objet au milieu, le texte dessous.
			preview:PivotTo(CFrame.Angles(0, 0.45, 0))
			preview.Parent = viewport
			top, height = 244, 96
		end
		panel.Size = UDim2.fromOffset(420, if preview then 420 else 300)
		body.Position = UDim2.fromOffset(16, top)
		body.Size = UDim2.new(1, -32, 0, height)
		stroke.Color = content.color or Kit.Colors.Orange
		panel.Visible = true
		pop.Scale = 0.6
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		if content.seconds then
			task.delay(content.seconds, function()
				if mine == token then
					hide()
				end
			end)
		end
	end

	return {
		close = function(_, tag: string)
			if current and current.tag == tag then
				hide()
			end
		end,
		show = function(_, content: Content)
			if current then
				if current.preview then
					current.preview.Parent = nil
				end
				if kept[current] then
					table.insert(waiting, 1, current)
				end
			end
			present(content)
		end,
		queue = function(_, content: Content)
			kept[content] = true
			if current then
				table.insert(waiting, content)
			else
				present(content)
			end
		end,
	}
end

return Card
