--!strict
-- Voyage rapide : trois petits boutons, sous la boutique, pour aller tout de suite sur l'île, à
-- l'observatoire ou sur sa planète, sans passer par les portails. Le lieu où l'on est est grisé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type TravelBar = {
	-- `here` : "island", "observatory", "planet" (sa planète en cours) ou "" (ailleurs).
	-- `observatory` : montrer le bouton de l'observatoire.
	update: (self: TravelBar, here: string, visible: boolean, observatory: boolean) -> (),
	-- Le haut du panneau, sous la colonne de gauche du HUD (boost, créature recherchée).
	place: (self: TravelBar, top: number) -> (),
}

local TravelBar = {}

local PLACES = {
	{ key = "island", icon = "🏝️", color = Color3.fromRGB(60, 160, 120) },
	{ key = "observatory", icon = "🔭", color = Color3.fromRGB(90, 90, 200) },
	{ key = "planet", icon = "🪐", color = Color3.fromRGB(200, 120, 50) },
}

function TravelBar.new(go: (place: string) -> ()): TravelBar
	local gui = Kit.screen("Travel", 1)
	local root = Kit.root(gui)
	local panel = Kit.frame(root, UDim2.fromOffset(190, 84), UDim2.fromOffset(10, 266))
	local title = Kit.label(panel, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 3), 18)
	title.Text = Locale.text("travel.title")
	title.TextColor3 = Kit.Colors.Soft

	local buttons: { [string]: TextButton } = {}
	for index, place in PLACES do
		local button = Kit.button(panel, UDim2.fromOffset(54, 50), UDim2.fromOffset(8 + (index - 1) * 60, 28), place.color, function()
			go(place.key)
		end)
		button.Text = place.icon
		button.TextSize = 30
		buttons[place.key] = button
	end

	local bar: TravelBar
	bar = {
		update = function(_, here: string, visible: boolean, observatory: boolean)
			panel.Visible = visible
			-- L'observatoire n'est proposé qu'une fois qu'il a quelque chose à montrer.
			local index = 0
			for _, place in PLACES do
				local button = buttons[place.key]
				button.Visible = observatory or place.key ~= "observatory"
				if button.Visible then
					button.Position = UDim2.fromOffset(8 + index * 60, 28)
					index += 1
				end
				local current = place.key == here
				button.Active = not current
				button.AutoButtonColor = not current
				button.BackgroundColor3 = if current then Kit.Colors.Grey else place.color
			end
			panel.Size = UDim2.fromOffset(10 + index * 60, 84)
		end,
		place = function(_, top: number)
			panel.Position = UDim2.fromOffset(10, top)
		end,
	}
	return bar
end

return TravelBar
