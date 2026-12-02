--!strict
-- Briques de l'interface : gros boutons, textes lisibles et mise à l'échelle selon la
-- taille de l'écran (téléphone d'abord).

local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)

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
