--!strict
-- La fenêtre du mode Auto : le joueur choisit ce que son personnage fait tout seul (poser les
-- blocs, les feuilles et le composteur, les créatures ou tout), ou l'arrête. Les créatures sont
-- gratuites avec le favori et le 👍 ; le reste demande le pass « auto », vendu ici.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Autopilot = require(Shared.Game.Autopilot)
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)
local StorePage = require(script.Parent.Pages.StorePage)

export type AutoMenu = {
	-- `current` : le mode en marche, nil s'il est arrêté ; `liked` et `pass` : voir
	-- Autopilot.allowed.
	open: (self: AutoMenu, current: string?, liked: boolean, pass: boolean) -> (),
	close: (self: AutoMenu) -> (),
}

local AutoMenu = {}

-- `choose(mode)` : un mode choisi, ou nil pour arrêter. `unlock()` : demander le favori et le 👍.
function AutoMenu.new(choose: (string?) -> (), unlock: () -> ()): AutoMenu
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

	local liked, owned = false, false
	local offer: () -> () = function() end

	-- Un mode permis se lance ; sinon on montre comment l'obtenir.
	local function pick(mode: string)
		close()
		if Autopilot.allowed(mode, liked, owned) then
			choose(mode)
		elseif mode == Autopilot.FreeMode then
			unlock()
		else
			offer()
		end
	end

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
				pick(mode)
			end
		)
		button.TextSize = 21
		button.TextWrapped = true
		buttons[mode] = button
	end

	local buy = Kit.button(panel, UDim2.new(1, -40, 0, 56), UDim2.fromOffset(20, 252), Kit.Colors.Green, function()
		close()
		offer()
	end)
	buy.TextSize = 22

	local stop = Kit.button(panel, UDim2.new(1, -40, 0, 56), UDim2.fromOffset(20, 252), Kit.Colors.Red, function()
		close()
		choose(nil)
	end)
	stop.Text = Locale.text("auto.menu.stop")
	stop.TextSize = 22

	return {
		open = function(_, current: string?, nowLiked: boolean, pass: boolean)
			liked, owned = nowLiked, pass
			for mode, button in buttons do
				local text = Locale.text(`auto.mode.{mode}`)
				local allowed = Autopilot.allowed(mode, liked, owned)
				if not allowed then
					text ..= "\n" .. Locale.text(if mode == Autopilot.FreeMode then "auto.menu.free" else "auto.menu.locked")
				end
				button.Text = text
				button.BackgroundColor3 = if mode == current
					then Kit.Colors.Green
					elseif allowed then Kit.Colors.Blue
					else Kit.Colors.Grey
			end
			local y = 252
			buy.Visible = not pass
			if not pass then
				local sale = StorePage.buyButton("auto")
				offer = sale.run
				buy.Text = Locale.text("auto.menu.buy", { price = sale.text })
				buy.BackgroundColor3 = sale.color
				y += 64
			end
			stop.Visible = current ~= nil
			stop.Position = UDim2.fromOffset(20, y)
			if current then
				y += 64
			end
			panel.Size = UDim2.fromOffset(470, y + 14)
			panel.Visible = true
		end,
		close = function(_)
			close()
		end,
	}
end

return AutoMenu
