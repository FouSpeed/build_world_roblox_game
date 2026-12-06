--!strict
-- Le bandeau d'un événement de planète : l'annonce et le temps qui reste, le bouton « Y aller »
-- tant que le joueur n'y est pas, puis quoi faire sur place (et la vie du boss).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type EventBanner = {
	-- `state` : l'événement (voir EventView) ; `here` : le joueur est sur place ; `shifted` : la
	-- pluie de comètes occupe la place habituelle.
	update: (self: EventBanner, state: any, here: boolean, shifted: boolean) -> (),
}

local EventBanner = {}

-- Sur place, le bandeau est plus petit et plus haut, pour ne pas cacher ce qui se passe.
local TOP = 160
local TOP_THERE = 106
local LOWER = 272
local TALL, SHORT = 104, 74

local function clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

function EventBanner.new(go: () -> ()): EventBanner
	local gui = Kit.screen("PlanetEvent", 2)
	local root = Kit.root(gui)
	local panel = Kit.frame(root, UDim2.fromOffset(440, 104), UDim2.new(0.5, 0, 0, TOP), Vector2.new(0.5, 0))
	panel.BackgroundColor3 = Color3.fromRGB(34, 84, 66)
	panel.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 205, 70)
	stroke.Thickness = 3
	stroke.Parent = panel
	local title = Kit.label(panel, UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 6), 26)
	title.TextColor3 = Color3.fromRGB(255, 225, 120)
	local button = Kit.button(panel, UDim2.fromOffset(240, 46), UDim2.new(0.5, -120, 0, 50), Kit.Colors.Green, go)
	button.Text = Locale.text("event.button")
	local detail = Kit.label(panel, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 48), 20)
	detail.TextColor3 = Kit.Colors.Soft
	local life, setLife = Kit.bar(panel, UDim2.new(1, -40, 0, 16), UDim2.fromOffset(20, 50), Color3.fromRGB(240, 80, 80))

	return {
		update = function(_, state: any, here: boolean, shifted: boolean)
			panel.Visible = state ~= nil
			if not state then
				return
			end
			local on = here and state.started
			panel.Position = UDim2.new(0.5, 0, 0, if shifted then LOWER elseif on then TOP_THERE else TOP)
			panel.Size = UDim2.fromOffset(440, if on then SHORT else TALL)
			title.Text = Locale.text(`event.{state.name}.{if on then "fight" else "coming"}`, {
				planet = Locale.planetName(state.planet),
				time = clock(state.left),
			})
			button.Visible = not here
			-- La consigne du boss jusqu'au premier coup, puis sa vie.
			local fighting = on and state.kind == "boss" and state.hp < state.health
			detail.Visible = on and not fighting
			life.Visible = fighting
			if on then
				-- Trésor : chaud ou froid, puis « creuse » une fois la croix trouvée.
				local key = "near"
				if state.name == "treasure" then
					key = if next(state.pieces) then "found" else `heat{state.heat}`
				elseif state.name == "tide" and state.high then
					key = "high"
				elseif state.name == "crystals" and state.phase then
					key = state.phase -- « écoute » ou « à toi »
				end
				detail.Text = Locale.text(`event.{state.name}.{key}`, {
					n = state.caught,
					total = state.total,
					p = state.progress,
					len = state.length,
					round = state.round,
				})
				if fighting then
					setLife(state.hp / math.max(1, state.health))
				end
			end
		end,
	}
end

return EventBanner
