--!strict
-- Un socle de l'observatoire : la relique qu'il porte et celles qu'on peut y poser. Le
-- serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RelicConfig = require(Shared.Config.RelicConfig)
local Relics = require(Shared.Game.Relics)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local PedestalPage = {}

local function planetName(planet: number): string
	return Locale.text(`planet.{PlanetCatalog.Planets[planet].Key}`)
end

-- `done` : appelé quand le joueur a posé ou retiré une relique.
function PedestalPage.page(planet: number, done: () -> ()): Window.Page
	local data = ClientState.data
	local here = Relics.on(data, planet)
	local rows: { Window.Row } = {}

	for _, relic in RelicConfig.Relics do
		local key = relic.Key
		local level = Relics.level(data, key)
		if level < 1 then
			continue
		end
		local detail = Locale.relicBonus(key, Relics.bonusAt(level))
		local elsewhere = Relics.placedOn(data, key)
		local button: Window.Button
		if key == here then
			detail ..= `\n{Locale.text("pedestal.here")}`
			button = {
				text = Locale.text("button.remove"),
				color = Kit.Colors.Orange,
				run = function()
					ClientState.send("removeRelic", planet)
					done()
				end,
			}
		else
			if elsewhere then
				detail ..= `\n{Locale.text("pedestal.elsewhere", { planet = planetName(elsewhere) })}`
			end
			button = {
				text = Locale.text(if elsewhere then "button.move" else "button.place"),
				color = Kit.Colors.Green,
				run = function()
					ClientState.send("placeRelic", planet, key)
					done()
				end,
			}
		end
		local row: Window.Row = {
			key = key,
			title = Locale.relicName(key, level),
			detail = detail,
			accent = relic.Color,
			buttons = { button },
		}
		-- La relique posée ici en premier.
		table.insert(rows, if key == here then 1 else #rows + 1, row)
	end

	if #rows == 0 then
		table.insert(rows, { title = "", detail = Locale.text("pedestal.empty") })
	end
	table.insert(rows, { key = "how", title = "", detail = Locale.text("pedestal.how") })
	return { title = Locale.text("pedestal.title", { planet = planetName(planet) }), rows = rows }
end

return PedestalPage
