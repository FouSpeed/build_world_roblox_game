--!strict
-- Marchand des planètes : prix, solde, effets des améliorations et anciennes sauvegardes.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local TreeRules = require(Shared.Game.TreeRules)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Marchand des planètes")

-- Une partie qui vient de renaître : la Terre est terminée.
local function reborn(): PlanetSim.Sim
	local sim = Helpers.newSim()
	Helpers.fill(sim, 0)
	assert(sim:rebirth(), "renaissance")
	sim:drain()
	return sim
end

local function buyAll(sim: PlanetSim.Sim, key: string)
	sim.data.resources.humus = 1e6
	while sim:buyUpgrade(key) do
	end
end

local function near(value: number, expected: number): boolean
	return math.abs(value - expected) < 1e-6
end

suite:test("rien n'est vendu avant d'avoir terminé la planète", function()
	local sim = Helpers.newSim()
	sim.data.resources.humus = 1e6
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		check(sim:buyUpgrade(upgrade.Key) == false, upgrade.Key)
	end
	check(sim.data.resources.humus == 1e6 and next(sim.data.upgrades) == nil, "achat enregistré")
	check(reborn():buyUpgrade("inconnue") == false, "amélioration inconnue")
	return nil
end)

suite:test("dix niveaux de plus en plus chers, payés seulement avec assez de ressource", function()
	local sim = reborn()
	local data = sim.data
	data.resources.humus = PlanetUpgradeConfig.Price - 1
	check(sim:buyUpgrade("humusCoins") == false, "achat à crédit")
	check(data.resources.humus == PlanetUpgradeConfig.Price - 1, "ressource prélevée")
	data.resources.humus = 1e6
	local previous, spent = 0, 0
	for level = 1, PlanetUpgradeConfig.MaxLevel do
		local price = PlanetUpgrades.price(data, "humusCoins") :: number
		check(price > previous, `prix du niveau {level}`)
		previous = price
		spent += price
		check(sim:buyUpgrade("humusCoins"), `niveau {level}`)
	end
	check(PlanetUpgrades.price(data, "humusCoins") == nil, "prix au-delà du maximum")
	check(sim:buyUpgrade("humusCoins") == false, "niveau en trop")
	check(data.resources.humus == 1e6 - spent, "solde")
	local total = spent * 4 -- les quatre améliorations d'une ressource
	check(total > 35000 and total < 47000, `total : {total}`)
	return `{spent} par amélioration, {total} par ressource, premier niveau {PlanetUpgradeConfig.Price}`
end)

suite:test("pièces et feuilles augmentent de 50 % au niveau maximal, partout", function()
	local sim = reborn()
	local data = sim.data
	local income, leaves = Economy.coinFactor(data), Economy.leafSpeed(data)
	buyAll(sim, "humusCoins")
	check(near(Economy.coinFactor(data), income * 1.5), "pièces")
	check(near(Economy.leafSpeed(data), leaves), "feuilles avant l'achat")
	buyAll(sim, "humusLeaves")
	check(near(Economy.leafSpeed(data), leaves * 1.5), "feuilles")
	local tree = data.trees[1]
	sim.treeTimers[tree.id] = 0
	sim:step(0.1, nil)
	-- Le compteur avance en feuilles tombées, chacune valant `pieceValue` feuilles.
	local rate = leaves * 1.5 * Economy.leafRate(tree.kind, 1)
	local expected = 0.1 * rate / TreeRules.pieceValue(rate)
	check(near(sim.treeTimers[tree.id], expected), "les arbres n'en profitent pas")
	return nil
end)

suite:test("l'Humus produit augmente, pas les autres ressources", function()
	local sim = reborn()
	local data = sim.data
	local trees = data.history[1].trees
	local humus, other = Economy.resourceRate(data, 1, trees), Economy.resourceRate(data, 2, trees)
	buyAll(sim, "humusResource")
	check(near(Economy.resourceRate(data, 1, trees), humus * 1.5), "Humus")
	check(near(Economy.resourceRate(data, 2, trees), other), "Quartz modifié")
	return nil
end)

suite:test("les graines tombent plus souvent", function()
	local chance = LootConfig.Drop.Chance
	local function drops(upgraded: boolean): (number, number)
		local sim = reborn()
		if upgraded then
			buyAll(sim, "humusSeeds")
		end
		sim:drain()
		local leaves, seeds = 0, 0
		for _ = 1, 600 do
			sim:step(0.5, nil)
			for _, event in sim:drain() do
				if event.type == "leaf" then
					leaves += 1
				elseif event.type == "seed" then
					seeds += 1
				end
			end
			table.clear(sim.leaves)
			sim.leafCount = 0
		end
		return seeds, leaves
	end
	local ok, problem = pcall(function()
		-- Avec le bonus maximal, la chance devient 1 : chaque feuille donne une graine.
		LootConfig.Drop.Chance = 1 / 1.5 + 1e-9
		local seeds, leaves = drops(false)
		check(seeds < leaves * 0.8, `sans bonus : {seeds} pour {leaves}`)
		seeds, leaves = drops(true)
		check(seeds == leaves and leaves > 0, `avec bonus : {seeds} pour {leaves}`)
	end)
	LootConfig.Drop.Chance = chance
	check(ok, tostring(problem))
	return nil
end)

suite:test("les achats sont gardés, et une ancienne sauvegarde est reprise", function()
	local sim = reborn()
	sim.data.resources.humus = 500
	check(sim:buyUpgrade("humusCoins"), "achat")
	local saved = HttpService:JSONDecode(HttpService:JSONEncode(sim.data)) :: any
	local again = PlanetSim.new(saved, 1)
	check(again.data.upgrades.humusCoins == 1, "niveau perdu")
	check(again.data.resources.humus == 500 - PlanetUpgradeConfig.Price, "solde perdu")
	local old = HttpService:JSONDecode(HttpService:JSONEncode(sim.data)) :: any
	old.upgrades = nil
	local migrated = PlanetSim.new(old, 1)
	check(next(migrated.data.upgrades) == nil and migrated.data.resources.humus == 500 - PlanetUpgradeConfig.Price, "reprise")
	-- Une renaissance garde les améliorations.
	Helpers.fill(again, 0)
	again:rebirth()
	check(again.data.upgrades.humusCoins == 1, "perdues à la renaissance")
	return nil
end)

return suite
