--!strict
-- Mesure des premières minutes (phase 8), avec de faux envois à la place de Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Onboarding = require((ServerScriptService :: any).Server.Onboarding)
local PlayerData = require(ReplicatedStorage.Shared.Game.PlayerData)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Mesure des premières minutes")

-- Une partie réduite à ce que regarde la mesure : la sauvegarde et le compte des cases. La
-- Terre commence avec quelques cases déjà posées (`START`), qui ne sont pas des blocs du joueur.
local START = #require(ReplicatedStorage.Shared.Game.Resize).startTiles(1)
local function newGame(): any
	local data = PlayerData.template()
	PlayerData.startPlanet(data, 1)
	return { data = data, surface = { placedCount = #data.tiles, totalCount = 1000 } }
end

-- Un traqueur qui note ses envois : « 3:PremierBloc » ou « PremierePartie30s=1 ».
local function newTracker(): (any, { string })
	local sent = {}
	local tracker = Onboarding.new({
		funnel = function(_, step: number, name: string)
			table.insert(sent, `{step}:{name}`)
		end,
		custom = function(_, name: string, value: number)
			table.insert(sent, `{name}={value}`)
		end,
	})
	return tracker, sent
end

local function player(name: string): any
	return { Name = name }
end

suite:test("les étapes de la première partie partent une fois, dans l'ordre", function()
	local tracker, sent = newTracker()
	local play, who = newGame(), player("A")
	check(START > 0 and START + 1 < 100, `{START} cases de départ`)
	tracker:track(who, play)
	check(#sent == 1 and sent[1] == "1:Arrivee", `arrivée : {table.concat(sent, ", ")}`)
	tracker:track(who, play)
	check(#sent == 1, "arrivée envoyée deux fois")
	-- Un œuf avant le premier bloc : rien après la feuille tant que le bloc manque.
	play.data.leaves = 3
	play.data.eggsTotal = 1
	tracker:track(who, play)
	check(sent[#sent] == "2:PremiereFeuille" and #sent == 2, `avant le bloc : {table.concat(sent, ", ")}`)
	play.surface.placedCount = START + 1
	tracker:track(who, play)
	check(#sent == 5 and sent[5] == "5:PremierOeuf", `après le bloc : {table.concat(sent, ", ")}`)
	play.surface.placedCount = 300
	tracker:track(who, play)
	check(#sent == 7 and sent[7] == "7:Terre25", `30 % : {table.concat(sent, ", ")}`)
	play.surface.placedCount = 1000
	play.data.planet = 2 -- décollage
	tracker:track(who, play)
	check(#sent == 10 and sent[10] == "10:PremierDecollage", `décollage : {table.concat(sent, ", ")}`)
	-- La première partie est finie : plus rien n'est mesuré.
	play.data.playTime = 400
	tracker:track(who, play)
	check(#sent == 10, "mesure après le décollage")
	return table.concat(sent, ", ")
end)

suite:test("le temps de jeu de la première partie : 30 s, 1 min, 5 min", function()
	local tracker, sent = newTracker()
	local play, who = newGame(), player("A")
	tracker:track(who, play)
	play.data.playTime = 31
	tracker:track(who, play)
	check(sent[#sent] == "PremierePartie30s=1", `30 s : {table.concat(sent, ", ")}`)
	play.data.playTime = 301
	tracker:track(who, play)
	check(#sent == 4 and sent[3] == "PremierePartie1min=1" and sent[4] == "PremierePartie5min=1", table.concat(sent, ", "))
	tracker:track(who, play)
	check(#sent == 4, "temps envoyé deux fois")
end)

suite:test("un joueur qui revient : seuls ses nouveaux progrès partent", function()
	local tracker, sent = newTracker()
	local play, who = newGame(), player("A")
	play.data.playTime = 90
	play.data.leaves = 2
	play.surface.placedCount = START + 5
	tracker:track(who, play)
	check(#sent == 0, `déjà envoyé à sa visite d'avant : {table.concat(sent, ", ")}`)
	play.data.coins = 10
	play.data.playTime = 320
	tracker:track(who, play)
	check(#sent == 2 and sent[1] == "4:PremiereCreature" and sent[2] == "PremierePartie5min=1", table.concat(sent, ", "))
end)

suite:test("après la première partie, rien n'est mesuré", function()
	local tracker, sent = newTracker()
	local reborn, later = newGame(), newGame()
	reborn.data.reborn = 1
	later.data.planet = 3
	tracker:track(player("A"), reborn)
	tracker:track(player("B"), later)
	reborn.data.playTime = 400
	tracker:track(player("A"), reborn)
	check(#sent == 0, table.concat(sent, ", "))
end)

suite:test("pluie de comètes et bonus d'amis : un envoi par pluie, un quand le bonus s'allume", function()
	local tracker, sent = newTracker()
	local who = player("A")
	tracker:comet(who, 1)
	tracker:comet(who, 1)
	tracker:comet(who, 2)
	check(#sent == 2 and sent[1] == "PluieDeCometes=1", `comètes : {table.concat(sent, ", ")}`)
	tracker:friends(who, 0)
	tracker:friends(who, 2)
	tracker:friends(who, 3)
	tracker:friends(who, 0)
	tracker:friends(who, 1)
	check(#sent == 4 and sent[3] == "BonusAmis=2" and sent[4] == "BonusAmis=1", `amis : {table.concat(sent, ", ")}`)
	-- Avant sa première mesure : sa première partie est quand même reconnue ensuite.
	local play = newGame()
	tracker:track(who, play)
	check(sent[5] == "1:Arrivee", table.concat(sent, ", "))
end)

return suite
