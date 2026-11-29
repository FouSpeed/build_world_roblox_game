--!strict
-- Rythme de jeu, mesuré avec le joueur automatique de Bot.
-- Objectifs : première machine en moins de 10 minutes, Terre en 45 à 60 minutes, arbres,
-- animaux et compétences compris.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local PlayerData = require(Shared.Game.PlayerData)

local Bot = require(script.Parent.Bot)
local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Rythme de jeu")

local earth: { Bot.Result } = {}
-- Trois parties avec des tirages différents.
local function earthResults(): { Bot.Result }
	if #earth == 0 then
		for _, seed in { 42, 7, 2026 } do
			table.insert(earth, Bot.play(PlayerData.template(), { seed = seed }))
		end
	end
	return earth
end

suite:test("première machine automatique en moins de 10 minutes", function()
	local lines = {}
	for _, result in earthResults() do
		check(result.firstMachine < 8, `première machine à {result.firstMachine} min`)
		table.insert(lines, string.format("%.1f", result.firstMachine))
	end
	return table.concat(lines, ", ") .. " minutes"
end)

suite:test("la Terre se termine en 45 à 60 minutes, arbres, animaux et compétences compris", function()
	local lines = {}
	for _, result in earthResults() do
		local text = string.format(
			"%.1f minutes (%d achats, %d arbres, %d œufs, %d points)",
			result.finished,
			result.purchases,
			result.trees,
			result.eggs,
			result.skills
		)
		check(result.finished >= 45 and result.finished <= 60, text)
		check(result.trees > 5 and result.eggs > 0 and result.skills > 15, "le joueur automatique n'utilise pas tout")
		table.insert(lines, text)
	end
	return table.concat(lines, " ; ")
end)

suite:test("un joueur lent ou rapide garde un rythme proche (information)", function()
	local lines = {}
	for _, efficiency in { 0.35, 0.9 } do
		local result = Bot.play(PlayerData.template(), { efficiency = efficiency })
		check(result.finished < 75, `efficacité {efficiency} : {result.finished} min`)
		table.insert(lines, string.format("efficacité %.2f : %.1f minutes", efficiency, result.finished))
	end
	return table.concat(lines, ", ")
end)

suite:test("sans dépenser ses points, la Terre reste finissable (information)", function()
	local result = Bot.play(PlayerData.template(), { noSkills = true })
	check(result.finished < 90, `{result.finished} min`)
	return string.format("%.1f minutes", result.finished)
end)

suite:test("sans graines ni œufs, la Terre reste finissable (information)", function()
	local result = Bot.play(PlayerData.template(), { machinesOnly = true })
	check(result.finished < 90, `{result.finished} min`)
	return string.format("%.1f minutes, %d arbres venus des graines tombées", result.finished, result.trees)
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

suite:test("la Roche avec toutes les améliorations de l'Humus (information)", function()
	local data = PlayerData.template()
	data.rebirths = 1
	data.crystals = 1
	PlayerData.startPlanet(data, 2)
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		data.upgrades[upgrade.Key] = PlanetUpgradeConfig.MaxLevel
	end
	local result = Bot.play(data)
	check(result.finished > 30, `Roche en {result.finished} min`)
	return string.format("%.1f minutes", result.finished)
end)

return suite
