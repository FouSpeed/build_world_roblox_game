--!strict
-- Anciennes sauvegardes, changement de taille des planètes, gains hors ligne et charge de
-- calcul avec beaucoup d'arbres.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Resize = require(Shared.Game.Resize)
local StudioTools = require(ServerScriptService.Server.StudioTools)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Sauvegardes et absence")

-- Une partie telle que la phase 1 l'enregistrait : planète de taille `n`, `placed` tuiles.
local function version1(planet: number, n: number, placed: number): any
	local face = CubeSphere.faceIndex("Top")
	local anchor = CubeSphere.center(CubeSphere.tileId(face, n // 2, n // 2, n), n)
	local ids = {}
	for tile = 1, CubeSphere.tileCount(n) do
		table.insert(ids, tile)
	end
	table.sort(ids, function(a, b)
		local first, second = CubeSphere.center(a, n):Dot(anchor), CubeSphere.center(b, n):Dot(anchor)
		return if first ~= second then first > second else a < b
	end)
	local tiles = {}
	for index = 1, placed do
		tiles[index] = ids[index]
	end
	return {
		version = 1,
		planet = planet,
		rebirths = planet - 1,
		crystals = planet - 1,
		xp = 1234,
		coins = 567,
		leaves = 8,
		hopper = 9,
		compost = 1,
		blocks = 42,
		bagLevel = 3,
		tiles = tiles,
		machines = {
			{ id = 1, kind = "basic", level = 2, tile = tiles[10] },
			{ id = 2, kind = "collector", level = 4, tile = tiles[20] },
			{ id = 3, kind = "placer", level = 1, tile = 0 },
		},
		nextMachineId = 4,
		trees = { { tile = tiles[5], kind = "basic" } },
		history = if planet > 1 then { { planet = 1, trees = { { tile = 700, kind = "basic" } } } } else {},
		tutorial = 6,
		playTime = 3000,
	}
end

-- Comme au chargement : ProfileStore ajoute les champs manquants du modèle.
local function reconcile(save: any): any
	for key, value in PlayerData.template() :: any do
		if save[key] == nil then
			save[key] = value
		end
	end
	return save
end

local function connected(tiles: { number }, n: number): boolean
	local placed: { [number]: boolean } = {}
	for _, tile in tiles do
		placed[tile] = true
	end
	local neighbors = CubeSphere.neighbors(n)
	local seen = { [tiles[1]] = true }
	local queue, count = { tiles[1] }, 1
	while #queue > 0 do
		local tile = table.remove(queue) :: number
		for _, other in neighbors[tile] do
			if placed[other] and not seen[other] then
				seen[other] = true
				count += 1
				table.insert(queue, other)
			end
		end
	end
	return count == #tiles
end

suite:test("une sauvegarde de la phase 1 est reprise sans rien perdre", function()
	local n = 14 -- taille de la Roche en phase 1
	local save = version1(2, n, 400)
	local before = HttpService:JSONDecode(HttpService:JSONEncode(save))
	local sim = PlanetSim.new(reconcile(save), 1)
	local data = sim.data
	check(data.version == PlayerData.VERSION, "version")
	for _, key in { "planet", "rebirths", "crystals", "xp", "coins", "leaves", "hopper", "compost", "blocks" } do
		check((data :: any)[key] == before[key], `{key} : {(data :: any)[key]}`)
	end
	check(data.bagLevel == 3 and data.tutorial == 6 and data.playTime == 3000, "progression")
	check(#data.machines == 3 and data.machines[2].level == 4 and data.machines[3].tile == 0, "machines")
	check(#data.trees == 1 and data.trees[1].kind == "basic" and data.trees[1].id ~= nil, "arbre")
	check(Economy.levelOf(data, data.trees[1]) == 1, "niveau d'un ancien arbre")
	check(#data.history == 1 and #data.history[1].trees == 1, "planète terminée")
	check(data.history[1].trees[1].id ~= data.trees[1].id, "numéros d'arbres en double")
	check(data.lastSeen == 0 and data.clock == 0, "absence inventée")
	-- La Roche a grandi depuis : même pourcentage de construction.
	local total = CubeSphere.tileCount(PlanetCatalog.Planets[2].TilesPerEdge)
	check(math.abs(#data.tiles / total - 400 / CubeSphere.tileCount(n)) < 2 / total, `{#data.tiles} tuiles`)
	check(data.tilesPerEdge == PlanetCatalog.Planets[2].TilesPerEdge, "taille non enregistrée")
	local again = PlanetSim.new(HttpService:JSONDecode(HttpService:JSONEncode(data)), 1)
	check(#again.data.tiles == #data.tiles and #again.data.trees == 1, "seconde reprise différente")
	return nil
end)

suite:test("une planète qui change de taille garde son pourcentage et ses objets", function()
	local lines = {}
	for _, oldN in { 8, 12, 20 } do
		local oldTotal = CubeSphere.tileCount(oldN)
		for _, share in { 0.15, 0.6, 0.995, 1 } do
			local placed = math.floor(oldTotal * share)
			local save = version1(1, oldN, placed)
			local oldMachine, oldTree = save.machines[2].tile, save.trees[1].tile
			reconcile(save)
			save.version = PlayerData.VERSION
			save.tilesPerEdge = oldN
			save.trees[1].id, save.trees[1].birth = 1, 0
			PlayerData.migrate(save)
			local n = PlanetCatalog.Planets[1].TilesPerEdge
			local total = CubeSphere.tileCount(n)
			if share == 1 then
				check(#save.tiles == total, `{oldN} : planète terminée devenue incomplète`)
			else
				check(#save.tiles < total, "planète terminée par erreur")
				check(math.abs(#save.tiles / total - placed / oldTotal) < 2 / total, `{oldN} {share} : {#save.tiles}`)
			end
			check(connected(save.tiles, n), "planète en plusieurs morceaux")
			local seen: { [number]: boolean } = {}
			for _, tile in save.tiles do
				check(not seen[tile], "tuile en double")
				seen[tile] = true
			end
			local used: { [number]: boolean } = {}
			for _, object in { save.machines[1], save.machines[2], save.trees[1] } do
				check(seen[object.tile] and not used[object.tile], "objet mal replacé")
				used[object.tile] = true
			end
			check(save.machines[3].tile == 0, "machine rangée posée")
			for _, pair in { { oldMachine, save.machines[2].tile }, { oldTree, save.trees[1].tile } } do
				local gap = math.deg(math.acos(math.clamp(
					CubeSphere.center(pair[1], oldN):Dot(CubeSphere.center(pair[2], n)),
					-1,
					1
				)))
				check(gap < 25, `objet déplacé de {gap}°`)
			end
		end
		table.insert(lines, `{oldN} → {PlanetCatalog.Planets[1].TilesPerEdge}`)
		task.wait()
	end
	-- Les planètes terminées gardent leurs arbres.
	local save = reconcile(version1(2, 14, 300))
	PlayerData.migrate(save)
	save.history[1].tilesPerEdge = 8
	save.history[1].trees[1].tile = 100
	Resize.apply(save)
	check(#save.history[1].trees == 1 and save.history[1].tilesPerEdge == PlanetCatalog.Planets[1].TilesPerEdge, "histoire")
	return table.concat(lines, ", ")
end)

-- Une partie avec de quoi produire seule.
local function equipped(): PlanetSim.Sim
	local sim = Helpers.newSim()
	Helpers.fill(sim, sim.surface.totalCount - 200)
	sim.data.coins = 1e7
	for _, kind in { "collector", "composter", "placer" } do
		sim:buy(kind)
		local machine = sim.data.machines[#sim.data.machines]
		local tile, stand = Helpers.spot(sim)
		assert(tile and sim:placeMachine(machine.id, tile, stand), "pose")
	end
	for _, species in { "collector_epic", "placer_epic", "recycler_epic" } do
		sim.data.animals[`{species}:0`] = 1
		sim:equip(`{species}:0`)
	end
	sim.data.coins = 0
	sim:drain()
	return sim
end

suite:test("hors ligne : tout produit à 50 %, pendant 4 heures au plus", function()
	local sim = equipped()
	local income = Economy.income(sim.data)
	local summary = sim:absent(600)
	check(summary.seconds == 600 and sim.data.clock == 600, "durée")
	check(sim.data.coins >= income * 600 * 0.5 - 1, `{sim.data.coins} pièces`)
	check(sim.data.coins <= Economy.income(sim.data) * 600 * 0.5 + 1, "plus de 50 %")
	check(summary.tiles > 0 and summary.blocks > 0 and summary.leaves > 0, "rien de produit")
	check(sim.data.blocks >= 0 and sim.data.hopper >= 0, "stocks négatifs")
	check(next(sim.data.seeds) == nil, "graine tombée hors ligne")
	check(#sim.data.tiles == sim.surface.placedCount, "tuiles incohérentes")
	local long, longer = equipped(), equipped()
	local four = long:absent(4 * 3600)
	local ten = longer:absent(10 * 3600)
	check(ten.seconds == 4 * 3600 and math.abs(ten.coins - four.coins) <= 1, "plus de 4 heures comptées")
	check(longer.data.clock == 4 * 3600, "niveaux au-delà de 4 heures")
	check(Economy.levelOf(longer.data, longer.data.trees[1]) == Economy.treeLevel(4 * 3600), "niveau hors ligne")
	return `10 min : {summary.coins} pièces, {summary.tiles} tuiles ; 4 h : {four.coins} pièces, {four.tiles} tuiles`
end)

suite:test("hors ligne : la construction s'arrête à 99 %", function()
	local sim = equipped()
	local total = sim.surface.totalCount
	Helpers.fill(sim, math.floor(total * 0.04))
	sim.data.blocks = 100000
	sim:absent(4 * 3600)
	local limit = math.floor(total * GameConfig.Offline.BuildLimit)
	check(sim.surface.placedCount == limit, `{sim.surface.placedCount} / {total}`)
	check(not sim:isComplete(), "planète terminée hors ligne")
	sim:absent(4 * 3600)
	check(sim.surface.placedCount == limit, "la seconde absence construit encore")
	-- Une planète déjà au-delà de 99 % ne bouge pas.
	Helpers.fill(sim, 3)
	local placed = sim.surface.placedCount
	sim:absent(3600)
	check(sim.surface.placedCount == placed, "construit au-delà de 99 %")
	return `{limit} tuiles sur {total}`
end)

suite:test("hors ligne : sans machines ni animaux, seuls les arbres produisent", function()
	local sim = Helpers.newSim()
	local placed = sim.surface.placedCount
	local summary = sim:absent(3600)
	check(summary.coins > 0 and summary.tiles == 0 and summary.leaves == 0, "production sans machine")
	check(sim.surface.placedCount == placed, "construction sans poseur")
	check(sim.leafCount == Economy.groundLeafCap(1), `{sim.leafCount} feuilles au sol`)
	local chance = LootConfig.Drop.Chance
	LootConfig.Drop.Chance = 1
	sim:absent(3600)
	LootConfig.Drop.Chance = chance
	check(next(sim.data.seeds) == nil, "graine tombée hors ligne")
	return nil
end)

suite:test("40 arbres, des machines et des animaux se calculent vite", function()
	local sim = equipped()
	StudioTools.plantTrees(sim, 40)
	check(#sim.data.trees == 40, `{#sim.data.trees} arbres`)
	sim:drain()
	local ticks = 600
	local elapsed = 0
	for index = 1, ticks do
		local start = os.clock()
		sim:step(0.1, nil)
		sim:drain()
		elapsed += os.clock() - start
		if index % 100 == 0 then
			task.wait()
		end
	end
	local each = elapsed / ticks * 1000
	check(each < 2, `{each} ms par pas`)
	local start = os.clock()
	sim:absent(4 * 3600)
	local away = (os.clock() - start) * 1000
	check(away < 500, `absence calculée en {away} ms`)
	local save = #HttpService:JSONEncode(sim.data)
	check(save < 100000, `sauvegarde de {save} octets`)
	return string.format(
		"%.2f ms par pas et par joueur, 4 h d'absence en %.0f ms, sauvegarde de %d octets",
		each,
		away,
		save
	)
end)

return suite
