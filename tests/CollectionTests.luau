--!strict
-- Le carnet de collection (chantier 5).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollectionConfig = require(Shared.Config.CollectionConfig)
local Collection = require(Shared.Game.Collection)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Carnet de collection")

local function hasEvent(events: { any }, kind: string): any?
	for _, event in events do
		if event.type == kind then
			return event
		end
	end
	return nil
end

suite:test("cinq pages : 12 animaux, 6 arbres, 27 créatures, 27 dorées, 27 arc-en-ciel", function()
	local sizes = { animals = 12, trees = 6, creatures = 27, golden = 27, rainbow = 27 }
	check(#CollectionConfig.Pages == 5, "nombre de pages")
	for _, page in CollectionConfig.Pages do
		local count = #Collection.entries(page.Key)
		check(count == sizes[page.Key], `{page.Key} : {count} lignes`)
	end
	local seen = {}
	for _, page in CollectionConfig.Pages do
		for _, entry in Collection.entries(page.Key) do
			check(not seen[entry.key], `ligne en double : {entry.key}`)
			seen[entry.key] = true
		end
	end
end)

suite:test("chaque ligne a sa case sur la planche des dessins, sans trou ni doublon", function()
	local expected = 0
	for _, page in CollectionConfig.Pages do
		for _, entry in Collection.entries(page.Key) do
			if table.find({ "gummy", "sugarmouse", "cupcake", "shroomling", "hedgehog", "moth", "gemmouse", "geodeturtle", "crystalfox", "cloudsheep", "swallow", "skywhale", "teddy", "windupbot", "paperplane" }, entry.name) then
				check(Collection.cell(entry.key), `{entry.key} sans case`)
			else
				check(Collection.cell(entry.key) == expected, `{entry.key} : case {Collection.cell(entry.key)}`)
				expected += 1
			end
		end
	end
	check(expected == 54, `{expected} cases`)
	-- Les repères de la planche : premier animal, premier arbre, première créature arc-en-ciel.
	check(Collection.cell("animals:collector_common") == 0, "ordre des animaux")
	check(Collection.cell("trees:common") == 12, "ordre des arbres")
	check(Collection.cell("rainbow:butterfly") == 42, "ordre des créatures")
end)

suite:test("animaux, arbres et créatures relevés ; une trouvaille le reste", function()
	local data = PlayerData.template()
	PlayerData.migrate(data)
	data.animals["placer_epic:2"] = 1
	table.insert(data.active, "collector_rare:0")
	table.insert(data.storedTrees, { id = 99, kind = "mythic", planet = 1, growth = 0 })
	table.insert(data.history, { planet = 1, tilesPerEdge = 12, trees = { { id = 98, tile = 1, kind = "rare", birth = 0 } } })
	data.creatureCatches.ladybug = 3
	data.creatureCatches["ladybug/golden"] = 1
	data.creatureCatches["frog/rainbow"] = 1
	local news = Collection.update(data)
	for _, key in { "animals:placer_epic", "animals:collector_rare", "trees:mythic", "trees:rare", "creatures:ladybug", "golden:ladybug", "rainbow:frog" } do
		check(Collection.found(data, key), `pas trouvé : {key}`)
	end
	check(not Collection.found(data, "trees:basic") and not Collection.found(data, "creatures:frog"), "trouvaille en trop")
	check(#news >= 7, "nouvelles trouvailles pas toutes renvoyées")
	check(#Collection.update(data) == 0, "les mêmes trouvailles renvoyées deux fois")
	data.animals = {}
	data.active = {}
	Collection.update(data)
	check(Collection.found(data, "animals:placer_epic"), "trouvaille perdue après une fusion")
end)

suite:test("page complète : la récompense se prend une fois, +10 % de pièces", function()
	local sim = Helpers.newSim()
	local data = sim.data
	sim:drain()
	check(not sim:claimPage("trees"), "page incomplète prise")
	check(not sim:claimPage("nothing"), "page inconnue prise")
	local before = Economy.creatureValue(data)
	for _, entry in Collection.entries("trees") do
		data.collected[entry.key] = true
	end
	check(Collection.anyClaimable(data), "page complète pas signalée")
	check(sim:claimPage("trees"), "page complète refusée")
	check(not sim:claimPage("trees"), "récompense prise deux fois")
	check(not Collection.anyClaimable(data), "page encore signalée")
	check(math.abs(Collection.factor(data) - (1 + CollectionConfig.Bonus)) < 1e-9, "bonus de la page")
	local after = Economy.creatureValue(data)
	check(after > before, `pièces : {before} puis {after}`)
	check(hasEvent(sim:drain(), "pageClaimed") ~= nil, "le client n'est pas prévenu")
end)

suite:test("une trouvaille en jeu : annoncée après le tutoriel seulement", function()
	local sim = Helpers.newSim()
	sim:drain()
	sim.data.creatureCatches.snail = 1
	Helpers.run(sim, 1.5)
	local events = sim:drain()
	check(Collection.found(sim.data, "creatures:snail"), "trouvaille pas relevée")
	check(hasEvent(events, "inventory") ~= nil, "carnet pas envoyé")
	check(hasEvent(events, "collected") == nil, "annonce pendant le tutoriel")
	sim.data.tutorial = 6
	sim.data.creatureCatches.bee = 1
	Helpers.run(sim, 1.5)
	local event = hasEvent(sim:drain(), "collected")
	check(event and event.page == "creatures" and event.name == "bee" and event.count == 1, "trouvaille pas annoncée")
end)

suite:test("une ancienne sauvegarde remplit son carnet sans annonce", function()
	local data = PlayerData.template()
	;(data :: any).collected = nil
	;(data :: any).collectionClaimed = nil
	data.creatureCatches.butterfly = 10
	data.animals["collector_common:1"] = 2
	data.tutorial = 6
	local sim = PlanetSim.new(data, 1)
	check(Collection.found(data, "creatures:butterfly") and Collection.found(data, "animals:collector_common"), "carnet pas rempli")
	check(type(data.collectionClaimed) == "table", "pages prises manquantes")
	Helpers.run(sim, 1.5)
	check(hasEvent(sim:drain(), "collected") == nil, "anciennes trouvailles annoncées")
end)

return suite
