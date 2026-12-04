--!strict
-- Un joueur automatique pour mesurer le rythme : il ramasse, dépose, pose, achète des
-- machines, des graines et des œufs, plante, fusionne et met ses meilleurs animaux au
-- travail, avec les règles réelles. Il marche moins vite qu'à pleine vitesse, pour les
-- détours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)
local CreatureConfig = require(Shared.Config.CreatureConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Creatures = require(Shared.Game.Creatures)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Relics = require(Shared.Game.Relics)
local Skills = require(Shared.Game.Skills)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local DT = 0.1
local EFFICIENCY = 0.65 -- part de la vitesse maximale réellement utile
local SHOP_TRIP = 14 -- secondes pour aller du portail au marchand, choisir et revenir
local LIMIT = 4 * 3600
-- Sur une suite de planètes, les pièces rentrent si vite que le joueur automatique passerait la
-- moitié de son temps chez le marchand : il n'y retourne qu'après ce délai.
local CHAIN_SHOP_PAUSE = 180
-- Sur une seule planète aussi, un joueur groupe ses achats plutôt que de courir au marchand à
-- chaque pièce gagnée.
local SHOP_PAUSE = 90
-- Secondes de revenu que le joueur accepte de mettre dans une graine ou un œuf.
-- Un joueur attrape à peu près une créature toutes ces secondes (pour juger de ses moyens).
local CATCH_SECONDS = 5
-- Une créature plus proche que ça vaut le détour.
local CREATURE_DETOUR = 16
local SEED_BUDGET = 60
local EGG_BUDGET = 90
-- Ordre dans lequel le joueur monte ses compétences, à niveau égal.
local SKILLS = {
	"fastPlacers",
	"fastComposters",
	"greenHands",
	"bigBag",
	"treeSlots",
}

local Bot = {}

export type Options = {
	efficiency: number?,
	seed: number?,
	machinesOnly: boolean?, -- sans graines ni œufs
	noSkills: boolean?, -- sans dépenser de points de compétence
	shopPause: number?, -- secondes au moins entre deux visites au marchand
}

export type Result = {
	firstPurchase: number, -- minutes avant le premier achat (amélioration, graine, œuf)
	finished: number,
	purchases: number,
	coinsLeft: number,
	trees: number,
	eggs: number,
	income: number,
	skills: number, -- points dépensés
	shopping: number, -- minutes passées à aller chez le marchand
}

-- La meilleure graine ou le meilleur œuf que le joueur juge raisonnable à ce moment.
-- Seulement parmi les types ouverts (planète la plus loin atteinte).
local function chooseTier(
	income: number,
	seconds: number,
	bestPlanet: number,
	price: (LootConfig.Tier) -> number
): LootConfig.Tier
	local chosen = LootConfig.Tiers[1]
	for _, tier in LootConfig.Tiers do
		if price(tier) <= income * seconds and bestPlanet >= tier.Planet then
			chosen = tier
		end
	end
	return chosen
end

local function seedsInStock(data: PlayerData.Data): number
	local total = 0
	for _, tier in LootConfig.Tiers do
		total += data.seeds[tier.Key] or 0
	end
	return total
end

local function weakestTree(data: PlayerData.Data): PlayerData.Tree
	local weakest = data.trees[1]
	for _, tree in data.trees do
		if GameConfig.Tree.Kinds[tree.kind].DropInterval > GameConfig.Tree.Kinds[weakest.kind].DropInterval then
			weakest = tree
		end
	end
	return weakest
end

-- Le prochain achat souhaité : la dépense la moins chère une fois pondérée, machines
-- automatiques d'abord.
-- Renvoie aussi vrai si l'achat se fait sur l'île (œufs et graines) ; les améliorations se
-- prennent dans le ciel de la planète, sans quitter sa place. `skyOnly` : celles-ci seulement.
local function wish(
	data: PlayerData.Data,
	options: Options,
	skyOnly: boolean?
): (number?, ((PlanetSim.Sim) -> boolean)?, boolean)
	local bestPrice, bestWeighted, bestBuy, bestIsland = nil :: number?, math.huge, nil, false
	local function consider(price: number?, weight: number, buy: (PlanetSim.Sim) -> boolean, island: boolean?)
		if price and price * weight < bestWeighted then
			bestPrice, bestWeighted, bestBuy, bestIsland = price, price * weight, buy, island == true
		end
	end
	for _, upgrade in CreatureConfig.Upgrades do
		consider(Economy.creatureUpgradePrice(data, upgrade.Key), 1, function(sim)
			return sim:upgradeCreature(upgrade.Key)
		end)
	end
	for _, kind in GameConfig.ShopOrder do
		local weight = if Economy.owned(data, kind) == 0 then 0.35 else 1
		consider(Economy.machinePrice(data, kind), weight, function(sim)
			return sim:buy(kind)
		end)
	end
	consider(Economy.bagPrice(data), 1.2, function(sim)
		return sim:upgradeBag()
	end)
	for _, machine in data.machines do
		consider(Economy.upgradePrice(machine.kind, machine.level), 1, function(sim)
			return sim:upgradeMachine(machine.id)
		end)
	end
	if not options.machinesOnly and not skyOnly then
		local income = Economy.income(data) + Economy.creatureValue(data) / CATCH_SECONDS
		local seed = chooseTier(income, SEED_BUDGET, data.bestPlanet, function(tier)
			return tier.SeedPrice
		end)
		local planted = #data.trees + seedsInStock(data)
		local replacing = planted >= Economy.treeLimit(data)
		-- Une fois la planète pleine, on ne remplace que par de meilleures graines.
		if not replacing or (seed ~= LootConfig.Tiers[1] and seedsInStock(data) == 0) then
			consider(seed.SeedPrice, if replacing then 1.5 else 0.7, function(sim)
				return sim:buySeed(seed.Key)
			end, true)
		end
		local egg = chooseTier(income, EGG_BUDGET, data.bestPlanet, function(tier)
			return tier.EggPrice
		end)
		consider(egg.EggPrice, if #data.active < AnimalConfig.MaxActive then 0.6 else 1.2, function(sim)
			return sim:buyEgg(egg.Key)
		end, true)
	end
	return bestPrice, bestBuy, bestIsland
end

-- Une tuile libre près d'un point, et l'endroit d'où y poser un objet.
local function freeSpot(sim: PlanetSim.Sim, near: Vector3, minimum: number): (number?, Vector3)
	local best, bestDistance = nil :: number?, math.huge
	for _, tile in sim.data.tiles do
		local distance = sim.surface:distance(sim:tileCenter(tile), near)
		if
			distance > minimum
			and distance < bestDistance
			and PlanetSim.isFree(sim.data.planet, sim.data.trees, sim.data.machines, tile)
		then
			best, bestDistance = tile, distance
		end
	end
	if not best then
		return nil, near
	end
	return best, (sim:tileCenter(best) + Vector3.new(0.12, 0, 0.12)).Unit
end

local function arrange(sim: PlanetSim.Sim)
	local data = sim.data
	local kind = sim:kind()
	local grove = sim:tileCenter(CubeSphere.refId(kind.Tree, kind.TilesPerEdge))
	for _, machine in data.machines do
		if machine.tile == 0 then
			local tile, stand = freeSpot(sim, grove, 5)
			if tile then
				sim:placeMachine(machine.id, tile, stand)
			end
		end
	end
	for _, tier in LootConfig.Tiers do
		while (data.seeds[tier.Key] or 0) > 0 do
			if #data.trees >= Economy.treeLimit(data) then
				local weakest = weakestTree(data)
				local worth = tier ~= LootConfig.Tiers[1]
				if not worth or Loot.rank(weakest.kind) > 2 then
					break
				end
				sim:removeTree(weakest.id)
			end
			local tile, stand = freeSpot(sim, grove, 5)
			if not tile or not sim:plantSeed(tier.Key, tile, stand) then
				break
			end
		end
	end
	-- Les arbres rangés les plus rares reprennent les places libres.
	table.sort(data.storedTrees, function(a, b)
		return Loot.rank(a.kind) > Loot.rank(b.kind)
	end)
	for _, stored in table.clone(data.storedTrees) do
		local tile, stand = freeSpot(sim, grove, 5)
		if stored.planet == data.planet and tile and #data.trees < Economy.treeLimit(data) then
			sim:plantStored(stored.id, tile, stand)
		end
	end
	-- Fusionne tout ce qui peut l'être, puis met les trois meilleurs animaux au travail,
	-- sans dépasser un par rôle quand c'est possible.
	local merged = true
	while merged do
		merged = false
		for key, count in table.clone(data.animals) do
			if count >= AnimalConfig.FusionCount and sim:fuse(key) then
				merged = true
			end
		end
	end
	local keys = {}
	for key in data.animals do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local first, second = Economy.animalRate(a), Economy.animalRate(b)
		return if first ~= second then first > second else a < b
	end)
	while #data.active > 0 do
		sim:unequip(1)
	end
	local used: { [string]: boolean } = {}
	for _, key in keys do
		local role = Loot.parseSpecies((PlayerData.parseAnimal(key)))
		if role and not used[role] and #data.active < AnimalConfig.MaxActive then
			used[role] = sim:equip(key)
		end
	end
	for _, key in keys do
		if #data.active < AnimalConfig.MaxActive then
			sim:equip(key)
		end
	end
