--!strict
-- La boutique Robux : pass, boost, graine du vide, arbre unique, achats traités une seule fois
-- (même après une déconnexion), droits des joueurs et anciennes sauvegardes. Aucun achat réel.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local StoreConfig = require(Shared.Config.StoreConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local AnimalRules = require(Shared.Game.AnimalRules)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Store = require(Shared.Game.Store)

local Server = (ServerScriptService :: any).Server
local Passes = require(Server.Passes)
local PlayerSession = require(Server.PlayerSession)
local Receipts = require(Server.Receipts)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Boutique Robux")

local function near(value: number, expected: number, message: string)
	check(math.abs(value - expected) <= math.abs(expected) * 1e-6 + 1e-6, `{message} : {value} au lieu de {expected}`)
end

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

local function count(list: { [any]: any }): number
	local total = 0
	for _ in list do
		total += 1
	end
	return total
end

-- Un endroit à `studs` du point `up`.
local function away(up: Vector3, studs: number, radius: number): Vector3
	local side = up:Cross(Vector3.new(0.3, 0.2, 0.9)).Unit
	local axis = side:Cross(up).Unit
	return CFrame.fromAxisAngle(axis, studs / radius):VectorToWorldSpace(up)
end

-- Une planète terminée (la Terre) et le joueur sur la Roche.
local function secondPlanet(): PlanetSim.Sim
	local sim = Helpers.newSim()
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	sim:drain()
	return sim
end

-- Une tuile libre de la planète visitée, et où se tenir pour y planter.
local function visitSpot(sim: PlanetSim.Sim): (number, Vector3)
	local visit = sim.visit :: any
	for _, tile in visit.tiles do
		if PlanetSim.isFree(visit.past.planet, visit.past.trees, {}, tile) then
			local center = CubeSphere.center(tile, visit.surface.tilesPerEdge)
			return tile, away(center, 6, visit.surface.radius)
		end
	end
	error("aucune tuile libre")
end

suite:test("configuration : onze articles aux prix prévus, chances de la graine du vide à 100 %", function()
	local prices = {
		coins = 199,
		animals = 149,
		bigCreatures = 149,
		pickup = 99,
		offline = 99,
		seedMax = 99,
		autoEggs = 99,
		auto = 149,
		boost = 49,
		goldRain = 99,
		voidSeed = 79,
	}
	local products = { boost = true, goldRain = true, voidSeed = true }
	check(#StoreConfig.Items == 11, "onze articles")
	for _, item in StoreConfig.Items do
		check((prices :: any)[item.Key] == item.Price, `prix de {item.Key}`)
		check(item.Pass == not (products :: any)[item.Key], `{item.Key} : pass ou produit`)
	end
	local odds = { legendary = 55, mythic = 33, celestial = 10, unique = 2 }
	local total = 0
	for _, outcome in Store.voidOutcomes() do
		check((odds :: any)[outcome.key] == outcome.chance, `chance de {outcome.key}`)
		total += outcome.chance
	end
	check(total == 100 and #Store.voidOutcomes() == 4, "total de 100 sur quatre issues")
	check(Store.itemById(0, true) == nil and Store.itemById(0, false) == nil, "identifiant non rempli")
	return nil
end)

suite:test("graine du vide : les tirages suivent les chances affichées", function()
	local random = Random.new(7)
	local drawn: { [string]: number } = {}
	local draws = 100000
	for _ = 1, draws do
		local key = Loot.pick(Store.voidOutcomes(), random).key
		drawn[key] = (drawn[key] or 0) + 1
	end
	for _, outcome in Store.voidOutcomes() do
		local share = (drawn[outcome.key] or 0) / draws * 100
		check(math.abs(share - outcome.chance) < 0.5, `{outcome.key} : {share} % au lieu de {outcome.chance} %`)
	end
	return nil
end)

suite:test("arbre unique : deux fois un céleste, à part des autres tirages", function()
	local data = Helpers.newSim().data
	near(Economy.leafRate("unique", 3), 2 * Economy.leafRate("celestial", 3), "feuilles")
	local tree = { id = 1, tile = 1, kind = "unique", birth = 0 }
	local other = { id = 2, tile = 2, kind = "celestial", birth = 0 }
	near(
		Economy.resourceRate(data, 1, { tree }, 100),
		2 * Economy.resourceRate(data, 1, { other }, 100),
		"ressource"
	)
	local unique, celestial = Loot.dropOutcomes("unique", 5), Loot.dropOutcomes("celestial", 5)
	for index, outcome in unique do
		near(outcome.chance, celestial[index].chance, "graines tombées comme un céleste")
	end
	check(not table.find(LootConfig.Rarities, "unique"), "hors des raretés")
	for _, tier in LootConfig.Tiers do
		check((tier.Odds :: any).unique == nil, "jamais dans une graine en pièces ou un œuf")
	end
	local sim = Helpers.newSim()
	sim.data.coins = 1e9
	check(not sim:buySeed("unique") and not sim:buySeed("void"), "pas en vente chez le marchand")
	sim:setRestricted(true)
	check(not sim:buySeed("unique") and not sim:buySeed("void"), "ni en achat direct")
	return nil
end)

suite:test("pièces ×2 et boost : ils se multiplient, sans toucher aux niveaux ni aux chances", function()
	local data = Helpers.newSim().data
	local function values()
		return {
			coins = Economy.creatureValue(data),
			speed = Economy.speed(data),
			leaves = Economy.leafSpeed(data),
			resource = Economy.resourceRate(data, 1, { { id = 1, tile = 1, kind = "rare", birth = 0 } }, 100),
			growth = Economy.growthSpeed(data),
		}
	end
	local plain = values()
	data.passes.coins = true
	local pass = values()
	near(pass.coins, 2 * plain.coins, "pièces avec le pass")
	near(pass.speed, plain.speed, "le pass ne touche pas à la vitesse")
	near(pass.resource, plain.resource, "ni aux ressources")
	data.boost = 60
	local both = values()
	near(both.coins, 4 * plain.coins, "pièces avec pass et boost")
	near(both.speed, 2 * plain.speed, "vitesse avec boost")
	near(both.leaves, 2 * plain.leaves, "feuilles avec boost")
	near(both.resource, 2 * plain.resource, "ressources avec boost")
	near(both.growth, plain.growth, "pousse des arbres")
	data.passes.coins = nil
	near(Economy.creatureValue(data), 2 * plain.coins, "pièces avec le boost seul")
	return nil
end)

suite:test("boost : machines et animaux deux fois plus rapides", function()
	local function recycled(boost: number): number
		local sim = Helpers.newSim()
		sim.data.boost = boost
		sim.data.hopper = 10000
		Helpers.run(sim, 60)
		return 10000 - sim.data.hopper
	end
	local plain, boosted = recycled(0), recycled(600)
	check(math.abs(boosted - 2 * plain) <= 2, `{boosted} feuilles recyclées au lieu de {2 * plain}`)

	local function walkTime(boost: number): number
		local sim = Helpers.newSim()
		sim.data.boost = boost
		local up = sim:tileCenter(sim.data.tiles[1])
		local worker: any = { up = up, from = up, to = up, duration = 0, elapsed = 0 }
		AnimalRules.walk(sim, sim.surface, "animal", 1, worker, "wander", nil, away(up, 10, sim.surface.radius))
		return worker.duration
	end
	near(walkTime(600), walkTime(0) / 2, "trajet d'un animal")
	return `{plain} puis {boosted} feuilles en 60 s`
end)

suite:test("boost : le temps ne s'écoule qu'en jeu et chaque achat s'ajoute", function()
	local sim = Helpers.newSim()
	check(Store.grant(sim.data, "boost"), "premier achat")
	check(sim.data.boost == 1800, "30 minutes")
	Helpers.run(sim, 10)
	near(sim.data.boost, 1790, "10 secondes jouées")
	sim:absent(3600)
	near(sim.data.boost, 1790, "rien hors ligne")
	check(Store.grant(sim.data, "boost"), "second achat")
	near(sim.data.boost, 3590, "ajouté au temps restant")
	sim.data.boost = 0.05
	sim:drain()
	sim:step(0.1)
	check(sim.data.boost == 0, "fini")
	local told = false
	for _, event in sim:drain() do
		told = told or event.type == "inventory"
	end
	check(told, "le client est prévenu de la fin")
	near(Economy.speed(sim.data), 1, "plus d'effet")
	return nil
end)

suite:test("hors ligne : 4 h sans le pass, 12 h avec, sans le boost", function()
	local function away24(pass: boolean, boost: number)
		local sim = Helpers.newSim()
		-- Un ramasseur : c'est lui qui attrape les créatures, donc les pièces, hors ligne.
		sim.data.animals["collector_epic:0"] = 1
		sim:equip("collector_epic:0")
		sim.data.passes.offline = pass or nil
		sim.data.boost = boost
		local clock = sim.data.clock
		local summary = sim:absent(24 * 3600)
		check(sim.data.boost == boost, "temps de boost gardé")
		return summary, sim.data.clock - clock
	end
	local short, shortGrowth = away24(false, 0)
	local long, longGrowth = away24(true, 0)
	local boosted, boostedGrowth = away24(false, 1800)
	check(short.seconds == 4 * 3600 and short.maxSeconds == 4 * 3600, "4 heures")
	check(long.seconds == 12 * 3600 and long.maxSeconds == 12 * 3600, "12 heures")
	near(shortGrowth, 4 * 3600, "niveaux sur 4 heures")
	near(longGrowth, 12 * 3600, "niveaux sur 12 heures")
	check(long.coins > short.coins * 2, "bien plus de pièces en 12 heures")
	check(boosted.coins == short.coins and boosted.blocks == short.blocks, "le boost n'agit pas hors ligne")
	near(boostedGrowth, shortGrowth, "ni sur les niveaux")
	return `{short.coins} pièces en 4 h, {long.coins} en 12 h`
end)

suite:test("2 animaux de plus : 5 au travail, gardés mais au repos sans le pass", function()
	local sim = Helpers.newSim()
	local data = sim.data
	local key = PlayerData.animalKey(Loot.species("collector", "common"), 0)
	data.animals[key] = 6
	for _ = 1, 5 do
		sim:equip(key)
	end
	check(#data.active == AnimalConfig.MaxActive and #sim.workers == 3, "trois sans le pass")
	check(sim:addPass("animals"), "pass ajouté")
	check(not sim:addPass("animals"), "une seule fois")
	check(#data.active == 3, "les deux places s'ouvrent vides")
	check(sim:equip(key) and sim:equip(key) and not sim:equip(key), "deux de plus, pas trois")
	check(#sim.workers == 5, "cinq au travail")
	local five = AnimalRules.roleRate(data, "collector")
	data.passes.animals = nil
	AnimalRules.sync(sim)
	check(#data.active == 5 and data.animals[key] == 6, "aucun animal perdu")
	check(#sim.workers == 3, "trois au travail sans le pass")
	near(AnimalRules.roleRate(data, "collector"), five * 3 / 5, "hors ligne aussi")
	check(not sim:equip(key), "pas de place en plus")
	check(sim:unequip(5) and sim:unequip(4), "on peut les retirer")
	return nil
end)

suite:test("ramassage automatique : feuilles trois fois plus loin, sac limité", function()
	local function reached(pass: boolean, full: boolean): boolean
		local sim = Helpers.newSim()
		sim.data.passes.pickup = pass or nil
		if full then
			sim.data.leaves = Economy.bagCapacity(sim.data)
		end
		local up = sim:tileCenter(sim.data.tiles[1])
		sim.leaves[999999] = { id = 999999, up = away(up, 8, sim.surface.radius), value = 1 }
		sim.leafCount += 1
		sim:step(0.1, up)
		check(sim.data.leaves <= Economy.bagCapacity(sim.data), "le sac garde sa limite")
		return sim.leaves[999999] == nil
	end
	check(not reached(false, false), "à 8 studs, hors de portée sans le pass")
	check(reached(true, false), "à portée avec le pass")
	check(not reached(true, true), "sac plein : la feuille reste")
	near(Store.pickupReach(PlayerData.template()) * 3, GameConfig.Reach.Pickup * 3, "rayon de base")
	return nil
end)

suite:test("graine du vide : plantée sur la planète en cours comme sur une planète terminée", function()
	local sim = secondPlanet()
	local data = sim.data
	check(not Helpers.plantSeed(sim, "void"), "rien sans graine")
	check(Store.grant(data, "voidSeed") and Store.grant(data, "voidSeed"), "deux achats")
	local before = #data.trees
	check(Helpers.plantSeed(sim, "void"), "sur la planète en cours")
	check(#data.trees == before + 1 and data.voidSeeds == 1, "un arbre, une graine en moins")
	local kinds = { legendary = true, mythic = true, celestial = true, unique = true }
	check((kinds :: any)[data.trees[#data.trees].kind], "arbre de la graine du vide")
	check(sim:enterVisit(1), "visite")
	local visit = sim.visit :: any
	local trees = #visit.past.trees
	local tile, stand = visitSpot(sim)
	check(sim:plantSeed("void", tile, stand), "sur une planète terminée")
	check(#visit.past.trees == trees + 1 and data.voidSeeds == 0, "plantée là-bas")
	return nil
end)

suite:test("arbre unique rangé : replanté partout ; les autres restent liés à leur planète", function()
	local sim = Helpers.newSim()
	local data = sim.data
	table.insert(data.storedTrees, { id = 500, kind = "unique", planet = 1, growth = 3600 })
	table.insert(data.storedTrees, { id = 501, kind = "celestial", planet = 1, growth = 0 })
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	check(#data.storedTrees == 2, "gardés à la renaissance")
	check(not Helpers.plantStored(sim, 501), "le céleste reste lié à la Terre")
	check(Helpers.plantStored(sim, 500), "l'unique pousse sur la Roche")
	local planted = data.trees[#data.trees]
	check(planted.kind == "unique" and Economy.levelOf(data, planted) > 1, "avec son niveau")
	check(sim:removeTree(500), "retiré")
	check(data.storedTrees[#data.storedTrees].kind == "unique", "il retourne dans le sac")
	check(sim:enterVisit(1), "visite")
	local tile, stand = visitSpot(sim)
	check(sim:plantStored(500, tile, stand), "replanté sur la Terre")
	return nil
end)

suite:test("joueur concerné : plus de graine du vide à vendre ni à planter, rien n'est perdu", function()
	local sim = Helpers.newSim()
	local data = sim.data
	sim:setRestricted(true)
	check(not Store.canBuy(data, true, "voidSeed"), "retirée de la boutique")
	check(Store.canBuy(data, false, "voidSeed"), "en vente pour les autres")
	check(not Store.canBuy(data, true, "goldRain"), "pluie dorée retirée aussi")
	check(Store.canBuy(data, false, "goldRain"), "pluie dorée en vente pour les autres")
	for _, key in { "coins", "animals", "bigCreatures", "pickup", "offline", "auto", "boost" } do
		check(Store.canBuy(data, true, key), `{key} reste en vente`)
	end
	for _, key in { "seedMax", "autoEggs" } do
		check(not Store.canBuy(data, true, key) and not Store.offered(true, key), `{key} retiré (tirages au hasard)`)
		check(Store.canBuy(data, false, key) and Store.offered(false, key), `{key} en vente pour les autres`)
	end
	data.voidSeeds = 2
	check(not Helpers.plantSeed(sim, "void"), "pas plantable")
	check(data.voidSeeds == 2, "gardées")
	check(sim:removeTree(data.trees[1].id), "plus d'arbre")
	check(#data.storedTrees == 1 and data.storedTrees[1].kind == "basic", "un arbre basique est offert")

	local free = Helpers.newSim()
	free.data.voidSeeds = 1
	check(free:removeTree(free.data.trees[1].id), "plus d'arbre")
	check(#free.data.storedTrees == 0, "sa graine du vide suffit : pas d'arbre offert")
	free:setRestricted(true)
	check(#free.data.storedTrees == 1, "concerné ensuite : l'arbre est offert")
	return nil
end)

suite:test("renaissance : les achats restent", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.passes = { coins = true, offline = true }
	data.boost = 100
	data.voidSeeds = 3
	data.receipts = { "a" }
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	check(data.passes.coins and data.passes.offline and data.boost == 100, "pass et boost")
	check(data.voidSeeds == 3 and data.receipts[1] == "a", "graines et achats")
	return nil
end)

suite:test("ancienne sauvegarde : champs ajoutés, rien d'effacé", function()
	local old: any = PlayerData.template()
	old.version = 4
	local sim = PlanetSim.new(old, 3)
	sim.data.coins = 1234
	sim.data.crystals = 2
	local saved: any = copy(sim.data)
	saved.version = 4
	saved.passes, saved.boost, saved.voidSeeds, saved.receipts = nil, nil, nil, nil
	local before: any = copy(saved)
	PlayerData.migrate(saved)
	check(saved.version == PlayerData.VERSION and PlayerData.VERSION == 14, "version")
	check(count(saved.passes) == 0 and saved.boost == 0 and saved.voidSeeds == 0 and #saved.receipts == 0, "champs")
	check(saved.coins == before.coins and saved.crystals == 2 and saved.planet == before.planet, "valeurs")
	check(#saved.trees == #before.trees and #saved.tiles == #before.tiles, "arbres et tuiles")
	check(#saved.machines == #before.machines, "machines")
	return nil
end)

-- Achats

-- Une partie ouverte factice, comme ProfileStore : `failing` fait échouer l'enregistrement.
local function fakeProfile(data: any): any
	local profile: any = { Data = data, LastSavedData = copy(data), active = true, failing = false, saves = 0 }
	function profile.IsActive(self: any): boolean
		return self.active
	end
	function profile.Save(self: any)
		self.saves += 1
		if not self.failing then
			self.LastSavedData = copy(self.Data)
		end
	end
	return profile
end

local function hooks(profile: () -> any, present: boolean?)
	local told: { string } = {}
	return {
		profile = function(_: number)
			return profile()
		end,
		present = function(_: number)
			return present ~= false
		end,
		granted = function(_: number, key: string)
			table.insert(told, key)
		end,
		wait = function(_: number) end,
	},
		told
end

suite:test("achat : donné une seule fois, confirmé après l'enregistrement", function()
	local profile = fakeProfile(PlayerData.template())
	local calls, told = hooks(function()
		return profile
	end)
	check(Receipts.process(1, "a", "boost", calls), "confirmé")
	check(profile.Data.boost == 1800 and profile.LastSavedData.boost == 1800, "donné et enregistré")
	check(Receipts.process(1, "a", "boost", calls), "redemandé : confirmé")
	check(profile.Data.boost == 1800 and #told == 1, "mais pas redonné")
	check(Receipts.process(1, "b", "voidSeed", calls) and Receipts.process(1, "c", "voidSeed", calls), "autres achats")
	check(profile.Data.voidSeeds == 2 and #profile.Data.receipts == 3, "ils s'additionnent")
	return nil
end)

suite:test("achat : sans enregistrement, pas de confirmation ; rien n'est donné deux fois", function()
	local profile = fakeProfile(PlayerData.template())
	profile.failing = true
	local calls = hooks(function()
		return profile
	end)
	check(not Receipts.process(1, "a", "voidSeed", calls), "pas confirmé")
	check(profile.saves > 1, "l'enregistrement est redemandé")
	profile.failing = false
	check(Receipts.process(1, "a", "voidSeed", calls), "confirmé ensuite")
	check(profile.Data.voidSeeds == 1, "une seule graine")
	return nil
end)

suite:test("achat : survit à une déconnexion", function()
	-- Parti avant tout enregistrement : à la reconnexion, l'ancienne sauvegarde ne l'a pas.
	local lost = fakeProfile(PlayerData.template())
	lost.failing = true
	local first = hooks(function()
		return lost
	end)
	check(not Receipts.process(1, "a", "voidSeed", first), "pas confirmé")
	local again = fakeProfile(copy(lost.LastSavedData))
	local second = hooks(function()
		return again
	end)
	check(Receipts.process(1, "a", "voidSeed", second), "confirmé à la reconnexion")
	check(again.Data.voidSeeds == 1, "donné une fois")

	-- Parti après le dernier enregistrement mais avant la confirmation.
	local leaving = fakeProfile(PlayerData.template())
	leaving.Save = function(self: any)
		self.LastSavedData = copy(self.Data)
		self.active = false
		self.LastSavedData.receipts = nil -- la nouvelle de l'enregistrement n'arrive pas
		self.final = copy(self.Data)
	end
	local third = hooks(function()
		return leaving
	end)
	check(not Receipts.process(1, "b", "boost", third), "pas confirmé")
	local back = fakeProfile(copy(leaving.final))
	local fourth = hooks(function()
		return back
	end)
	check(Receipts.process(1, "b", "boost", fourth), "confirmé au retour")
	check(back.Data.boost == 1800, "pas redonné")
	return nil
end)

suite:test("achat : confirmé et gardé avec le vrai module de sauvegarde (en mémoire)", function()
	local ProfileStore = require(Server.Vendor.ProfileStore) :: any
	local store = ProfileStore.New("StoreTests", PlayerData.template()).Mock
	local key = `essai_{HttpService:GenerateGUID(false)}`
	local function open(): any
		local profile = store:StartSessionAsync(key)
		check(profile, "partie ouverte")
		return profile
	end
	local function buy(profile: any): boolean
		return Receipts.process(1, "vrai", "boost", {
			profile = function(_: number)
				return profile
			end,
			present = function(_: number)
				return true
			end,
			granted = function(_: number, _: string) end,
		})
	end
	local profile = open()
	local start = os.clock()
	check(buy(profile), "confirmé")
	local took = os.clock() - start
	check(profile.LastSavedData.boost == 1800, "enregistré")
	profile:EndSession()
	local again = open()
	check(buy(again) and again.Data.boost == 1800, "rouvert : confirmé sans redonner")
	again:EndSession()
	return string.format("confirmation en %.1f s", took)
end)

suite:test("achat : partie pas prête, fermée ou produit inconnu", function()
	local gone = hooks(function()
		return nil
	end, false)
	check(not Receipts.process(1, "a", "boost", gone), "joueur absent")
	local profile = fakeProfile(PlayerData.template())
	local tries = 0
	local loading = hooks(function()
		tries += 1
		return if tries > 3 then profile else nil
	end)
	check(Receipts.process(1, "a", "boost", loading), "attend le chargement")
	local closed = fakeProfile(PlayerData.template())
	closed.active = false
	local shut = hooks(function()
		return closed
	end)
	check(not Receipts.process(1, "b", "boost", shut) and closed.Data.boost == 0, "partie fermée")
	local open = hooks(function()
		return profile
	end)
	check(not Receipts.process(1, "c", "coins", open), "un pass n'est pas un produit")
	check(not Receipts.process(1, "d", "nothing", open), "produit inconnu")
	check(#profile.Data.receipts == 1, "aucun numéro gardé pour rien")
	for index = 1, Receipts.Kept + 5 do
		check(Receipts.process(1, `n{index}`, "voidSeed", open), "achat")
	end
	check(#profile.Data.receipts == Receipts.Kept, "liste limitée")
	return nil
end)

suite:test("pass : vérifiés chez Roblox, gardés s'il ne répond pas", function()
	local items = {
		{ Key = "coins", Pass = true, Id = 1, Price = 0 },
		{ Key = "animals", Pass = true, Id = 2, Price = 0 },
		{ Key = "pickup", Pass = true, Id = 3, Price = 0 },
		{ Key = "offline", Pass = true, Id = 0, Price = 0 },
	}
	local function ask(_: number, id: number): boolean
		if id == 2 then
			error("panne")
		end
		return id == 1
	end
	local owned = Passes.check(1, { animals = true, pickup = true }, ask, items, function() end)
	check(owned.coins == true, "possédé")
	check(owned.animals == true, "panne : gardé")
	check(owned.pickup == nil, "Roblox dit non : retiré")
	check(owned.offline == nil, "pas encore créé")

	local calls = 0
	local late = Passes.confirm(1, 1, function()
		calls += 1
		return calls >= 3
	end, function()
		return true
	end, function() end)
	check(late, "confirmé un peu plus tard")
	local never = Passes.confirm(1, 1, function()
		return false
	end, function()
		return true
	end, function() end)
	check(not never, "un événement seul ne suffit pas")
	local left = Passes.confirm(1, 1, function()
		return true
	end, function()
		return false
	end, function() end)
	check(not left, "joueur parti")
	return nil
end)

suite:test("pass des graines au max : seul « Max » des graines le demande", function()
	local data = PlayerData.template()
	check(not Store.canMax(data, "buySeed"), "graines au max refusées sans le pass")
	for _, action in { "upgradeMachine", "upgradeBag", "buyAnimal", "buyUpgrade" } do
		check(Store.canMax(data, action), `{action} : Max libre`)
	end
	data.passes.seedMax = true
	check(Store.canMax(data, "buySeed"), "permises avec le pass")
	return nil
end)

suite:test("serveur : seuls les achats permis ouvrent la fenêtre de Roblox", function()
	local function open(restricted: boolean)
		local attributes: { [string]: any } = {}
		local player = {
			UserId = 1,
			DisplayName = "Test",
			SetAttribute = function(_, key: string, value: any)
				attributes[key] = value
			end,
		}
		local sent: { any } = {}
		local update = {
			FireClient = function(_, _, message: any)
				table.insert(sent, message)
			end,
		}
		local asked: { string } = {}
		local data = PlayerData.template()
		data.passes.coins = true
		local session = PlayerSession.new(
			player :: any,
			1,
			{ Data = data },
			restricted,
			update :: any,
			nil,
			function(_, item)
				table.insert(asked, item.Key)
			end
		)
		session:handle("ready", nil, nil)
		local function buy(key: any)
			session:step(1)
			session:handle("buyRobux", key, nil)
		end
		return session, data, sent, asked, buy
	end

	local session, data, sent, asked, buy = open(false)
	local first = sent[1].snapshot
	check(first.inventory.passes.coins and first.inventory.voidSeeds == 0, "image : pass et graines")
	check(first.economy.boost == 0, "image : boost")
	for _, key in { "coins", "animals", "boost", "voidSeed", "nothing" } do
		buy(key)
	end
	buy(5)
	check(table.concat(asked, " ") == "animals boost voidSeed", `demandés : {table.concat(asked, " ")}`)
	check(data.boost == 0 and data.voidSeeds == 0, "rien n'est donné par une demande")
	table.clear(sent)
	Store.grant(data, "voidSeed")
	session:purchased("voidSeed")
	local inventory = nil
	for _, message in sent do
		inventory = message.inventory or inventory
	end
	check(inventory and inventory.voidSeeds == 1, "le client apprend l'achat")
	check(session:addPass("offline") and data.passes.offline, "pass ajouté")

	local _, _, _, refused, buyRestricted = open(true)
	buyRestricted("voidSeed")
	buyRestricted("boost")
	check(table.concat(refused, " ") == "boost", "la graine du vide est refusée")
	return nil
end)

-- Variantes et tailles de `rounds` planètes remises à neuf.
local function creatures(sim: PlanetSim.Sim, rounds: number): ({ [string]: number }, { number })
	local Creatures = require(Shared.Game.Creatures)
	local variants: { [string]: number } = {}
	local sizes: { number } = {}
	for _ = 1, rounds do
		Creatures.reset(sim :: any)
		for _, creature in (sim :: any).creatures do
			variants[creature.variant] = (variants[creature.variant] or 0) + 1
			table.insert(sizes, creature.size)
		end
	end
	return variants, sizes
end

suite:test("pluie dorée : achat gardé jusqu'au lancement, le temps s'ajoute", function()
	local data = PlayerData.template()
	check(Store.grant(data, "goldRain") and Store.grant(data, "goldRain"), "deux achats")
	check(data.goldRains == 2, "deux pluies en attente")
	near(Store.extendRain(0, 1000), 1180, "3 minutes dès l'achat")
	near(Store.extendRain(1100, 1000), 1280, "ajoutées à ce qui reste")
	near(Store.extendRain(900, 1000), 1180, "une pluie finie ne compte plus")
	local old: any = PlayerData.template()
	old.goldRains = nil
	PlayerData.migrate(old)
	check(old.goldRains == 0, "ancienne sauvegarde : champ ajouté")
	local profile = fakeProfile(PlayerData.template())
	local calls, told = hooks(function()
		return profile
	end)
	check(Receipts.process(1, "r", "goldRain", calls), "achat confirmé")
	check(profile.LastSavedData.goldRains == 1 and told[1] == "goldRain", "enregistré, serveur prévenu")
	return nil
end)

suite:test("pluie dorée : toutes les créatures dorées, une sur dix arc-en-ciel", function()
	local sim = Helpers.newSim()
	sim.data.starterGolden = true
	local plain = creatures(sim, 200)
	sim.goldRain = true
	local rain = creatures(sim, 300)
	local total = (rain.golden or 0) + (rain.rainbow or 0)
	check((rain.normal or 0) == 0 and total > 0, "aucune normale pendant la pluie")
	local share = (rain.rainbow or 0) / total
	check(math.abs(share - 0.1) < 0.04, `{math.floor(share * 1000) / 10} % d'arc-en-ciel au lieu de 10 %`)
	check((plain.normal or 0) > 0, "sans pluie : des normales")
	return `{total} créatures, {rain.rainbow or 0} arc-en-ciel`
end)

suite:test("grosses créatures : deux tirages de taille, le plus gros gardé", function()
	local function bigShare(pass: boolean): number
		local sim = Helpers.newSim()
		sim.data.starterGolden = true
		sim.data.passes.bigCreatures = pass or nil
		local _, sizes = creatures(sim, 400)
		local big = 0
		for _, size in sizes do
			big += if size > 1 then 1 else 0
		end
		return big / #sizes
	end
	check(Store.sizeRolls(PlayerData.template()) == 1, "un tirage sans le pass")
	local without, with = bigShare(false), bigShare(true)
	-- Plus grande que ×1 : une sur deux sans le pass, trois sur quatre avec.
	check(math.abs(without - 0.5) < 0.05, `sans le pass : {without}`)
	check(math.abs(with - 0.75) < 0.05, `avec le pass : {with}`)
	return string.format("plus grandes que ×1 : %d %% puis %d %%", without * 100, with * 100)
end)

suite:test("jeu finissable sans payer : aucun achat n'est requis", function()
	local data = PlayerData.template()
	local sim = PlanetSim.new(data, 1)
	check(Store.maxActive(data) == AnimalConfig.MaxActive, "animaux de base")
	check(Store.offlineSeconds(data) == GameConfig.Offline.MaxSeconds, "hors ligne de base")
	near(Economy.speed(sim.data), 1, "production de base")
	check(PlanetCatalog.get(1) ~= nil, "planète")
	return nil
end)

return suite
