--!strict
-- Les badges Roblox (chantier 5) : conditions, et remise avec un faux BadgeService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BadgeConfig = require(Shared.Config.BadgeConfig)
local CollectionConfig = require(Shared.Config.CollectionConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local BadgeRules = require(Shared.Game.BadgeRules)
local PlayerData = require(Shared.Game.PlayerData)
local BadgeAwards = require((ServerScriptService :: any).Server.BadgeAwards)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Badges")

local function newData(): PlayerData.Data
	local data = PlayerData.template()
	PlayerData.migrate(data)
	return data
end

local function earnedKeys(data: PlayerData.Data): { [string]: boolean }
	local keys = {}
	for _, badge in BadgeConfig.Badges do
		if BadgeRules.earned(data, badge.Key) then
			keys[badge.Key] = true
		end
	end
	return keys
end

suite:test("dix badges, tous avec une condition, identifiants à remplir", function()
	check(#BadgeConfig.Badges == 10, "nombre de badges")
	local seen = {}
	for _, badge in BadgeConfig.Badges do
		check(not seen[badge.Key], `badge en double : {badge.Key}`)
		seen[badge.Key] = true
		check(type(badge.Id) == "number" and badge.Id >= 0, `identifiant de {badge.Key}`)
	end
	-- Une partie qui a tout fait les mérite tous.
	local data = newData()
	data.bestPlanet = PlanetCatalog.Count + 1
	data.reborn = 1
	data.creatureCatches["frog/golden"] = 1
	data.creatureCatches["bee/rainbow"] = 1
	data.creatureBiggest.frog = 2.3
	data.daily = { day = 1, streak = 7 }
	for _, page in CollectionConfig.Pages do
		data.collectionClaimed[page.Key] = true
	end
	for _, badge in BadgeConfig.Badges do
		check(BadgeRules.earned(data, badge.Key), `pas mérité : {badge.Key}`)
	end
	check(not BadgeRules.earned(data, "inconnu"), "badge inconnu mérité")
end)

suite:test("une partie neuve : seulement le badge de bienvenue", function()
	local keys = earnedKeys(newData())
	check(keys.welcome, "pas de bienvenue")
	local count = 0
	for _ in keys do
		count += 1
	end
	check(count == 1, `{count} badges pour une partie neuve`)
end)

suite:test("chaque condition à son seuil", function()
	local data = newData()
	data.bestPlanet = 2
	data.creatureBiggest.snail = 1.99
	data.daily = { day = 1, streak = 6 }
	data.collectionClaimed.trees = true
	data.creatureCatches.frog = 50
	local keys = earnedKeys(data)
	check(keys.takeoff and keys.page, "décollage ou première page")
	check(not keys.giant and not keys.gifts and not keys.golden, "badge donné trop tôt")
	check(not keys.nexus and not keys.reborn and not keys.book and not keys.rainbow, "badge de fin donné trop tôt")
end)

suite:test("remise : notée si Roblox l'accepte ou si le joueur l'a déjà, sinon pas redemandée", function()
	local saved = {}
	for index, badge in BadgeConfig.Badges do
		saved[index] = badge.Id
		badge.Id = 1000 + index
	end
	local calls = 0
	local service = {
		AwardBadgeAsync = function(_, _userId: number, id: number): boolean
			calls += 1
			if id == 1003 then
				error("panne") -- « golden » : Roblox ne répond pas
			end
			return id ~= 1002 -- « takeoff » : refusé, mais déjà possédé
		end,
		UserHasBadgeAsync = function(_, _userId: number, id: number): boolean
			return id == 1002
		end,
	}
	local ok, problem = pcall(function()
		local awards = BadgeAwards.new(service)
		local data = newData()
		data.bestPlanet = 2
		data.creatureCatches["ladybug/golden"] = 1
		local finished = false
		awards:check(7, data, function()
			finished = true
		end)
		local start = os.clock()
		while not finished and os.clock() - start < 5 do
			task.wait()
		end
		check(finished, "remise jamais finie")
		check(data.badges.welcome and data.badges.takeoff, "badges remis pas notés")
		check(not data.badges.golden, "badge en panne noté")
		check(calls == 3, `{calls} demandes`)
		awards:check(7, data, nil)
		task.wait()
		check(calls == 3, "badge refusé redemandé dans la même session")
		awards:forget(7)
		finished = false
		awards:check(7, data, function()
			finished = true
		end)
		while not finished and os.clock() - start < 5 do
			task.wait()
		end
		check(calls == 4, "badge refusé pas redemandé à la connexion suivante")
	end)
	for index, badge in BadgeConfig.Badges do
		badge.Id = saved[index]
	end
	if not ok then
		error(problem, 0)
	end
end)

suite:test("identifiant à 0 : rien n'est demandé ; ancienne sauvegarde sans badges", function()
	local data = newData()
	check(#BadgeRules.due(data) == 0 or BadgeConfig.Badges[1].Id > 0, "badge sans identifiant demandé")
	local old = PlayerData.template()
	;(old :: any).badges = nil
	PlayerData.migrate(old)
	check(type(old.badges) == "table" and next(old.badges) == nil, "badges manquants")
end)

return suite
