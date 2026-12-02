--!strict
-- Effets des moments forts, par-dessus le jeu : flash blanc et secousse au décollage,
-- confettis quand une planète est terminée. La secousse est lue par la caméra (PlanetCamera).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Effects = {}

local gui = Instance.new("ScreenGui")
gui.Name = "Effects"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20 -- au-dessus des fenêtres et des cartes
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local flashFrame = Instance.new("Frame")
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.Parent = gui

-- Un éclair blanc qui s'efface.
function Effects.flash(seconds: number?)
	flashFrame.BackgroundTransparency = 0.05
	TweenService:Create(
		flashFrame,
		TweenInfo.new(seconds or 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	):Play()
end

-- Secousse : force de départ (en studs), qui diminue jusqu'à zéro.
local shakeStart, shakeLength, shakePower = 0, 0, 0
function Effects.shake(power: number, seconds: number)
	shakeStart, shakeLength, shakePower = os.clock(), seconds, power
end

-- Le décalage à ajouter à la caméra à cet instant (identité sans secousse).
function Effects.shakeOffset(): CFrame
	local elapsed = os.clock() - shakeStart
	if elapsed >= shakeLength then
		return CFrame.identity
	end
	local power = shakePower * (1 - elapsed / shakeLength)
	local t = elapsed * 38
	return CFrame.new(math.sin(t) * power, math.cos(t * 1.3) * power * 0.7, 0)
end

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 205, 50),
	Color3.fromRGB(72, 190, 90),
	Color3.fromRGB(70, 160, 240),
	Color3.fromRGB(190, 120, 255),
	Color3.fromRGB(255, 150, 210),
}

-- Des confettis qui tombent du haut de l'écran ; `count` petits papiers.
function Effects.confetti(count: number?)
	for _ = 1, count or 70 do
		local paper = Instance.new("Frame")
		paper.BorderSizePixel = 0
		paper.AnchorPoint = Vector2.new(0.5, 0.5)
		paper.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		paper.BackgroundColor3 = CONFETTI_COLORS[math.random(#CONFETTI_COLORS)]
		local x = math.random()
		paper.Position = UDim2.fromScale(x, -0.05 - math.random() * 0.25)
		paper.Rotation = math.random(0, 360)
		paper.Parent = gui
		local fall = 1.8 + math.random() * 1.4
		TweenService:Create(paper, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.25, 1.08),
			Rotation = paper.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(fall, function()
			paper:Destroy()
		end)
	end
end

return Effects