end

-- Dépense les points : toujours dans la compétence la moins avancée.
local function train(sim: PlanetSim.Sim)
	while Skills.points(sim.data) > 0 do
		local best: string? = nil
		for _, key in SKILLS do
			local level = Skills.level(sim.data, key)
			if Skills.unlocked(sim.data, key) and level < Skills.maxLevel(sim.data, key) and (not best or level < Skills.level(sim.data, best)) then
				best = key
			end
		end
		if not best or not sim:learn(best) then
			return
		end
	end
end

-- Les reliques que le joueur pose sur ses socles, les plus utiles pour construire d'abord.
local RELICS = { "build", "recycle", "leaves", "coins" }

local function decorate(sim: PlanetSim.Sim)
	for _, past in sim.data.history do
		if not Relics.on(sim.data, past.planet) then
			for _, key in RELICS do
				if Relics.level(sim.data, key) > 0 and not Relics.placedOn(sim.data, key) then
					sim:placeRelic(past.planet, key)
					break
				end
			end
		end
	end
end

function Bot.play(data: PlayerData.Data, options: Options?): Result
	local chosen: Options = options or {}
	local sim = PlanetSim.new(data, chosen.seed or 42)
	local kind = sim:kind()
	local up = sim:tileCenter(CubeSphere.refId(kind.Spawn, kind.TilesPerEdge))
	local portal = sim:tileCenter(CubeSphere.refId(kind.Portal, kind.TilesPerEdge))
	local walk = MovementConfig.WalkSpeed * PlanetCatalog.stretch(kind.TilesPerEdge) * (chosen.efficiency or EFFICIENCY)

	local time, away, steps = 0, 0, 0
	local firstPurchase, purchases = math.huge, 0
	local shopping = 0
	local back = -math.huge -- heure du dernier retour du marchand
	local mode = "collect"
	local sinceArrange = 0

	while not sim:isComplete() and time < LIMIT do
		time += DT
		steps += 1
		if steps % 3000 == 0 then
			task.wait()
		end
		sinceArrange += DT
		if steps % 100 == 0 and not chosen.noSkills then
			train(sim)
		end
		if sinceArrange >= 30 and away <= 0 then
			sinceArrange = 0
			arrange(sim) -- les graines tombées des arbres
		end

		if away > 0 then
			away -= DT
			shopping += DT
			sim:step(DT, nil)
			if away <= 0 then
				back = time
				local price, buy = wish(sim.data, chosen)
				local bought = 0
				while price and buy and sim.data.coins >= price and bought < 25 do
					check(buy(sim), "achat refusé")
					purchases += 1
					bought += 1
					firstPurchase = math.min(firstPurchase, time)
					price, buy = wish(sim.data, chosen)
				end
				arrange(sim)
			end
			sim:drain()
			continue
		end

		local price, buy, island = wish(sim.data, chosen)
		-- Les améliorations du ciel : achetées tout de suite.
		while price and buy and not island and sim.data.coins >= price do
			check(buy(sim), "achat refusé")
			purchases += 1
			firstPurchase = math.min(firstPurchase, time)
			price, buy, island = wish(sim.data, chosen)
		end
		-- En attendant d'aller sur l'île, le surplus va dans les améliorations du ciel, sans
		-- entamer ce que coûtera l'achat prévu là-bas.
		if island and price then
			local skyPrice, skyBuy = wish(sim.data, chosen, true)
			while skyPrice and skyBuy and sim.data.coins - skyPrice >= price do
				check(skyBuy(sim), "achat refusé")
				purchases += 1
				firstPurchase = math.min(firstPurchase, time)
				skyPrice, skyBuy = wish(sim.data, chosen, true)
			end
		end
		local goShopping = island
			and price ~= nil
			and sim.data.coins >= price
			and time - back >= (chosen.shopPause or SHOP_PAUSE)
		local capacity = Economy.bagCapacity(sim.data)

		if sim.data.leaves >= capacity then
			mode = "deposit"
		elseif mode == "deposit" and sim.data.leaves == 0 then
			mode = "collect"
		end
		if sim.data.blocks >= 8 then
			mode = "build"
		elseif mode == "build" and sim.data.blocks < 1 then
			mode = "collect"
		end

		local target: Vector3? = nil
		if goShopping then
			shopping += DT
			target = portal
			if sim.surface:distance(up, portal) < 3 then
				away = SHOP_TRIP
			end
		elseif mode == "build" then
			local bestDot = -2
			for tile in sim.surface.frontier do
				local dot = sim:tileCenter(tile):Dot(up)
				if dot > bestDot then
					target, bestDot = sim:tileCenter(tile), dot
				end
			end
		elseif mode == "collect" then
			local bestDot = -2
			for _, leaf in sim.leaves do
				if leaf.up:Dot(up) > bestDot then
					target, bestDot = leaf.up, leaf.up:Dot(up)
				end
			end
			-- Une créature proche passe avant les feuilles : elle rapporte les pièces.
			local closest = math.cos(CREATURE_DETOUR / sim.surface.radius)
			for _, creature in sim.creatures do
				local at = Creatures.position(creature)
				if at:Dot(up) > closest then
					target, closest = at, at:Dot(up)
				end
			end
			if not target then
				-- Rien à ramasser : déposer ce qu'on a, ou poser les blocs prêts.
				if sim.data.leaves > 0 then
					mode = "deposit"
				elseif sim.data.blocks >= 1 then
					mode = "build"
				end
			end
		end
		if mode == "deposit" and not goShopping then
			for _, machine in sim.data.machines do
				if machine.kind == "basic" then
					target = sim:tileCenter(machine.tile)
				end
			end
		end

		if target then
			local angle = math.acos(math.clamp(up:Dot(target), -1, 1))
			local stride = walk * Economy.walkFactor(sim.data) * DT / sim.surface.radius
			if angle > stride then
				local axis = up:Cross(target).Unit
				up = CFrame.fromAxisAngle(axis, stride):VectorToWorldSpace(up).Unit
			else
				up = target
			end
		end
		sim:step(DT, up)
		sim:drain()
	end

	local eggs = sim.data.eggsTotal
	return {
		firstPurchase = firstPurchase / 60,
		finished = if sim:isComplete() then time / 60 else math.huge,
		purchases = purchases,
		coinsLeft = sim.data.coins,
		trees = #sim.data.trees,
		eggs = eggs,
		income = Economy.income(sim.data),
		shopping = shopping / 60,
		skills = (function()
			local spent = 0
			for _, level in sim.data.skills do
				spent += level
			end
			return spent
		end)(),
	}
end

-- Une partie qui enchaîne les planètes depuis la Terre, en gardant tout ce que garde la
-- décollage et en posant ses reliques ; renvoie le résultat de chaque planète.
-- La partie à la fin du dernier `chain`, pour l'examiner.
Bot.lastData = nil :: PlayerData.Data?

function Bot.chain(count: number, options: Options?): { Result }
	local chosen: Options = if options then table.clone(options) else {}
	chosen.shopPause = chosen.shopPause or CHAIN_SHOP_PAUSE
	local data = PlayerData.template()
	local results = {}
	for planet = 1, count do
		table.insert(results, Bot.play(data, chosen))
		if planet < count then
			local sim = PlanetSim.new(data, (chosen.seed or 42) + planet)
			check(sim:rebirth(), `décollage après la planète {planet}`)
			decorate(sim)
		end
	end
	Bot.lastData = data
	return results
end

return Bot
