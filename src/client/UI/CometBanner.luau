--!strict
-- Le bandeau de la pluie de comètes : l'annonce avec son compte à rebours, puis la pluie en
-- cours, avec le bouton « Aller sur l'île » tant que le joueur n'y est pas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type CometBanner = {
	-- `phase` : "idle", "warning" ou "shower" ; `left` : secondes avant la fin de la phase.
	set: (self: CometBanner, phase: string, left: number) -> (),
	-- Chaque image : le compte à rebours, et le bouton caché sur l'île.
	update: (self: CometBanner, dt: number, onIsland: boolean, caught: number?) -> (),
}

local CometBanner = {}

local function clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

function CometBanner.new(goIsland: () -> ()): CometBanner
	local gui = Kit.screen("Comets", 2)
	local root = Kit.root(gui)
	local panel = Kit.frame(root, UDim2.fromOffset(440, 104), UDim2.new(0.5, 0, 0, 160), Vector2.new(0.5, 0))
	panel.BackgroundColor3 = Color3.fromRGB(70, 40, 120)
	panel.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 205, 70)
	stroke.Thickness = 3
	stroke.Parent = panel
	local title = Kit.label(panel, UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 6), 28)
	title.TextColor3 = Color3.fromRGB(255, 225, 120)
	local button = Kit.button(panel, UDim2.fromOffset(240, 46), UDim2.new(0.5, -120, 0, 50), Kit.Colors.Green, goIsland)
	button.Text = Locale.text("comets.go")
	local detail = Kit.label(panel, UDim2.new(1, -20, 0, 46), UDim2.fromOffset(10, 50), 22)
	detail.TextColor3 = Kit.Colors.Soft

	local phase, left = "idle", 0

	local banner: CometBanner
	banner = {
		set = function(_, newPhase: string, newLeft: number)
			phase, left = newPhase, newLeft
			panel.Visible = phase ~= "idle"
		end,

		update = function(_, dt: number, onIsland: boolean, caught: number?)
			if phase == "idle" then
				return
			end
			left -= dt
			title.Text = Locale.text(if phase == "warning" then "comets.warning" else "comets.shower", { time = clock(left) })
			button.Visible = not onIsland
			detail.Visible = onIsland
			detail.Text = if phase == "warning"
				then Locale.text("comets.wait")
				else Locale.text("comets.catch", { n = caught or 0 })
		end,
	}
	return banner
end

return CometBanner
