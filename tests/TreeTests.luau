--!strict
-- Arbres et graines : niveaux, plantation, limite, retrait, graines tombées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local TreeRules = require(Shared.Game.TreeRules)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Arbres et graines")

local ORDER = { "common", "rare", "epic", "legendary", "mythic", "celestial" }

suite:test("le niveau monte avec le temps, sans maximum", function()
	check(Economy.treeLevel(0) == 1, "niveau de départ")
	for _, level in { 2, 10, 25, 50, 100, 1000 } do
		local growth = Economy.growthFor(level)
		check(Economy.treeLevel(growth + 0.01) == level, `niveau {level}`)
		check(Economy.treeLevel(growth - 1) == level - 1, `juste avant {level}`)
	end
	local sim = Helpers.newSim()
	sim.data.clock += Economy.growthFor(5)
	check(Economy.levelOf(sim.data, sim.data.trees[1]) == 5, "l'arbre ne grandit pas")
	local coins = sim.data.coins
	check(coins == 0, "le niveau ne s'achète pas")
	return string.format(
		"niveau 10 en %d min, 25 en %.1f h, 50 en %.1f h",
		math.round(Economy.growthFor(10) / 60),
		Economy.growthFor(25) / 3600,
		Economy.growthFor(50) / 3600
	)
end)

suite:test("un arbre grossit aux niveaux 10, 25, 50 et 100, jusqu'à une taille maximale", function()
	for _, level in { 10, 25, 50, 100 } do
		check(Economy.treeScale(level) > Economy.treeScale(level - 1), `pas de palier au niveau {level}`)
	end
	check(Economy.treeScale(11) == Economy.treeScale(24), "taille entre deux paliers")
	check(Economy.treeScale(150) > Economy.treeScale(100), "ne grandit plus après 100")
	check(Economy.treeScale(10000) == GameConfig.Tree.MaxScale, "pas de taille maximale")
	return nil
end)

suite:test("la rareté et le niveau augmentent feuilles et graines", function()
	local previousLeaves = Economy.leafRate("basic", 1)
	for _, kind in ORDER do
		local leaves = Economy.leafRate(kind, 1)
		check(leaves > previousLeaves, `{kind} pas meilleur`)
		previousLeaves = leaves
		check(Economy.leafRate(kind, 20) > leaves, `{kind} : niveau`)
	end
	-- Qualité moyenne de la graine tombée : le rang moyen de la graine.
	local function quality(kind: string, level: number): number
		local sum, total = 0, 0
		for index, outcome in Loot.dropOutcomes(kind, level) do
			sum += index * outcome.chance
			total += outcome.chance
		end
		check(math.abs(total - 100) < 1e-6, "chances des graines tombées")
		return sum / total
	end
	local previous = quality("basic", 1)
	for _, kind in ORDER do
		check(quality(kind, 1) > previous, `{kind} : graine pas meilleure`)
		previous = quality(kind, 1)
		check(quality(kind, 100) > previous, `{kind} niveau 100`)
	end
	local lines = {}
	for _, sample in { { "basic", 1 }, { "celestial", 100 } } do
		local parts = {}
		for _, outcome in Loot.dropOutcomes(sample[1] :: string, sample[2] :: number) do
			table.insert(parts, string.format("%s %.1f %%", outcome.key, outcome.chance))
		end
		table.insert(lines, `{sample[1]} niv. {sample[2]} : {table.concat(parts, ", ")}`)
	end
	return table.concat(lines, " | ")
end)

