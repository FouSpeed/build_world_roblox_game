--!strict
-- Le menu « Paramètres » : qualité de l'affichage, qui peut venir sur sa planète et dans son
-- observatoire, et l'échange automatique des arbres. Le serveur enregistre les choix (et renvoie les visiteurs qui n'ont
-- plus le droit d'être là).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guests = require(Shared.Game.Guests)
local Quality = require(Shared.Game.Quality)
local Locale = require(Shared.Locale)

local Audio = require(script.Parent.Parent.Parent.Audio)
local ClientState = require(script.Parent.Parent.Parent.ClientState)
local GraphicsQuality = require(script.Parent.Parent.Parent.GraphicsQuality)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local SettingsPage = {}

function SettingsPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}

	-- Qualité de l'affichage : deux boutons, celui choisi en vert.
	table.insert(rows, { key = "displayTitle", title = Locale.text("settings.display") })
	local level = GraphicsQuality.level()
	local qualityButtons = {}
	for _, choice in Quality.Levels do
		local chosen = level == choice
		table.insert(qualityButtons, {
			text = Locale.text(`quality.{choice}`),
			color = if chosen then Kit.Colors.Green else Kit.Colors.Grey,
			run = function()
				GraphicsQuality.set(choice)
			end,
		})
	end
	table.insert(rows, {
		key = "quality",
		title = Locale.text("settings.quality"),
		detail = Locale.text(`settings.quality.{GraphicsQuality.device()}`),
		buttons = qualityButtons,
	})

	-- Son : musique et bruitages, chacun activé ou coupé.
	table.insert(rows, { key = "soundTitle", title = Locale.text("settings.sound") })
	for _, kind in { "music", "effects" } do
		local playing = not Audio.muted(kind)
		table.insert(rows, {
			key = kind,
			title = Locale.text(`settings.{kind}`),
			detail = Locale.text(`settings.{kind}.desc`),
			accent = if playing then Kit.Colors.Green else nil,
			buttons = {
				{
					text = Locale.text(if playing then "settings.on" else "settings.off"),
					color = if playing then Kit.Colors.Green else Kit.Colors.Grey,
					run = function()
						Audio.setMuted(kind, playing)
					end,
				},
			},
		})
	end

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
