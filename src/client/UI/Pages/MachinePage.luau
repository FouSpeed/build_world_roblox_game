--!strict
-- « Mes machines » : placer celles du sac, reprendre celles qui sont posées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local MachinePage = {}

function MachinePage.page(place: (id: number) -> ()): Window.Page
	local planetKey = PlanetCatalog.get(ClientState.data.planet).Key
	local rows: { Window.Row } = {}
	local stored = 0
	for _, machine in ClientState.data.machines do
		local id = machine.id
		local inBag = machine.tile == 0
		if inBag then
			stored += 1
		end
		local buttons: { Window.Button } = {
			{
				text = Locale.text(if inBag then "button.put" else "button.pickup"),
				color = if inBag then Kit.Colors.Green else Kit.Colors.Blue,
				run = function()
					if inBag then
						place(id)
					else
						ClientState.send("pickUpMachine", id)
					end
				end,
			},
		}
		if inBag then
			-- Le serveur choisit la tuile, près des arbres ; le menu reste ouvert.
			table.insert(buttons, {
				text = Locale.text("button.autoPut"),
				color = Kit.Colors.Orange,
				run = function()
					ClientState.send("autoPlaceMachine", id)
				end,
			})
		end
		table.insert(rows, {
			key = tostring(id),
			title = `{Locale.machineName(machine.kind, planetKey)} · {Locale.text("machine.level", { n = machine.level })}`,
			detail = Locale.text(if inBag then "menu.stored" else "menu.placed"),
			buttons = buttons,
		})
	end
	if stored == 0 and #ClientState.data.machines <= 1 then
		table.insert(rows, { title = "", detail = Locale.text("menu.empty") })
	end
	return { title = Locale.text("menu.title"), rows = rows }
end

return MachinePage