suite:test("une graine plantée donne un arbre tiré avec les chances de son type", function()
	local counts: { [string]: number } = {}
	for seed = 1, 400 do
		local sim = Helpers.newSim(seed)
		sim.data.coins = LootConfig.Tiers[1].SeedPrice
		check(sim:buySeed("simple") and sim.data.coins == 0, "achat de graine")
		check(Helpers.plantSeed(sim, "simple"), "plantation refusée")
		local tree = sim.data.trees[#sim.data.trees]
		counts[tree.kind] = (counts[tree.kind] or 0) + 1
		check(next(sim.data.seeds) == nil, "graine non consommée")
		check(Economy.levelOf(sim.data, tree) == 1, "niveau de départ")
		if seed % 100 == 0 then
			task.wait()
		end
	end
	check(counts.mythic == nil and counts.celestial == nil, "rareté impossible")
	check(counts.common > 220 and counts.common < 340, `{counts.common} communs sur 400`)
	return `{counts.common} communs, {counts.rare} rares sur 400`
end)

suite:test("on plante sur une tuile posée, libre et proche", function()
	local sim = Helpers.newSim()
	sim.data.seeds.simple = 3
	local tile, stand = Helpers.spot(sim)
	assert(tile)
	check(not sim:plantSeed("simple", sim.data.trees[1].tile, stand), "sur un arbre")
	check(not sim:plantSeed("simple", next(sim.surface.frontier) :: number, stand), "dans le vide")
	check(not sim:plantSeed("simple", tile, -stand), "de très loin")
	check(not sim:plantSeed("simple", tile, nil), "sans être sur la planète")
	check(not sim:plantSeed("simple", tile, sim:tileCenter(tile)), "sous les pieds")
	check(not sim:plantSeed("golden", tile, stand), "sans cette graine")
	check(not sim:plantSeed("inconnue", tile, stand), "graine inconnue")
	check(sim.data.seeds.simple == 3, "graines consommées")
	check(sim:plantSeed("simple", tile, stand), "plantation refusée")
	check(#sim.surface.obstacles == 0 and sim.data.seeds.simple == 2, "compte des graines")
	return nil
end)

suite:test("15 arbres au maximum par planète", function()
	local sim = Helpers.newSim()
	Helpers.fill(sim, 400)
	sim.data.seeds.simple = 30
	for _ = 2, GameConfig.Tree.Limit do
		check(Helpers.plantSeed(sim, "simple"), "plantation refusée")
	end
	check(#sim.data.trees == 15, `{#sim.data.trees} arbres`)
	check(not Helpers.plantSeed(sim, "simple"), "seizième arbre")
	table.insert(sim.data.storedTrees, { id = 999, kind = "rare", planet = 1, growth = 0 })
	check(not Helpers.plantStored(sim, 999), "seizième arbre depuis l'inventaire")
	check(sim.data.seeds.simple == 30 - 14, "graine perdue")
	return nil
end)

suite:test("les graines se plantent partout, les arbres rangés restent liés à leur planète", function()
	local sim = Helpers.newSim()
	table.insert(sim.data.storedTrees, { id = 999, kind = "rare", planet = 2, growth = 0 })
	check(not Helpers.plantStored(sim, 999), "arbre d'une autre planète")
	sim.data.seeds.golden = 2
	check(Helpers.plantSeed(sim, "golden"), "graine sur la Terre")
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	check(sim.data.seeds.golden == 1, "graines perdues à la renaissance")
	check(Helpers.plantSeed(sim, "golden"), "graine achetée sur la Terre refusée sur la Roche")
	check(sim.data.seeds.golden == nil, "graine non consommée")
	check(Helpers.plantStored(sim, 999), "arbre de la Roche")
	-- Une ancienne partie (graines rangées par planète) : les graines s'additionnent.
	local old = PlayerData.template()
	old.version = 7
	old.seeds = { ["1:simple"] = 2, ["2:simple"] = 3, ["11:golden"] = 1 }
	PlayerData.migrate(old)
	check(old.seeds.simple == 5 and old.seeds.golden == 1, "graines mal converties")
	local count = 0
	for _ in old.seeds do
		count += 1
	end
	check(count == 2, "anciennes clés gardées")
	return nil
end)

suite:test("un arbre enlevé garde son niveau, un arbre basique est détruit", function()
	local sim = Helpers.newSim()
	sim.data.seeds.rare = 1
	check(Helpers.plantSeed(sim, "rare"), "plantation")
	local tree = sim.data.trees[2]
	sim.data.clock += Economy.growthFor(12) + 1
	check(sim:removeTree(tree.id), "retrait")
	local stored = sim.data.storedTrees[1]
	check(stored.kind == "rare" and stored.planet == 1 and Economy.treeLevel(stored.growth) == 12, "arbre rangé")
	sim.data.clock += Economy.growthFor(40)
	check(Economy.treeLevel(sim.data.storedTrees[1].growth) == 12, "il pousse dans l'inventaire")
	check(Helpers.plantStored(sim, stored.id), "replantation")
	check(Economy.levelOf(sim.data, sim.data.trees[2]) == 12, "niveau perdu")
	check(#sim.data.storedTrees == 0, "arbre en double")
	local basic = sim.data.trees[1]
	check(sim:removeTree(basic.id), "retrait du basique")
	check(#sim.data.storedTrees == 0 and #sim.data.trees == 1, "le basique n'est pas détruit")
	check(not sim:removeTree(basic.id), "retrait deux fois")
	return nil
end)

suite:test("un joueur sans rien à planter reçoit un arbre basique gratuit", function()
	local sim = Helpers.newSim()
	check(sim:removeTree(sim.data.trees[1].id), "retrait")
	check(#sim.data.storedTrees == 1 and sim.data.storedTrees[1].kind == "basic", "pas d'arbre offert")
	check(Helpers.plantStored(sim, sim.data.storedTrees[1].id), "plantation de l'arbre offert")
	-- Rien d'offert s'il reste une graine ou un arbre rangé pour cette planète.
	sim.data.seeds.simple = 1
	sim:removeTree(sim.data.trees[1].id)
	check(#sim.data.storedTrees == 0, "arbre offert malgré une graine")
	sim.data.seeds = {}
	table.insert(sim.data.storedTrees, { id = 500, kind = "epic", planet = 1, growth = 0 })
	check(Helpers.plantStored(sim, 500), "plantation")
	sim:removeTree(500)
	check(#sim.data.storedTrees == 1 and sim.data.storedTrees[1].id == 500, "arbre offert en trop")
	-- Un arbre rangé d'une autre planète ne compte pas.
	local other = Helpers.newSim()
	table.insert(other.data.storedTrees, { id = 501, kind = "epic", planet = 2, growth = 0 })
	other:removeTree(other.data.trees[1].id)
	check(#other.data.storedTrees == 2 and other.data.storedTrees[2].kind == "basic", "arbre non offert")
	return nil
end)

suite:test("les arbres des planètes terminées grandissent", function()
	local sim = Helpers.newSim()
	sim.data.seeds.celestial = 1
	Helpers.plantSeed(sim, "celestial")
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	local past = sim.data.history[1].trees
	check(#past == 2, "arbres oubliés")
	check(#sim.data.trees == 1 and sim.data.trees[1].kind == "basic", "arbre de la nouvelle planète")
	sim.data.clock += Economy.growthFor(30)
	check(Economy.levelOf(sim.data, past[2]) >= 30, "l'arbre laissé ne grandit pas")
	return nil
end)

suite:test("chaque feuille tombée a 0,1 % de chances de donner une graine", function()
	check(LootConfig.Drop.Chance == 0.001, "chance modifiée")
	local chance = LootConfig.Drop.Chance
	LootConfig.Drop.Chance = 0.05 -- plus grande le temps de la mesure
	local sim = Helpers.newSim(11)
	local leaves, seeds = 0, 0
	local ok, problem = pcall(function()
		for index = 1, 60000 do
			sim:step(0.5, nil)
			for _, event in sim:drain() do
				if event.type == "leaf" then
					leaves += 1
				elseif event.type == "seed" then
					seeds += 1
				end
			end
			-- Le sol est vidé pour que les feuilles continuent à tomber.
			table.clear(sim.leaves)
			sim.leafCount = 0
			sim.data.clock = 0
			if index % 5000 == 0 then
				task.wait()
			end
		end
	end)
	LootConfig.Drop.Chance = chance
	check(ok, tostring(problem))
	local total = 0
	for key, count in sim.data.seeds do
		check(not string.find(key, ":", 1, true), "graine rangée par planète")
		total += count
	end
	check(total == seeds, "graines hors inventaire")
	local ratio = seeds / leaves
	check(math.abs(ratio - 0.05) < 0.006, `{ratio} graine par feuille`)
	return `{seeds} graines pour {leaves} feuilles (mesure à 5 %)`
end)

suite:test("une case libre entre deux arbres, et entre un arbre et le composteur", function()
	local sim = Helpers.newSim()
	local kind = sim:kind()
	local n = kind.TilesPerEdge
	local top = CubeSphere.faceIndex("Top")
	local tree = kind.Tree
	local stand = sim:tileCenter(CubeSphere.refId(kind.Spawn, n))
	sim.data.seeds.simple = 3
	local function at(di: number, dj: number): number
		return CubeSphere.tileId(top, tree.I + di, tree.J + dj, n)
	end
	check(not sim:plantSeed("simple", at(1, 0), stand), "collé à l'arbre")
	check(not sim:plantSeed("simple", at(1, 1), stand), "en diagonale de l'arbre")
	local events = sim:drain()
	local warned = false
	for _, event in events do
		warned = warned or (event.type == "notice" and event.key == "notice.spacing")
	end
	check(warned, "message d'espacement manquant")
	check(sim:plantSeed("simple", at(2, 0), stand), "refusé à deux cases")
	local composter = sim.data.machines[1].tile
	local face, i, j = CubeSphere.fromId(composter, n)
	check(SimCore.crowded(n, sim.data.trees, sim.data.machines, CubeSphere.tileId(face, i, j - 1, n)), "collé au composteur")
	return nil
end)

suite:test("« Planter tout » plante tout, espacé, jusqu'à la limite", function()
	local sim = Helpers.newSim()
	Helpers.fill(sim, 0)
	local data = sim.data
	data.seeds.simple = 4
	data.seeds.stellar = 1
	table.insert(data.storedTrees, { id = data.nextTreeId, kind = "epic", planet = 1, growth = 120 })
	data.nextTreeId += 1
	table.insert(data.storedTrees, { id = data.nextTreeId, kind = "rare", planet = 2, growth = 0 })
	data.nextTreeId += 1
	local before = #data.trees
	check(sim:plantAll() == 6, `{#data.trees - before} arbres plantés`)
	check((data.seeds.simple or 0) == 0 and (data.seeds.stellar or 0) == 0, "graines restantes")
	check(#data.storedTrees == 1 and data.storedTrees[1].planet == 2, "arbre d'une autre planète planté")
	local n = sim:kind().TilesPerEdge
	for index, tree in data.trees do
		local others = table.clone(data.trees)
		table.remove(others, index)
		check(not SimCore.crowded(n, others, data.machines, tree.tile), "arbres collés")
	end
	data.seeds.simple = 100
	sim:plantAll()
	check(#data.trees == Economy.treeLimit(data), `{#data.trees} arbres pour {Economy.treeLimit(data)} places`)
	check(sim:plantAll() == 0, "au-delà de la limite")
	check(PlanetSim.isFree(1, data.trees, data.machines, data.trees[1].tile) == false, "case occupée libre")
	return `{#data.trees} arbres`
end)

suite:test("sans place : la graine est tirée, échangée contre l'arbre le plus faible ou perdue", function()
	local sim = Helpers.newSim()
	local data = sim.data
	Helpers.fill(sim, 400)
	local limit = Economy.treeLimit(data)
	data.seeds.rare = limit
	check(not sim:plantExtra("rare"), "planté en trop avec de la place")
	check(data.seeds.rare == limit, "graine dépensée avec de la place")
	for _ = 1, limit - 1 do
		check(Helpers.plantSeed(sim, "rare"), "plantation")
	end
	check(#data.trees == limit and data.trees[1].kind == "basic", "planète pleine")
	local basic = data.trees[1]
	check(TreeRules.weakest(sim) == basic, "le plus faible est le basique")
	local function count(kind: string): number
		local n = 0
		for _, event: any in sim:drain() do
			n += if event.type == kind or (event.type == "notice" and event.key == kind) then 1 else 0
		end
		return n
	end
	sim:drain()

	-- Plus rare : proposé, puis accepté.
	data.seeds.common = 3
	check(sim:plantExtra("common") and data.seeds.common == 2, "graine non dépensée")
	check(count("swapOffer") == 1 and sim.swapOffer ~= nil, "échange non proposé")
	check(sim:answerSwap(true), "échange refusé")
	check(#data.trees == limit, "nombre d'arbres changé")
	local swapped = data.trees[1]
	check(swapped.kind == "common" and swapped.tile == basic.tile and swapped.id ~= basic.id, "mauvais échange")
	check(#data.storedTrees == 0, "l'arbre remplacé n'a pas disparu")
	check(not sim:answerSwap(true), "échange accepté deux fois")
	sim:drain()

	-- Pas plus rare : perdu.
	check(sim:plantExtra("common") and data.seeds.common == 1, "graine non dépensée")
	check(count("notice.extraLost") == 1 and sim.swapOffer == nil, "arbre pas plus rare gardé")
	check(data.trees[1].kind == "common" and #data.trees == limit, "arbres changés")

	-- Plus rare, mais refusé : perdu.
	data.seeds.epic = 1
	check(sim:plantExtra("epic") and sim.swapOffer ~= nil, "échange non proposé")
	check(not sim:answerSwap(false), "refus")
	check(data.trees[1].kind == "common" and sim.swapOffer == nil and data.seeds.epic == nil, "refus mal fait")

	-- Échange automatique : sans question.
	sim:setAutoSwap(true)
	sim:drain()
	data.seeds.legendary = 1
	check(sim:plantExtra("legendary"), "plantation automatique")
	check(sim.swapOffer == nil and count("swapOffer") == 0, "question posée malgré le réglage")
	check(data.trees[1].kind == "legendary", "pas d'échange automatique")

	-- Le réglage est sauvegardé, désactivé dans les anciennes parties.
	local old = PlayerData.template()
	old.autoSwap = nil :: any
	PlayerData.migrate(old)
	check(old.autoSwap == false, "réglage absent")
	return nil
end)

suite:test("planète pleine : « Planter tout » tire les graines une par une", function()
	local sim = Helpers.newSim()
	local data = sim.data
	Helpers.fill(sim, 400)
	local limit = Economy.treeLimit(data)
	data.seeds.rare = limit - 1
	for _ = 1, limit - 1 do
		check(Helpers.plantSeed(sim, "rare"), "plantation")
	end
	check(#data.trees == limit and data.trees[1].kind == "basic", "planète pleine")
	local function has(kind: string): boolean
		local found = false
		for _, event: any in sim:drain() do
			found = found or event.type == kind or (event.type == "notice" and event.key == kind)
		end
		return found
	end
	local delay = GameConfig.Tree.ExtraDelay
	sim:drain()

	-- Sans l'échange automatique : on demande d'abord, puis la meilleure graine en premier.
	data.seeds.epic = 2
	data.seeds.common = 1
	check(sim:plantAll() == 0 and sim.extraRun == nil, "lancé sans accord")
	check(has("extraAsk"), "pas de question")
	check(sim:startExtra() and sim.extraRun ~= nil and has("extraRun"), "pas lancé")
	TreeRules.stepExtra(sim, 0)
	check(data.seeds.epic == 1 and sim.swapOffer ~= nil, "première graine pas tirée")
	TreeRules.stepExtra(sim, delay * 5)
	check(data.seeds.epic == 1, "a continué sans attendre la réponse")
	sim:answerSwap(true)
	check(data.trees[1].kind == "epic", "pas échangé")
	TreeRules.stepExtra(sim, delay / 2)
	check(data.seeds.epic == 1, "trop vite")
	TreeRules.stepExtra(sim, delay)
	check(data.seeds.epic == nil and sim.swapOffer ~= nil, "deuxième graine pas tirée")
	sim:answerSwap(false)
	sim:drain()
	TreeRules.stepExtra(sim, delay)
	check(data.seeds.common == nil and has("notice.extraLost"), "graine commune pas perdue")
	TreeRules.stepExtra(sim, delay)
	check(sim.extraRun == nil and has("notice.extraDone"), "pas arrêté sans graine")
	check(#data.trees == limit, "nombre d'arbres changé")

	-- Avec l'échange automatique : tout de suite, sans question ; le bouton arrête.
	sim:setAutoSwap(true)
	data.seeds.legendary = 5
	sim:drain()
	check(sim:plantAll() == 0 and sim.extraRun ~= nil and not has("extraAsk"), "pas lancé tout de suite")
	TreeRules.stepExtra(sim, 0)
	check(sim.swapOffer == nil and data.seeds.legendary == 4, "question posée")
	local legendary = 0
	for _, tree in data.trees do
		legendary += if tree.kind == "legendary" then 1 else 0
	end
	check(legendary == 1, "pas échangé")
	TreeRules.stepExtra(sim, delay)
	check(data.seeds.legendary == 3, "pas de deuxième graine")
	sim:plantAll()
	check(sim.extraRun == nil, "pas arrêté par le bouton")
	TreeRules.stepExtra(sim, delay)
	check(data.seeds.legendary == 3, "continue après l'arrêt")

	-- Une place libérée ou une autre planète : ça s'arrête.
	check(sim:startExtra(), "pas relancé")
	table.remove(data.trees)
	TreeRules.stepExtra(sim, delay)
	check(sim.extraRun == nil and data.seeds.legendary == 3, "continue avec une place libre")
	check(not sim:startExtra(), "lancé avec une place libre")
	return nil
end)

suite:test("un arbre très rapide fait tomber moins de feuilles, qui en valent plusieurs", function()
	local sim = Helpers.newSim()
	local data = sim.data
	data.trees[1].kind = "celestial"
	data.trees[1].birth = data.clock - 60 * 300 ^ 1.5 -- niveau 301
	local rate = Economy.leafSpeed(data) * Economy.leafRate("celestial", Economy.levelOf(data, data.trees[1]))
	sim:drain()
	local pieces, total = 0, 0
	for _ = 1, 100 do
		sim:step(0.1, nil)
		for _, event in sim:drain() do
			if event.type == "leaf" then
				pieces += 1
				total += event.value
			end
		end
		-- Le sol est vidé pour que les feuilles continuent à tomber.
		table.clear(sim.leaves)
		sim.leafCount = 0
	end
	local limit = GameConfig.Tree.LeavesPerSecond
	check(pieces <= limit * 10 + 1, `{pieces} feuilles en 10 s`)
	check(math.abs(total - rate * 10) <= TreeRules.pieceValue(rate) + 1, `{total} feuilles pour {rate * 10} attendues`)
	check(TreeRules.pieceValue(limit * 0.9) == 1, "un arbre lent donne des feuilles simples")
	return `{pieces} feuilles qui en valent {total}`
end)

suite:test("les places libres au sol sont partagées entre les arbres", function()
	local sim = Helpers.newSim()
	local data = sim.data
	Helpers.fill(sim, 400)
	data.seeds.simple = 4
	for _ = 1, 4 do
		check(Helpers.plantSeed(sim, "simple"), "plantation refusée")
	end
	for _, tree in data.trees do
		tree.birth = data.clock - 60 * 200 ^ 1.5 -- des arbres rapides
	end
	local counts: { [number]: number } = {}
	local original = TreeRules.dropLeaf
	TreeRules.dropLeaf = function(s, tree, value)
		local dropped = original(s, tree, value)
		if dropped then
			counts[tree.id] = (counts[tree.id] or 0) + 1
		end
		return dropped
	end
	local ok, problem = pcall(function()
		-- Le sol se remplit, puis une seule feuille est ramassée à chaque pas.
		for _ = 1, 100 do
			sim:step(0.1, nil)
		end
		table.clear(counts)
		for _ = 1, 200 do
			local _, leaf = next(sim.leaves)
			if leaf then
				SimCore.removeLeaf(sim, leaf)
			end
			sim:step(0.1, nil)
		end
	end)
	TreeRules.dropLeaf = original
	check(ok, tostring(problem))
	local least, most = math.huge, 0
	for _, tree in data.trees do
		local count = counts[tree.id] or 0
		least = math.min(least, count)
		most = math.max(most, count)
	end
	check(least > 0 and most <= least * 2, `de {least} à {most} feuilles par arbre`)
	return `de {least} à {most} feuilles par arbre`
end)

return suite
