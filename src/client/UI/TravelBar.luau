--!strict
-- Voyage rapide : le bouton rond « Voyage » ouvre à côté de lui une bulle avec les trois
-- destinations (île, observatoire, planète), pour y aller sans passer par les portails. Le lieu
-- où l'on est est grisé. Un choix ou un deuxième appui referme la bulle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local SIZE = 54 -- le rond d'une destination
local STEP = SIZE + 30 -- la place de son nom, sans toucher le voisin

export type TravelBar = {
	-- Le bouton « Voyage » : ouvre la bulle, ou la referme.
	toggle: (self: TravelBar) -> (),
	-- `here` : "island", "observatory", "planet" (sa planète en cours) ou "" (ailleurs).
	-- `observatory` : montrer le bouton de l'observatoire. Pas `visible` : tout est caché.
	update: (self: TravelBar, here: string, visible: boolean, observatory: boolean) -> (),
}

local TravelBar = {}

local PLACES = {
	{ key = "island", color = Color3.fromRGB(60, 160, 120) },
	{ key = "observatory", color = Color3.fromRGB(90, 90, 200) },
	{ key = "planet", color = Color3.fromRGB(200, 120, 50) },
}

-- La bulle est un enfant du bouton « Voyage » : elle le suit partout.
function TravelBar.new(anchor: GuiButton, go: (place: string) -> ()): TravelBar
	local bubble = Kit.frame(anchor, UDim2.new(), UDim2.new(1, 18, 0.5, 6), Vector2.new(0, 0.5))
	bubble.Name = "TravelBubble"
	bubble.Active = true -- un appui entre deux ronds n'atteint pas la planète
	bubble.Visible = false
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.new(1, 1, 1)
	ring.Transparency = 0.6
	ring.Thickness = 2
	ring.Parent = bubble

	local current = ""
	local buttons: { [string]: Kit.RoundButton } = {}
	for _, place in PLACES do
		local made = Kit.roundButton(
			bubble,
			SIZE,
			"", -- le dessin est posé juste après
			Locale.text(`travel.{place.key}`),
			place.color,
			function()
				if place.key ~= current then
					bubble.Visible = false
					go(place.key)
				end
			end
		)
		Icons.destination(made.image, made.icon, place.key)
		buttons[place.key] = made
	end

	return {
		toggle = function(_)
			bubble.Visible = not bubble.Visible
		end,
		update = function(_, here: string, visible: boolean, observatory: boolean)
			anchor.Visible = visible
			-- Fermée dès qu'une autre action commence, ou qu'on a changé de lieu (portail).
			if not visible or here ~= current then
				bubble.Visible = false
			end
			current = here
			-- L'observatoire n'est proposé qu'une fois qu'il a quelque chose à montrer.
			local index = 0
			for _, place in PLACES do
				local made = buttons[place.key]
				local button = made.button
				button.Visible = observatory or place.key ~= "observatory"
				if button.Visible then
					button.Position = UDim2.fromOffset(18 + index * STEP, 10)
					index += 1
				end
				local there = place.key == here
				button.AutoButtonColor = not there
				button.BackgroundColor3 = if there then Kit.Colors.Grey else place.color
				made.image.ImageTransparency = if there then 0.5 else 0
				made.icon.TextTransparency = if there then 0.5 else 0
			end
			bubble.Size = UDim2.fromOffset(36 + (index - 1) * STEP + SIZE, SIZE + 34)
		end,
	}
end

return TravelBar
