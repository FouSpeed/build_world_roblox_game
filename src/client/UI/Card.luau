--!strict
-- Une carte au milieu de l'écran : le résultat d'un œuf, une fusion ou le bilan d'une
-- absence. Elle se ferme avec son bouton, ou seule au bout d'un moment.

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
}

export type Card = {
	show: (self: Card, content: Content) -> (),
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

	local token = 0
	local function hide()
		token += 1
		panel.Visible = false
	end
	local button = Kit.button(panel, UDim2.fromOffset(180, 60), UDim2.new(0.5, -90, 1, -72), Kit.Colors.Green, hide)
	button.Text = Locale.text("button.ok")

	return {
		show = function(_, content: Content)
			token += 1
			local mine = token
			title.Text = content.title
			name.Visible = content.name ~= nil
			name.Text = content.name or ""
			name.TextColor3 = content.color or Kit.Colors.Text
			body.Text = content.body
			body.Position = UDim2.fromOffset(16, if content.name then 108 else 62)
			body.Size = UDim2.new(1, -32, 0, if content.name then 112 else 156)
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
		end,
	}
end

return Card
