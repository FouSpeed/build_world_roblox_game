--!strict
-- Briques de l'interface : gros boutons, textes lisibles et mise à l'échelle selon la
-- taille de l'écran (téléphone d'abord).

local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)
local Icons = require(script.Parent.Icons)

local Kit = {}

Kit.Colors = {
	Panel = Color3.fromRGB(36, 32, 62),
	PanelLight = Color3.fromRGB(60, 54, 100),
	Text = Color3.fromRGB(255, 255, 255),
	Soft = Color3.fromRGB(200, 196, 230),
	Green = Color3.fromRGB(72, 190, 90),
	Blue = Color3.fromRGB(70, 130, 230),
	Orange = Color3.fromRGB(240, 150, 40),
	Red = Color3.fromRGB(220, 80, 80),
	Grey = Color3.fromRGB(110, 106, 130),
	Coins = Color3.fromRGB(255, 205, 50),
	Leaves = Color3.fromRGB(255, 160, 40),
	Blocks = Color3.fromRGB(150, 105, 70),
	Stardust = Color3.fromRGB(190, 150, 255),
}

Kit.Font = Enum.Font.FredokaOne

function Kit.corner(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 12)
	corner.Parent = parent
end

function Kit.screen(name: string, order: number): (ScreenGui, UIScale)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order

	-- Un cadre plein écran porte l'échelle ; sa taille compense pour couvrir l'écran.
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local function resize()
		local size = gui.AbsoluteSize
		if size.X < 1 then
			return
		end
		-- Jamais trop petit, sauf si l'écran est si étroit que les panneaux se toucheraient.
		local smallest = math.min(0.72, size.X / 760)
		local factor = math.clamp(math.min(size.X / 1000, size.Y / 560), smallest, 1.25)
		scale.Scale = factor
		root.Size = UDim2.fromScale(1 / factor, 1 / factor)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	task.defer(resize)
	return gui, scale
end

function Kit.root(gui: ScreenGui): Frame
	return gui:FindFirstChild("Root") :: Frame
end

function Kit.frame(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2?): Frame
	local frame = Instance.new("Frame")
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor or Vector2.zero
	frame.BackgroundColor3 = Kit.Colors.Panel
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Kit.corner(frame, 14)
	return frame
end

function Kit.label(parent: Instance, size: UDim2, position: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Kit.Font
	label.TextSize = textSize
	label.TextColor3 = Kit.Colors.Text
	label.TextWrapped = true
	label.Text = ""
	label.Parent = parent
	return label
end

function Kit.button(parent: Instance, size: UDim2, position: UDim2, color: Color3, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = position
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Font = Kit.Font
	button.TextSize = 24
	button.TextColor3 = Kit.Colors.Text
	button.TextWrapped = true
	button.Text = ""
	button.AutoButtonColor = true
	button.Parent = parent
	Kit.corner(button, 14)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.6
	stroke.Thickness = 2
	stroke.Parent = button
	-- Appuyé : un clic et un petit rebond. L'échelle « Press » sert aussi au clignotement des
	-- boutons à suivre (voir Hud).
	local press = Instance.new("UIScale")
	press.Name = "Press"
	press.Parent = button
	button.Activated:Connect(function()
		Audio.play("click")
		press.Scale = 0.88
		TweenService:Create(press, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		onClick()
	end)
	return button
end

-- Bouton rond : un disque coloré (léger dégradé), son icône au milieu (voir Icons), son nom
-- dessous et une pastille rouge pour un nombre (cachée au départ).
export type RoundButton = {
	button: TextButton, -- porte l'échelle « Press » (voir Kit.button)
	image: ImageLabel, -- l'icône en image…
	icon: TextLabel, -- … ou son emoji, tant que l'image n'est pas envoyée
	name: TextLabel,
	badge: TextLabel,
	setIcon: (icon: string) -> (),
}

function Kit.roundButton(parent: Instance, size: number, icon: string, name: string, color: Color3, onClick: () -> ()): RoundButton
	local button = Kit.button(parent, UDim2.fromOffset(size, size), UDim2.new(), color, onClick)
	local corner = button:FindFirstChildOfClass("UICorner") :: UICorner
	corner.CornerRadius = UDim.new(0.5, 0)
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Thickness = 3
	stroke.Transparency = 0.1
	-- Le dégradé ne touche que le disque : l'icône est un enfant, elle garde ses couleurs.
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	shade.Parent = button

	local iconLabel = Kit.label(button, UDim2.fromScale(1, 1), UDim2.new(), math.floor(size * 0.55))
	iconLabel.Name = "Icon"
	iconLabel.TextWrapped = false
	local imageLabel = Instance.new("ImageLabel")
	imageLabel.Name = "Image"
	imageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	imageLabel.Position = UDim2.fromScale(0.5, 0.5)
	imageLabel.Size = UDim2.fromScale(0.66, 0.66)
	imageLabel.BackgroundTransparency = 1
	imageLabel.Parent = button
	local function setIcon(which: string)
		Icons.show(imageLabel, iconLabel, which)
	end
	setIcon(icon)

	-- Le nom, sous le disque, déborde un peu sur les côtés et rétrécit s'il est long.
	local nameLabel = Kit.label(button, UDim2.new(1, 26, 0, 18), UDim2.new(0.5, 0, 1, 3), 16)
	nameLabel.Name = "Name"
	nameLabel.AnchorPoint = Vector2.new(0.5, 0)
	nameLabel.TextWrapped = false
	nameLabel.TextScaled = true
	nameLabel.Text = name
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16
	limit.Parent = nameLabel
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = Kit.Colors.Panel
	outline.Parent = nameLabel

	local badge = Kit.label(button, UDim2.fromOffset(24, 24), UDim2.new(1, 4, 0, -4), 16)
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Kit.Colors.Red
	badge.TextWrapped = false
	badge.Visible = false
	Kit.corner(badge, 12)
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Thickness = 2
	ring.Color = Color3.new(1, 1, 1)
	ring.Parent = badge

	return { button = button, image = imageLabel, icon = iconLabel, name = nameLabel, badge = badge, setIcon = setIcon }
end

-- Fait battre un bouton (son échelle « Press ») ; renvoie de quoi lancer ou arrêter.
function Kit.pulse(button: GuiObject, size: number): (on: boolean) -> ()
	local scale = button:FindFirstChild("Press") :: UIScale
	local tween = TweenService:Create(
		scale,
		TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = size }
	)
	return function(on: boolean)
		if on then
			if tween.PlaybackState ~= Enum.PlaybackState.Playing then
				tween:Play()
			end
		else
			tween:Cancel()
			scale.Scale = 1
		end
	end
end

-- Un compteur qui vient de monter « saute » un instant.
function Kit.jump(label: GuiObject)
	local scale = label:FindFirstChild("Jump") :: UIScale?
	if not scale then
		local made = Instance.new("UIScale")
		made.Name = "Jump"
		made.Parent = label
		scale = made
	end
	local jump = scale :: UIScale
	jump.Scale = 1.18
	TweenService:Create(jump, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Barre de progression ; `set` attend une valeur de 0 à 1.
function Kit.bar(parent: Instance, size: UDim2, position: UDim2, color: Color3): (Frame, (number) -> ())
	local back = Instance.new("Frame")
	back.Size = size
	back.Position = position
	back.BackgroundColor3 = Color3.fromRGB(20, 18, 36)
	back.BorderSizePixel = 0
	back.Parent = parent
	Kit.corner(back, 6)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = back
	Kit.corner(fill, 6)
	return back, function(value: number)
		fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		fill.Visible = value > 0
	end
end

return Kit
