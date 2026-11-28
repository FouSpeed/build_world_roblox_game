--!strict
-- Rythme de jeu, mesuré avec le joueur automatique de Bot.
-- Objectifs : première machine en moins de 10 minutes, Terre en 45 à 60 minutes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerData = require(Shared.Game.PlayerData)

local Bot = require(script.Parent.Bot)
local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Rythme de jeu")

local earth: Bot.Result? = nil
local function earthResult(): Bot.Result
	if not earth then
		earth = Bot.play(PlayerData.template())
	end
	return earth :: Bot.Result
end

suite:test("première machine automatique en moins de 10 minutes", function()
	local result = earthResult()
	check(result.firstMachine < 8, `première machine à {result.firstMachine} min`)
	return string.format("%.1f minutes", result.firstMachine)
end)

suite:test("la Terre se termine en 45 à 60 minutes", function()
	local result = earthResult()
	local text = string.format(
		"%.1f minutes, %d achats, %d pièces non dépensées",
		result.finished,
		result.purchases,
		math.floor(result.coinsLeft)
	)
	check(result.finished >= 45 and result.finished <= 60, text)
	return text
end)

suite:test("un joueur lent ou rapide garde un rythme proche (information)", function()
	local lines = {}
	for _, efficiency in { 0.35, 0.9 } do
		local result = Bot.play(PlayerData.template(), efficiency)
		check(result.finished < 75, `efficacité {efficiency} : {result.finished} min`)
		table.insert(lines, string.format("efficacité %.2f : %.1f minutes", efficiency, result.finished))
	end
	return table.concat(lines, ", ")
end)

suite:test("la Roche reste finissable (information)", function()
	local data = PlayerData.template()
	data.rebirths = 1
	data.crystals = 1
	PlayerData.startPlanet(data, 2)
	local result = Bot.play(data)
	check(result.finished < 150, `Roche en {result.finished} min`)
	return string.format("%.1f minutes", result.finished)
end)

return suite
