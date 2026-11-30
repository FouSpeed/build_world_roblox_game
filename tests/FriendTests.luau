--!strict
-- Le bonus d'amis (phase 8) : +10 % par ami présent, 3 au plus, vitesse et pièces, pas hors ligne.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Game.Economy)
local FriendBonus = require(Shared.Game.FriendBonus)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Bonus d'amis")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

suite:test("+10 % par ami présent, 3 amis au plus", function()
	local data = Helpers.newSim().data
	check(FriendBonus.factor(data) == 1 and FriendBonus.percent(data) == 0, "bonus sans ami")
	local lines = {}
	for count = 1, 5 do
		FriendBonus.set(data, count)
		local expected = 1 + math.min(count, GameConfig.Friends.Max) * GameConfig.Friends.PerFriend
		check(near(FriendBonus.factor(data), expected), `{count} amis : {FriendBonus.factor(data)}`)
		table.insert(lines, `{count} : +{FriendBonus.percent(data)} %`)
	end
	check(FriendBonus.percent(data) == 30, "plafond")
	FriendBonus.set(data, 0)
	check(FriendBonus.factor(data) == 1, "bonus resté après le départ des amis")
	return table.concat(lines, ", ")
end)

suite:test("il agit sur la vitesse et les pièces, comme le rebirth", function()
	local data = Helpers.newSim().data
	local speed, coin, golden = Economy.speed(data), Economy.coinFactor(data), Economy.creatureValue(data, "golden")
	FriendBonus.set(data, 2)
	check(near(Economy.speed(data), speed * 1.2), `vitesse {Economy.speed(data)}`)
	check(near(Economy.coinFactor(data), coin * 1.2), `pièces {Economy.coinFactor(data)}`)
	check(Economy.creatureValue(data, "golden") > golden, "créatures pas plus chères")
	-- Chaque partie a son propre compte.
	local other = Helpers.newSim().data
	check(FriendBonus.count(other) == 0, "bonus partagé entre deux joueurs")
	FriendBonus.set(data, 0)
	return nil
end)

suite:test("il ne compte pas hors ligne", function()
	local alone, together = Helpers.newSim(4), Helpers.newSim(4)
	for _, sim in { alone, together } do
		sim.data.animals["collector_epic:0"] = 1
		sim:equip("collector_epic:0")
	end
	FriendBonus.set(together.data, 3)
	alone:absent(3600)
	together:absent(3600)
	check(alone.data.coins == together.data.coins, `{alone.data.coins} contre {together.data.coins} pièces`)
	check(alone.data.blocks == together.data.blocks, "blocs différents")
	check(FriendBonus.count(together.data) == 3, "bonus perdu après le calcul de l'absence")
	FriendBonus.set(together.data, 0)
	return `{alone.data.coins} pièces en 1 h, avec ou sans amis`
end)

return suite
