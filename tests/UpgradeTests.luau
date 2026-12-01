--!strict
-- Marchand des planètes : prix, solde, effets des améliorations et anciennes sauvegardes.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetUpgradeConfig = require(Shared.Config.PlanetUpgradeConfig)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlanetUpgrades = require(Shared.Game.PlanetUpgrades)
local PlayerData = require(Shared.Game.PlayerData)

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
	sim.data.stardust = 1e6
	while sim:buyUpgrade(key) do
	end
end

local function near(value: number, expected: number): boolean
	return math.abs(value - expected) < 1e-6
end

suite:test("rien n'est vendu avant d'avoir terminé la planète", function()
	local sim = Helpers.newSim()
	sim.data.stardust = 1e6
	for _, upgrade in PlanetUpgradeConfig.Upgrades do
		check(sim:buyUpgrade(upgrade.Key) == false, upgrade.Key)
	end
	check(sim.data.stardust == 1e6 and next(sim.data.upgrades) == nil, "achat enregistré")
	check(reborn():buyUpgrade("inconnue") == false, "amélioration inconnue")
	return nil
end)

suite:test("dix niveaux de plus en plus chers, payés seulement avec assez de Poussière d'étoile", function()
	local sim = reborn()
	local data = sim.data
	data.stardust = PlanetUpgradeConfig.Price - 1
	check(sim:buyUpgrade("humusCoins") == false, "achat à crédit")
	check(data.stardust == PlanetUpgradeConfig.Price - 1, "Poussière d'étoile prélevée")
	data.stardust = 1e6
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
	check(data.stardust == 1e6 - spent, "solde")
	check(spent > 9000 and spent < 11500, `total : {spent}`)
	return `{spent} par amélioration, premier niveau {PlanetUpgradeConfig.Price}`
end)

suite:test("les pièces triplent au niveau maximal", function()
	local sim = reborn()
	local data = sim.data
	local income = Economy.coinFactor(data)
	buyAll(sim, "humusCoins")
	check(near(Economy.coinFactor(data), income * 3), "pièces")
	return nil
end)

suite:test("Cœur de volcan : plus de Poussière d'étoile, sur toutes les planètes", function()
	local sim = reborn()
	local data = sim.data
	local trees = data.history[1].trees
	local earth, rock = Economy.resourceRate(data, 1, trees), Economy.resourceRate(data, 2, trees)
	data.upgrades.obsidianResource = PlanetUpgradeConfig.MaxLevel
	check(near(Economy.resourceRate(data, 1, trees), earth * 3), "Terre")
	check(near(Economy.resourceRate(data, 2, trees), rock * 3), "Roche")
	return nil
end)

suite:test("sauvegarde v12 : la Poussière d'étoile des améliorations retirées est rendue", function()
	local data = PlayerData.template()
	data.version = 12
	data.stardust = 10
	data.upgrades = { humusCoins = 3, humusLeaves = 2, stardustCoins = 2 }
	PlayerData.migrate(data)
	-- humusLeaves : 90 + 135 ; stardustCoins (sans fin) : 90 + 108.
	check(data.stardust == 10 + 225 + 198, `{data.stardust} de Poussière d'étoile`)
	check(data.upgrades.humusCoins == 3 and data.upgrades.humusLeaves == nil, "améliorations")
	return nil
end)

suite:test("les achats sont gardés, et une ancienne sauvegarde est reprise", function()
	local sim = reborn()
	sim.data.stardust = 500
	check(sim:buyUpgrade("humusCoins"), "achat")
	local saved = HttpService:JSONDecode(HttpService:JSONEncode(sim.data)) :: any
	local again = PlanetSim.new(saved, 1)
	check(again.data.upgrades.humusCoins == 1, "niveau perdu")
	check(again.data.stardust == 500 - PlanetUpgradeConfig.Price, "solde perdu")
	local old = HttpService:JSONDecode(HttpService:JSONEncode(sim.data)) :: any
	old.upgrades = nil
	local migrated = PlanetSim.new(old, 1)
	check(next(migrated.data.upgrades) == nil and migrated.data.stardust == 500 - PlanetUpgradeConfig.Price, "reprise")
	-- Une renaissance garde les améliorations.
	Helpers.fill(again, 0)
	again:rebirth()
	check(again.data.upgrades.humusCoins == 1, "perdues à la renaissance")
	return nil
end)

return suite
