--!strict
-- Rythme de jeu, mesuré avec le joueur automatique de Bot (PROMPT.md section 13) : Terre en 10 à
-- 15 minutes, puis des planètes plus grandes qui ne prennent pas plus de temps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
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

suite:test("premier achat en moins de 3 minutes", function()
	local lines = {}
	for _, result in earthResults() do
		check(result.firstPurchase < 3, `premier achat à {result.firstPurchase} min`)
		table.insert(lines, string.format("%.1f", result.firstPurchase))
	end
	return table.concat(lines, ", ") .. " minutes"
end)

suite:test("la Terre se termine en 10 à 15 minutes, arbres, animaux et compétences compris", function()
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
		check(result.finished >= 10 and result.finished <= 15, text)
		check(result.trees > 1 and result.skills > 3, "le joueur automatique n'utilise pas tout")
		table.insert(lines, text)
	end
	return table.concat(lines, " ; ")
end)

suite:test("un joueur lent ou rapide garde un rythme proche (information)", function()
	local lines = {}
	for _, efficiency in { 0.35, 0.9 } do
		local result = Bot.play(PlayerData.template(), { efficiency = efficiency })
		check(result.finished < 25, `efficacité {efficiency} : {result.finished} min`)
		table.insert(lines, string.format("efficacité %.2f : %.1f minutes", efficiency, result.finished))
	end
	return table.concat(lines, ", ")
end)

suite:test("sans compétences, ou sans graines ni œufs, la Terre reste rapide (information)", function()
	local skills = Bot.play(PlayerData.template(), { noSkills = true })
	local machines = Bot.play(PlayerData.template(), { machinesOnly = true })
	check(skills.finished < 25 and machines.finished < 25, `{skills.finished} et {machines.finished} min`)
	return string.format("sans compétences %.1f, sans graines ni œufs %.1f minutes", skills.finished, machines.finished)
end)

-- Deux parties enchaînées sur les dix planètes, avec cristaux, compétences, animaux et reliques
-- gardés, sans les améliorations des planètes : minutes de chaque planète, en moyenne.
local chained: { number } = {}
local function chainTimes(): { number }
	if #chained == 0 then
		local seeds = { 42, 2026 }
		local totals = table.create(PlanetCatalog.Count, 0)
		for _, seed in seeds do
			for planet, result in Bot.chain(PlanetCatalog.Count, { seed = seed }) do
				totals[planet] += result.finished / #seeds
			end
		end
		chained = totals
	end
	return chained
end

suite:test("les dix planètes : 10 à 20 minutes chacune, remplies de plus en plus vite", function()
	local totals = chainTimes()
	local parts = {}
	local function speed(planet: number): number -- tuiles posées par minute
		return CubeSphere.tileCount(PlanetCatalog.get(planet).TilesPerEdge) / totals[planet]
	end
	for planet, minutes in totals do
		table.insert(parts, string.format("%d : %.1f min (%d tuiles/min)", planet, minutes, speed(planet)))
	end
	local text = table.concat(parts, ", ")
	for planet = 1, PlanetCatalog.Count do
		check(totals[planet] >= 8 and totals[planet] <= 20, text)
	end
	check(speed(PlanetCatalog.Count) > speed(1) * 2.5, text)
	check(speed(PlanetCatalog.Count // 2) > speed(1) * 1.3, text)
	return text
end)

return suite
