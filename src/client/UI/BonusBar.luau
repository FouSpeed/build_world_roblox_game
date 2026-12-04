--!strict
-- Les bonus en cours, en petit tout en bas de l'écran : bonus d'amis, boost, pluie dorée et
-- pass achetés. Chaque bonus est une pastille (icône teintée et texte court) ; une pastille
-- cachée ne laisse pas de trou.

local UserInputService = game:GetService("UserInputService")

local Audio = require(script.Parent.Parent.Audio)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local HEIGHT = 30

export type BonusBar = {
	-- Le cadre plein écran de la barre (pour y placer un panneau qui s'ouvre au-dessus).
	root: Frame,
	-- Crée la pastille `key`, cachée ; `onClick` la rend cliquable.
	add: (self: BonusBar, key: string, order: number, icon: string, color: Color3, onClick: (() -> ())?) -> (),
	-- Le texte de la pastille ; nil la cache, "" n'y laisse que l'icône (une pastille ronde).
	set: (self: BonusBar, key: string, text: string?) -> (),
	-- Une pastille toujours là, à part, en bas à droite (le Sommaire).
	pin: (self: BonusBar, icon: string, color: Color3, text: string, onClick: () -> ()) -> (),
}

local BonusBar = {}

function BonusBar.new(): BonusBar
	local gui = Kit.screen("Bonus", 1)
	local root = Kit.root(gui)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -20, 0, HEIGHT)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -8)
	bar.BackgroundTransparency = 1
	bar.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local labels: { [string]: TextLabel } = {}

	local function makeChip(parent: Instance, key: string, icon: string, color: Color3, onClick: (() -> ())?): (TextButton, TextLabel)
			local chip = Instance.new("TextButton")
			chip.Name = key
			chip.AutomaticSize = Enum.AutomaticSize.X
			chip.Size = UDim2.fromOffset(0, HEIGHT)
			chip.BackgroundColor3 = Kit.Colors.Panel
			chip.BackgroundTransparency = 0.15
			chip.BorderSizePixel = 0
			chip.AutoButtonColor = onClick ~= nil
			chip.Text = ""
			chip.Parent = parent
			Kit.corner(chip, HEIGHT // 2)
			local ring = Instance.new("UIStroke")
			ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			ring.Color = color
			ring.Transparency = 0.35
			ring.Thickness = 1.5
			ring.Parent = chip
			local padding = Instance.new("UIPadding")
			padding.PaddingLeft = UDim.new(0, 6)
			padding.PaddingRight = UDim.new(0, 10)
			padding.Parent = chip
			local inside = Instance.new("UIListLayout")
			inside.FillDirection = Enum.FillDirection.Horizontal
			inside.VerticalAlignment = Enum.VerticalAlignment.Center
			inside.Padding = UDim.new(0, 4)
			inside.SortOrder = Enum.SortOrder.LayoutOrder
			inside.Parent = chip

			local image = Instance.new("ImageLabel")
			image.Size = UDim2.fromOffset(22, 22)
			image.BackgroundTransparency = 1
			image.ImageColor3 = color
			image.LayoutOrder = 1
			image.Parent = chip
			local emoji = Kit.label(chip, UDim2.fromOffset(22, 22), UDim2.new(), 16)
			emoji.TextWrapped = false
			emoji.LayoutOrder = 1
			Icons.show(image, emoji, icon)

			local label = Kit.label(chip, UDim2.fromOffset(0, HEIGHT), UDim2.new(), 16)
			label.AutomaticSize = Enum.AutomaticSize.X
			label.TextWrapped = false
			label.LayoutOrder = 2

			if onClick then
				chip.Activated:Connect(function()
					Audio.play("click")
					onClick()
				end)
			end
			return chip, label
	end

	return {
		root = root,

		add = function(_, key: string, order: number, icon: string, color: Color3, onClick: (() -> ())?)
			local chip, label = makeChip(bar, key, icon, color, onClick)
			chip.LayoutOrder = order
			chip.Visible = false
			labels[key] = label
		end,

		pin = function(_, icon: string, color: Color3, text: string, onClick: () -> ())
			local chip, label = makeChip(root, icon, icon, color, onClick)
			label.Text = text
			chip.AnchorPoint = Vector2.new(1, 1)
			-- Au toucher, le bouton de saut de Roblox occupe le coin : la pastille se met à sa
			-- gauche (sa place dépend de la taille de l'écran).
			local scale = root:FindFirstChildOfClass("UIScale") :: UIScale
			local function place()
				local right = 10
				local screen = gui.AbsoluteSize
				if UserInputService.TouchEnabled and screen.X > 0 then
					local small = math.min(screen.X, screen.Y) <= 500
					right = ((if small then 95 else 170) + 12) / scale.Scale
				end
				chip.Position = UDim2.new(1, -right, 1, -8)
			end
			scale:GetPropertyChangedSignal("Scale"):Connect(place)
			gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
			place()
		end,

		set = function(_, key: string, text: string?)
			local label = labels[key]
			if not label then
				return
			end
			local chip = label.Parent :: GuiObject
			chip.Visible = text ~= nil
			if text and (label.Text ~= text or label.Visible ~= (text ~= "")) then
				label.Text = text
				label.Visible = text ~= ""
				local padding = chip:FindFirstChildOfClass("UIPadding") :: UIPadding
				padding.PaddingLeft = UDim.new(0, if text == "" then 4 else 6)
				padding.PaddingRight = UDim.new(0, if text == "" then 4 else 10)
			end
		end,
	}
end

return BonusBar
