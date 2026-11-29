--!strict
-- Rythme de jeu, mesuré avec le joueur automatique de Bot.
-- Objectifs : première machine en moins de 10 minutes, Terre en 45 à 60 minutes, arbres,
-- animaux et compétences compris.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local PlanetGenerator = require(Shared.Planet.PlanetGenerator)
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
		if upgrade.Resource == "humus" then
			data.upgrades[upgrade.Key] = PlanetUpgradeConfig.MaxLevel
		end
	end
	local result = Bot.play(data)
	check(result.finished > 30, `Roche en {result.finished} min`)
	return string.format("%.1f minutes", result.finished)
end)

-- Deux parties enchaînées depuis la Terre, avec cristaux, compétences, animaux et reliques
-- gardés, sans les améliorations des planètes : minutes de chaque planète, en moyenne.
local CHAINED = 9
local chained: { number } = {}
local function chainTimes(): { number }
	if #chained == 0 then
		local seeds = { 42, 2026 }
		local totals = table.create(CHAINED, 0)
		for _, seed in seeds do
			for planet, result in Bot.chain(CHAINED, { seed = seed }) do
				totals[planet] += result.finished / #seeds
			end
		end
		chained = totals
	end
	return chained
end

suite:test("Désert, Océan et glace et Lave : environ 1 h, 1 h 10 et 1 h 20", function()
	local totals = chainTimes()
	local text = string.format(
		"Terre %.1f, Roche %.1f, Désert %.1f, Océan %.1f, Lave %.1f minutes",
		table.unpack(totals, 1, 5)
	)
	check(totals[3] >= 52 and totals[3] <= 68, text)
	check(totals[4] >= 62 and totals[4] <= 78, text)
	check(totals[5] >= 72 and totals[5] <= 90, text)
	check(totals[3] < totals[4] and totals[4] < totals[5], text)
	return text
end)

suite:test("planètes générées : proches de la durée visée, atout compris", function()
	local totals = chainTimes()
	local lines = {}
	for planet = 6, CHAINED do
		local wanted = PlanetGenerator.minutes(planet)
		local perk = PlanetCatalog.get(planet).Perk
		local text = string.format("planète %d (%s) %.1f min pour %d", planet, perk, totals[planet], wanted)
		-- Un atout de recyclage accélère la construction d'un quart au plus.
		check(totals[planet] >= wanted * 0.68 and totals[planet] <= wanted * 1.25, text)
		table.insert(lines, text)
	end
	return table.concat(lines, ", ")
end)

return suite
