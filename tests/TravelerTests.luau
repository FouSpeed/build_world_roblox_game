--!strict
-- Les voyageurs du ciel : leur rythme et les bonus donnés.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TravelerConfig = require(Shared.Config.TravelerConfig)
local Economy = require(Shared.Game.Economy)
local Travelers = require(Shared.Game.Travelers)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Voyageurs du ciel")

local function member(onPlanet: boolean): any
	local one = { sim = Helpers.newSim(), spawned = {} }
	function one.spawnRare(_: any, variant: string): boolean
		if onPlanet then
			table.insert(one.spawned, variant)
		end
		return onPlanet
	end
	return one
end

local function sky(): (any, { { [string]: any } }, { number })
	local sent: { { [string]: any } } = {}
	local paid = { 0 }
	local travelers = Travelers.new({
		send = function(_, message)
			table.insert(sent, message)
		end,
		paid = function(_)
			paid[1] += 1
		end,
	}, Random.new(3))
	return travelers, sent, paid
end

suite:test("un passage toutes les 2 à 4 minutes, qui attend si le ciel est occupé", function()
	local travelers, sent = sky()
	local one = member(true)
	travelers:step(TravelerConfig.IntervalMin - 1, { one }, false)
	check(#sent == 0, "un voyageur trop tôt")
	travelers:step(TravelerConfig.IntervalMax, { one }, true)
	check(#sent == 0, "un voyageur pendant que le ciel est occupé")
	travelers:step(0.1, { one }, false)
	check(#sent == 1 and table.find(TravelerConfig.Kinds, sent[1].kind), "pas de voyageur")
end)

suite:test("un appui donne le bonus une seule fois, et plus après le départ", function()
	local travelers, sent, paid = sky()
	local one, other = member(true), member(true)
	travelers:start(one, "ship")
	local id = sent[1].id
	check(not travelers:tap(other, id), "le voyageur d'un autre attrapé")
	check(not travelers:tap(one, id + 1), "mauvais numéro accepté")
	check(travelers:tap(one, id), "appui refusé")
	check(not travelers:tap(one, id), "deux bonus pour un voyageur")
	check(paid[1] == 1, "partie non signalée")
	travelers:start(one, "ship")
	local late = sent[#sent].id
	travelers:step(TravelerConfig.Duration + TravelerConfig.Grace + 0.1, { one }, false)
	check(not travelers:tap(one, late), "appui accepté après son départ")
end)

suite:test("le vaisseau, la fusée et la soucoupe", function()
	local one = member(true)
	local data = one.sim.data
	local coins = data.coins
	local given = Travelers.reward(one, "ship")
	check(given.coins == Economy.creatureValue(data) * TravelerConfig.CoinCatches, "pièces du vaisseau")
	check(data.coins - coins == given.coins, "pièces non ajoutées")
	local boost = data.boost
	Travelers.reward(one, "rocket")
	check(data.boost - boost == TravelerConfig.BoostSeconds, "boost de la fusée")
	check(Travelers.reward(one, "saucer").creature == "golden" and one.spawned[1] == "golden", "créature dorée")
	local away = member(false)
	local paid = Travelers.reward(away, "saucer")
	check(paid.coins == Economy.creatureValue(away.sim.data, "golden"), "pièces à la place de la créature")
end)

suite:test("le satellite remplit le sac, l'astéroïde donne des blocs", function()
	local one = member(true)
	local data = one.sim.data
	data.leaves = 3
	local given = Travelers.reward(one, "satellite")
	check(data.leaves == Economy.bagCapacity(data) and given.leaves == data.leaves - 3, "sac non rempli")
	check(Travelers.reward(one, "satellite").coins, "rien quand le sac est plein")
	local blocks = data.blocks
	local got = Travelers.reward(one, "asteroid").blocks :: number
	check(got >= TravelerConfig.BlockMin and data.blocks - blocks == got, "blocs de l'astéroïde")
end)

return suite
