--!strict
-- Le menu « Paramètres » : qui peut venir sur sa planète et dans son observatoire, et l'échange
-- automatique des arbres. Le serveur enregistre les choix (et renvoie les visiteurs qui n'ont
-- plus le droit d'être là).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guests = require(Shared.Game.Guests)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local SettingsPage = {}

function SettingsPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}

	table.insert(rows, { key = "treesTitle", title = Locale.text("settings.trees") })
	local on = data.autoSwap == true
	table.insert(rows, {
		key = "autoSwap",
		title = Locale.text("settings.autoSwap"),
		detail = Locale.text("settings.autoSwap.desc"),
		accent = if on then Kit.Colors.Green else nil,
		buttons = {
			{
				text = Locale.text(if on then "settings.on" else "settings.off"),
				color = if on then Kit.Colors.Green else Kit.Colors.Grey,
				run = function()
					ClientState.send("setAutoSwap", not on)
				end,
			},
		},
	})

	table.insert(rows, { key = "visitsTitle", title = Locale.text("settings.visits") })
	for _, setting in Guests.Settings do
		local chosen = data.guests == setting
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
	return { title = Locale.text("settings.title"), rows = rows }
end

return SettingsPage
