--!strict
-- Le cadeau du jour et la série de connexions (chantier 5).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyConfig = require(Shared.Config.DailyConfig)
local Daily = require(Shared.Game.Daily)
local Economy = require(Shared.Game.Economy)
local PlayerData = require(Shared.Game.PlayerData)
local Unlocks = require(Shared.Game.Unlocks)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Cadeau du jour")

local DAY = DailyConfig.DaySeconds
local START = 20000 * DAY + 3600 -- un jour quelconque, à 1 h du matin UTC

suite:test("le premier cadeau : jour 1, des pièces, une seule fois par jour", function()
	local sim = Helpers.newSim()
	local data = sim.data
	check(Daily.available(data, START), "pas de cadeau pour une nouvelle partie")
	check(Daily.taken(data) == 0, "cadeaux pris avant le premier")
	check(Daily.current(data, START) == 1, "le premier cadeau n'est pas le jour 1")
	local expected = (DailyConfig.Gifts[1].Coins or 0) * Economy.creatureValue(data)
	local before = data.coins
	check(sim:claimDaily(START), "cadeau refusé")
	check(data.coins - before == expected, `pièces : {data.coins - before} au lieu de {expected}`)
	check(data.daily.streak == 1 and data.daily.day == Daily.today(START), "série mal gardée")
	check(not sim:claimDaily(START + 3 * 3600), "deux cadeaux le même jour")
	check(not Daily.available(data, START + 20 * 3600), "cadeau prêt avant minuit")
	local claimed = false
	for _, event in sim:drain() do
		if event.type == "dailyClaimed" then
			claimed = event.streak == 1 and event.coins == expected and event.boost == 0
		end
	end
	check(claimed, "le client n'est pas prévenu")
end)

suite:test("le lendemain le cadeau suivant ; un jour manqué ne fait rien perdre", function()
	local sim = Helpers.newSim()
	local data = sim.data
	check(sim:claimDaily(START), "jour 1")
	check(Daily.available(data, START + DAY), "rien le lendemain")
	check(Daily.current(data, START + DAY) == 2, "pas le jour 2 le lendemain")
	check(sim:claimDaily(START + DAY), "jour 2 refusé")
	check(Daily.taken(data) == 2, "cadeaux pris mal comptés")
	check(data.boost == DailyConfig.Gifts[2].Boost, "le jour 2 donne du boost")
	-- Trois jours plus tard : deux jours manqués, le joueur reprend au jour 3.
	local later = START + 4 * DAY
	check(Daily.current(data, later) == 3, "un jour manqué fait perdre la suite")
	check(sim:claimDaily(later), "cadeau refusé après un jour manqué")
	check(Daily.taken(data) == 3, "cadeau du jour 3 pas compté")
end)

suite:test("le 7e jour : le grand cadeau, puis un nouveau tour", function()
	local sim = Helpers.newSim()
	local data = sim.data
	for day = 0, 6 do
		data.boost = 0
		check(sim:claimDaily(START + day * DAY), `jour {day + 1} refusé`)
	end
	local seventh = DailyConfig.Gifts[7]
	check(data.daily.streak == 7, "série de 7")
	check(data.boost == seventh.Boost, "boost du 7e jour")
	check(Daily.index(8) == 1 and Daily.index(14) == 7 and Daily.index(15) == 1, "tour des cadeaux")
	check(sim:claimDaily(START + 7 * DAY), "jour 8 refusé")
	check(data.daily.streak == 8, "les cadeaux pris continuent de compter après 7")
	check(Daily.gift(data.daily.streak) == DailyConfig.Gifts[1], "le 8e jour n'est pas le cadeau du jour 1")
end)

suite:test("les cadeaux suivent la planète, chaque jour donne quelque chose", function()
	for index, gift in DailyConfig.Gifts do
		check((gift.Coins or 0) > 0 or (gift.Boost or 0) > 0, `jour {index} vide`)
	end
	local data = PlayerData.template()
	PlayerData.migrate(data)
	local early = Daily.coins(data, DailyConfig.Gifts[1])
	data.planet = 3
	check(Daily.coins(data, DailyConfig.Gifts[1]) > early, "plus de pièces plus loin")
end)

suite:test("annonces après le tutoriel ; une ancienne sauvegarde reçoit un compteur vide", function()
	local data = PlayerData.template()
	check(not Unlocks.announcements(data), "annoncé pendant le tutoriel")
	data.tutorial = 6
	check(Unlocks.announcements(data), "pas annoncé après le tutoriel")
	local old = PlayerData.template()
	;(old :: any).daily = nil
	PlayerData.migrate(old)
	check(old.daily.day == 0 and old.daily.streak == 0, "série manquante")
	check(Daily.available(old, START), "pas de cadeau pour une ancienne partie")
end)

return suite
