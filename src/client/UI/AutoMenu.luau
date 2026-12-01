--!strict
-- La fenêtre du mode Auto, une fois débloqué : le joueur choisit ce que son personnage fait
-- tout seul (poser les blocs, les feuilles et le composteur, les créatures ou tout), ou l'arrête.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Autopilot = require(Shared.Game.Autopilot)
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type AutoMenu = {
	-- `current` : le mode en marche, nil s'il est arrêté.
	open: (self: AutoMenu, current: string?) -> (),
	close: (self: AutoMenu) -> (),
}

local AutoMenu = {}

-- `choose(mode)` : un mode choisi, ou nil pour arrêter.
function AutoMenu.new(choose: (string?) -> ()): AutoMenu
	local gui = Kit.screen("AutoMenu", 4)
	local root = Kit.root(gui)
	local panel = Kit.frame(root, UDim2.fromOffset(470, 330), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.BackgroundTransparency = 0.02
	panel.Visible = false

	local title = Kit.label(panel, UDim2.new(1, -80, 0, 36), UDim2.fromOffset(20, 12), 28)
	title.Text = Locale.text("auto.menu.title")
	title.TextColor3 = Kit.Colors.Coins

	local function close()
		panel.Visible = false
	end
	local closeButton = Kit.button(panel, UDim2.fromOffset(46, 46), UDim2.new(1, -56, 0, 10), Kit.Colors.Red, close)
	closeButton.Text = "✕"

	-- Les quatre choix, deux par ligne.
	local buttons: { [string]: TextButton } = {}
	for index, mode in Autopilot.Modes do
		local column = (index - 1) % 2
		local line = (index - 1) // 2
		local button = Kit.button(
			panel,
			UDim2.fromOffset(205, 80),
			UDim2.fromOffset(20 + column * 225, 62 + line * 92),
			Kit.Colors.Blue,
			function()
				close()
				choose(mode)
			end
		)
		button.Text = Locale.text(`auto.mode.{mode}`)
		button.TextSize = 21
		button.TextWrapped = true
		buttons[mode] = button
	end

	local stop = Kit.button(panel, UDim2.new(1, -40, 0, 56), UDim2.fromOffset(20, 252), Kit.Colors.Red, function()
		close()
		choose(nil)
	end)
	stop.Text = Locale.text("auto.menu.stop")
	stop.TextSize = 22

	return {
		open = function(_, current: string?)
			for mode, button in buttons do
				button.BackgroundColor3 = if mode == current then Kit.Colors.Green else Kit.Colors.Blue
			end
			stop.Visible = current ~= nil
			panel.Visible = true
		end,
		close = function(_)
			close()
		end,
	}
end

return AutoMenu
