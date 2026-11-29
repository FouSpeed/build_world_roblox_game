--!strict
-- Le menu « Visites » : qui peut venir sur sa planète et dans son observatoire. Le serveur
-- enregistre le choix et renvoie ceux qui n'ont plus le droit d'être là.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guests = require(Shared.Game.Guests)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local GuestPage = {}

function GuestPage.page(): Window.Page
	local rows: { Window.Row } = {}
	for _, setting in Guests.Settings do
		local chosen = ClientState.data.guests == setting
		table.insert(rows, {
			key = setting,
			title = Locale.text(`guests.{setting}`),
			detail = Locale.text(`guests.{setting}.desc`),
			accent = if chosen then Kit.Colors.Green else nil,
			buttons = {
				{
					text = Locale.text(if chosen then "guests.chosen" else "button.choose"),
					color = if chosen then Kit.Colors.Grey else Kit.Colors.Green,
					run = function()
						if not chosen then
							ClientState.send("setGuests", setting)
						end
					end,
				},
			},
		})
	end
	table.insert(rows, { key = "how", title = "", detail = Locale.text("guests.how") })
	return { title = Locale.text("guests.title"), rows = rows }
end

return GuestPage
