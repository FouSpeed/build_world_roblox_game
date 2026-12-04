--!strict
-- Le Sommaire : ses points, ses textes et ses cadenas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guide = require(Shared.Game.Guide)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Sommaire")

suite:test("14 points, chacun avec ses textes", function()
	check(#Guide.entries == 14, `{#Guide.entries} points`)
	for number, entry in Guide.entries do
		for _, part in { "name", "sum", "s1", "s2", "s3", "body" } do
			check(Locale.tables.fr[`guide.{entry.key}.{part}`], `texte manquant : guide.{entry.key}.{part}`)
		end
		if entry.unlocked then
			check(Locale.tables.fr[`guide.{entry.key}.locked`], `indice manquant : {entry.key}`)
		end
		local found, position = Guide.get(entry.key)
		check(found == entry and position == number, `numéro de {entry.key}`)
	end
end)

local function locked(data: any): string
	local keys = {}
	for _, entry in Guide.entries do
		if not Guide.isOpen(data, entry) then
			table.insert(keys, entry.key)
		end
	end
	return table.concat(keys, " ")
end

suite:test("une nouvelle partie : quatre points sous cadenas, qui s'ouvrent un à un", function()
	local data = Helpers.newSim().data
	check(locked(data) == "skills relics rebirth offline", `au début : {locked(data)}`)
	data.xp = 1000
	check(locked(data) == "relics rebirth offline", `avec un niveau : {locked(data)}`)
	data.eggsTotal = 1
	check(locked(data) == "relics rebirth", `avec un animal : {locked(data)}`)
	data.bestPlanet = 2
	check(locked(data) == "", `après le décollage : {locked(data)}`)
end)

return suite
