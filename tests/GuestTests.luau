--!strict
-- Les visites entre joueurs : réglage d'accès, entrée et retour, visiteur qui suit le
-- propriétaire, et surtout rien qu'il puisse modifier.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Guests = require(Shared.Game.Guests)
local Creatures = require(Shared.Game.Creatures)
local AnimalRules = require(Shared.Game.AnimalRules)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local Server = (ServerScriptService :: any).Server
local PlayerSession = require(Server.PlayerSession)
local GuestHub = require(Server.GuestHub)
local Friends = require(Server.Friends)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Visites entre joueurs")

local STANDING = Vector3.new(0, 3, 0)
local FAR = Vector3.new(0, 3, 50)
local OWNER, VISITOR, EMPTY = 2, 5, 7

-- Copie complète d'une valeur, pour voir si elle a changé.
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

-- Le chemin de la première différence entre deux valeurs, nil si elles sont pareilles.
local function difference(before: any, after: any, path: string): string?
	if type(before) ~= "table" or type(after) ~= "table" then
		return if before == after then nil else path
	end
	for key, item in before do
		local found = difference(item, after[key], `{path}.{key}`)
		if found then
			return found
		end
	end
	for key in after do
		if before[key] == nil then
			return `{path}.{key}`
		end
	end
	return nil
end

-- Un serveur de test : des joueurs factices qu'on déplace en posant leur personnage.
local function newServer()
	local friends = { value = false }
	local hub = GuestHub.new(function()
		return friends.value
	end)

	local function join(slot: number, name: string)
		local character = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Anchored = true
		root.Parent = character
		Instance.new("Humanoid").Parent = character

		local attributes: { [string]: any } = {}
		local player = {
			UserId = slot,
			DisplayName = name,
			Character = character,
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
		local data = PlayerData.template()
		local session = PlayerSession.new(player :: any, slot, { Data = data }, false, update :: any, hub)
		session:handle("ready", nil, nil)

		local function move(position: Vector3)
			root.CFrame = CFrame.new(position)
		end
		local function act(action: string, first: any?, second: any?)
			session:step(1) -- rend des demandes disponibles
			session:handle(action, first, second)
		end
		-- Sur le portail de la planète montrée par `owner` (la sienne par défaut).
		local function toPlanetPortal(owner: any?)
			local world = if owner then owner.session else session
			local planet = world.sim:shownPlanet()
			local kind = PlanetCatalog.get(planet)
			local up = CubeSphere.center(CubeSphere.refId(kind.Portal, kind.TilesPerEdge), kind.TilesPerEdge)
			move(WorldConfig.planetCenter(world.slot) + up * (kind.Radius + 3))
		end
		local function toIsland()
			toPlanetPortal()
			act("travel", "island")
			assert(session.zone == "island", "pas arrivé sur l'île")
		end
		local function toObservatory()
			move(WorldConfig.observatoryPortalCFrame().Position + STANDING)
			act("travel", "observatory")
			assert(session.zone == "observatory", "pas arrivé à l'observatoire")
		end
		-- Marche sur le portail de l'île d'un autre emplacement.
		local function visit(slot: number)
			move(WorldConfig.portalCFrame(slot).Position + STANDING)
			act("join", slot)
		end
		-- La dernière image complète reçue en visite.
		local function image(): any
			for index = #sent, 1, -1 do
				local guest = sent[index].guest
				if guest and guest.image then
					return guest.image
				end
			end
			return nil
		end
		local function told(key: string): any
			for _, message in sent do
				for _, event in message.events or {} do
					if event.type == "notice" and event.key == key then
						return event
					end
				end
			end
			return nil
		end
		return {
			session = session,
			slot = slot,
			sent = sent,
			attributes = attributes,
			move = move,
			act = act,
			toPlanetPortal = toPlanetPortal,
			toIsland = toIsland,
			toObservatory = toObservatory,
			visit = visit,
			image = image,
			told = told,
		}
	end

	return { hub = hub, friends = friends, join = join }
end

-- Un propriétaire sur l'île et un visiteur chez lui.
local function visiting()
	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	local visitor = server.join(VISITOR, "Tom")
	visitor.toIsland()
	visitor.visit(OWNER)
	assert(visitor.session.zone == "guest", "visite refusée")
	return server, owner, visitor
end

suite:test("le réglage laisse entrer tout le monde, les amis ou personne", function()
	check(Guests.Default == "everyone", "ouvert à tous par défaut")
	check(Guests.allows("everyone", false) and Guests.allows("everyone", true), "tout le monde")
	check(Guests.allows("friends", true) and not Guests.allows("friends", false), "amis")
	check(not Guests.allows("nobody", true) and not Guests.allows("nobody", false), "personne")
	check(not Guests.allows("autre", true), "un réglage inconnu doit fermer")
	check(not Guests.isSetting("autre") and not Guests.isSetting(1), "valeur refusée")
	local doors = Guests.doors({ [2] = true, [5] = false }, 8)
	check(doors == "01000000", `portes : {doors}`)
	check(Guests.isOpen(doors, 2) and not Guests.isOpen(doors, 5), "lecture des portes")
	check(not Guests.isOpen(nil, 1), "sans nouvelles, tout est fermé")
end)

suite:test("une ancienne partie s'ouvre à tout le monde sans rien perdre", function()
	local sim = Helpers.newSim(1)
	local data = sim.data :: any
	data.coins = 1234
	data.guests = nil
	local before = copy(data)
	PlayerData.migrate(data)
	check(data.guests == "everyone", "réglage manquant")
	data.guests = nil
	local lost = difference(before, data, "partie")
	check(lost == nil, `donnée changée : {lost}`)
	data.guests = "nobody"
	PlayerData.migrate(data)
	check(data.guests == "nobody", "le choix du joueur est gardé")
end)

suite:test("le portail d'un voisin n'emmène chez lui que depuis l'île et à portée", function()
	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	local visitor = server.join(VISITOR, "Tom")
	local function refused(message: string)
		check(visitor.session.zone ~= "guest" and server.hub:ownerOf(visitor.session) == nil, message)
	end

	visitor.visit(OWNER)
	refused("départ depuis sa planète")
	visitor.toIsland()
	visitor.move(WorldConfig.portalCFrame(OWNER).Position + FAR)
	visitor.act("join", OWNER)
	refused("portail à distance")
	visitor.visit(VISITOR)
	refused("visite chez soi")
	visitor.visit(EMPTY)
	refused("emplacement libre")
	visitor.move(WorldConfig.portalCFrame(OWNER).Position + STANDING)
	for _, target in { "2", 2.5, 99, 0 } :: { any } do
		visitor.act("join", target)
		refused(`cible {target} acceptée`)
	end

	visitor.visit(OWNER)
	check(visitor.session.zone == "guest" and visitor.attributes.Zone == "guest", "visite refusée")
	local image = visitor.image()
	check(image and image.slot == OWNER and image.owner == "Léa", "image du propriétaire manquante")
	check(image.place == "planet" and image.planet == 1, "planète en cours attendue")
	check(#image.tiles == #owner.session.sim.data.tiles and #image.trees == 1, "tuiles ou arbres manquants")
	check(image.data.coins == nil and image.data.seeds == nil, "des données privées partent chez le visiteur")
	local notice = owner.told("notice.guestArrived")
	check(notice and notice.values.name == "Tom", "propriétaire non prévenu")
end)

suite:test("les trois réglages ferment ou ouvrent les portes, côté serveur", function()
	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	local visitor = server.join(VISITOR, "Tom")
	visitor.toIsland()
	local function try(setting: string, friend: boolean, expected: boolean)
		server.friends.value = friend
		owner.act("setGuests", setting)
		check(owner.session.sim.data.guests == setting, `réglage {setting} non enregistré`)
		server.hub:review()
		check(Guests.isOpen(visitor.attributes.Doors, OWNER) == expected, `porte ({setting}, ami : {friend})`)
		visitor.visit(OWNER)
		check((visitor.session.zone == "guest") == expected, `entrée ({setting}, ami : {friend})`)
		if expected then
			visitor.toPlanetPortal(owner)
			visitor.act("travel", "island")
			check(visitor.session.zone == "island", "retour sur l'île")
		end
	end
	try("nobody", true, false)
	try("friends", false, false)
	try("friends", true, true)
	try("everyone", false, true)
	owner.act("setGuests", "tous")
	owner.act("setGuests", 3)
	check(owner.session.sim.data.guests == "everyone", "valeur inconnue acceptée")
	check(not Guests.isOpen(owner.attributes.Doors, OWNER), "sa propre porte n'est pas une visite")
end)

suite:test("retirer l'accès renvoie tout de suite le visiteur sur l'île", function()
	local server, owner, visitor = visiting()
	owner.act("setGuests", "nobody")
	check(visitor.session.zone == "island", "visiteur resté")
	check(visitor.told("notice.guestClosed"), "visiteur non prévenu")
	check(server.hub:ownerOf(visitor.session) == nil, "visite non terminée")

	owner.act("setGuests", "friends")
	server.friends.value = true
	visitor.visit(OWNER)
	check(visitor.session.zone == "guest", "ami refusé")
	server.friends.value = false -- l'amitié s'arrête
	server.hub:review()
	check(visitor.session.zone == "island", "ancien ami resté")
end)

suite:test("le visiteur suit le propriétaire de planète en observatoire", function()
	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	local visitor = server.join(VISITOR, "Tom")
	Helpers.fill(owner.session.sim, 0)
	owner.act("rebirth")
	check(owner.session.sim.data.planet == 2, "renaissance")
	visitor.toIsland()
	visitor.visit(OWNER)
	local function expect(place: string, planet: number, finished: boolean, message: string)
		local image = visitor.image()
		check(visitor.session.zone == "guest", `{message} : visite interrompue`)
		check(image.place == place, `{message} : lieu {image.place}`)
		local shown = if image.visit then image.visit.planet else image.planet
		check(shown == planet and (image.visit ~= nil) == finished, `{message} : planète {shown}`)
	end
	expect("planet", 2, false, "arrivée")

	owner.toIsland()
	expect("planet", 2, false, "propriétaire sur l'île")
	owner.toObservatory()
	expect("observatory", 2, false, "propriétaire à l'observatoire")
	local sky = visitor.image().observatory
	check(sky and #sky == 1 and sky[1].planet == 1, "planètes du ciel manquantes")
	owner.move(WorldConfig.observatoryCenter(OWNER) + STANDING)
	owner.act("visit", 1)
	expect("planet", 1, true, "propriétaire sur une planète terminée")
	owner.toPlanetPortal()
	owner.act("travel", "observatory")
	expect("observatory", 2, false, "retour à l'observatoire")
	owner.move(WorldConfig.returnPortalCFrame(OWNER).Position + STANDING)
	owner.act("travel", "island")
	expect("planet", 2, false, "retour sur l'île")

	Helpers.fill(owner.session.sim, 0)
	owner.act("rebirth")
	expect("planet", 3, false, "renaissance pendant la visite")
end)

suite:test("le visiteur reçoit ce qui se voit, et rien d'autre", function()
	local _, owner, visitor = visiting()
	local sim = owner.session.sim
	local first = #visitor.sent + 1
	sim.data.blocks = 1
	local tile = SimCore.nearestFrontier(sim, sim:tileCenter(sim.data.tiles[1]))
	SimCore.placeTile(sim, tile :: number, "test")
	SimCore.notice(sim, "notice.bagFull")
	SimCore.emit(sim, { type = "hatched", species = "secret" })
	sim:setGuests("friends")
	sim:setGuests("everyone")
	owner.session:step(0.1)
	local placed = false
	for index = first, #visitor.sent do
		local message = visitor.sent[index]
		check(message.events == nil and message.snapshot == nil, "un message privé est parti")
		for _, event in (message.guest and message.guest.events) or {} do
			check(event.type ~= "notice" and event.type ~= "hatched", `événement privé : {event.type}`)
			placed = placed or (event.type == "tile" and event.tile == tile)
		end
		local data = message.guest and message.guest.data
		check(not data or (data.coins == nil and data.animals == nil), "données privées envoyées")
	end
	check(placed, "la tuile posée n'arrive pas au visiteur")
end)

suite:test("un visiteur ne peut rien modifier, ni chez l'autre ni par erreur chez lui", function()
	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	local visitor = server.join(VISITOR, "Tom")
	-- De quoi réussir chaque demande si elle était acceptée.
	for _, player in { owner, visitor } do
		local data = player.session.sim.data
		data.coins = 1e8
		data.blocks = 50
		data.leaves = 5
		data.seeds.simple = 3
		data.stardust = 1e6
		data.relics.coins = 1
	end
	Helpers.fill(visitor.session.sim, 0) -- il pourrait renaître
	visitor.toIsland()
	visitor.visit(OWNER)
	check(visitor.session.zone == "guest", "visite refusée")

	local sim = owner.session.sim
	-- Les créatures, qu'il a le droit d'attraper pour son ami, sont essayées à part.
	sim.creatures = {}
	sim.creatureCount = 0
	local tile, stand = Helpers.spot(sim)
	local radius = PlanetCatalog.get(1).Radius
	visitor.move(WorldConfig.planetCenter(OWNER) + stand * (radius + 3))
	local machine = sim.data.machines[1].id
	local tree = sim.data.trees[1].id
	local requests: { { any } } = {
		{ "placeMachine", machine, tile },
		{ "pickUpMachine", machine },
		{ "pickUpMachine", visitor.session.sim.data.machines[1].id },
		{ "autoPlaceMachine", machine },
		{ "plantSeed", "simple", tile },
		{ "plantTree", tree, tile },
		{ "removeTree", tree },
		{ "removeTree", visitor.session.sim.data.trees[1].id },
		{ "buy", "composter" },
		{ "upgradeMachine", machine },
		{ "upgradeBag" },
		{ "buySeed", "simple" },
		{ "buyEgg", "simple" },
		{ "buyAnimal", "collector_common" },
		{ "buyUpgrade", "humusCoins" },
		{ "placeRelic", 1, "coins" },
		{ "removeRelic", 1 },
		{ "visit", 1 },
		{ "rebirth" },
		{ "travel", "planet" },
		{ "travel", "observatory" },
		{ "join", OWNER },
	}
	for _, request in requests do
		visitor.session:step(1)
		local theirs = copy(sim.data)
		local mine = copy(visitor.session.sim.data)
		visitor.session:handle(request[1], request[2], request[3])
		local changed = difference(theirs, sim.data, "propriétaire")
			or difference(mine, visitor.session.sim.data, "visiteur")
		check(changed == nil, `{request[1]} a modifié {changed}`)
		check(visitor.session.zone == "guest", `{request[1]} a changé le visiteur de lieu`)
	end

	-- Le temps passe sans que sa présence ramasse, dépose ou pose quoi que ce soit : même
	-- debout là où se trouve son propre composteur, il n'est plus chez lui.
	local mine = visitor.session.sim
	local composter = mine:tileCenter(mine.data.machines[1].tile)
	visitor.move(WorldConfig.planetCenter(VISITOR) + composter * (mine.surface.radius + 3))
	local theirs = copy(sim.data)
	local leaves = mine.data.leaves
	for _ = 1, 20 do
		visitor.session:step(0.5)
	end
	local changed = difference(theirs, sim.data, "propriétaire")
	check(changed == nil, `le temps du visiteur a modifié {changed}`)
	check(mine.data.leaves == leaves and leaves > 0, "le visiteur a ramassé ou déposé")

	-- Témoin : rentré chez lui, les mêmes demandes agissent.
	visitor.toPlanetPortal(owner)
	visitor.act("travel", "island")
	visitor.move(WorldConfig.Island.AltarPosition + STANDING)
	mine.data.rebirthPoints = 10
	visitor.act("buyNode", "root")
	check(mine.data.rebirthTree.root == true, "témoin : achat refusé devant l'arbre de rebirth")
	visitor.act("rebirth")
	check(mine.data.planet == 2, "témoin : renaissance refusée chez soi")
end)

-- Une créature ordinaire de la planète de `owner`, et sa direction.
local function someCreature(owner: any): (any, Vector3)
	for _, creature in owner.session.sim.creatures do
		if not creature.starter then
			return creature, Creatures.position(creature)
		end
	end
	error("aucune créature sur la planète")
end

-- Les créatures attrapées par un ami, telles que le propriétaire les reçoit.
local function helpedEvents(owner: any): { any }
	owner.session:step(0) -- envoie ce qui s'est passé chez lui
	local found = {}
	for _, message in owner.sent do
		for _, event in message.events or {} do
			if event.type == "creatureGone" and event.by == "friend" then
				table.insert(found, event)
			end
		end
	end
	return found
end

suite:test("un visiteur attrape les créatures de son ami : les pièces pour lui, une part pour soi", function()
	local _, owner, visitor = visiting()
	check(visitor.told("notice.helpFriend") ~= nil, "le visiteur n'apprend pas qu'il peut aider")
	local sim = owner.session.sim
	local radius = sim.surface.radius
	local center = WorldConfig.planetCenter(OWNER)
	local ownerCoins, visitorCoins = sim.data.coins, visitor.session.sim.data.coins

	-- En passant tout près.
	local creature, up = someCreature(owner)
	visitor.move(center + up * (radius + 3))
	visitor.session:step(0.1)
	check(sim.creatures[creature.id] == nil, "la créature frôlée n'est pas attrapée")
	local events = helpedEvents(owner)
	check(#events >= 1, "le propriétaire ne voit pas la capture")
	local event = events[1]
	check(event.helper == VISITOR and event.id == creature.id, "capture mal attribuée")
	check(event.reward >= 1 and event.reward < event.value, `part du visiteur : {event.reward} sur {event.value}`)
	check(sim.data.coins >= ownerCoins + event.value, "l'ami n'a pas les pièces")
	check(visitor.session.sim.data.coins >= visitorCoins + event.reward, "le visiteur n'a pas sa part")
	check(owner.told("notice.friendHelps") ~= nil, "l'ami n'est pas prévenu")
	check(sim.combo == 0 and sim.data.creatureBiggest[creature.species] == nil, "combo ou record du propriétaire")

	-- En appuyant dessus : seulement à portée.
	local other, otherUp = someCreature(owner)
	visitor.move(center - otherUp * (radius + 3)) -- de l'autre côté de la planète
	visitor.session:step(0.1)
	visitor.session:handle("catch", other.id)
	check(sim.creatures[other.id] ~= nil, "attrapée de trop loin")
	local side = otherUp:Cross(Vector3.yAxis)
	if side.Magnitude < 0.1 then
		side = otherUp:Cross(Vector3.xAxis)
	end
	local near = (otherUp + side.Unit * 10 / radius).Unit -- à 10 studs : trop loin pour la frôler
	visitor.move(center + near * (radius + 3))
	visitor.session:handle("catch", other.id)
	check(sim.creatures[other.id] == nil, "l'appui à portée n'attrape pas")

	-- La dorée du début reste à celui qui apprend.
	local starter, starterUp = someCreature(owner)
	starter.starter = true
	visitor.move(center + starterUp * (radius + 3))
	visitor.session:step(0.1)
	visitor.session:handle("catch", starter.id)
	check(sim.creatures[starter.id] ~= nil, "le visiteur a pris la dorée du début")
end)

suite:test("son meilleur animal suit le joueur sur l'île", function()
	local data = PlayerData.template()
	check(AnimalRules.best(data) == nil, "aucun animal : rien ne suit")
	data.animals["collector_common:2"] = 1
	data.animals["placer_rare:0"] = 2 -- 0,15 contre 0,2 pour la commune à 2 étoiles
	data.animals["collector_rare:0"] = 0
	check(AnimalRules.best(data) == "collector_common:2", `meilleur : {AnimalRules.best(data)}`)
	data.animals["collector_mythic:0"] = 1
	check(AnimalRules.best(data) == "collector_mythic:0", "le plus fort doit passer devant")

	local server = newServer()
	local owner = server.join(OWNER, "Léa")
	owner.session.sim.data.animals["placer_legendary:1"] = 1
	owner.session:step(0.1)
	check(owner.attributes.Pet == "placer_legendary:1", `attribut : {owner.attributes.Pet}`)
end)

suite:test("le visiteur rentre par le portail de la planète ou de l'observatoire", function()
	local _, owner, visitor = visiting()
	local function expect(zone: string, message: string)
		check(visitor.session.zone == zone, `{message} (zone {visitor.session.zone})`)
	end
	visitor.move(WorldConfig.planetCenter(OWNER) + Vector3.new(0, 0, 500))
	visitor.act("travel", "island")
	expect("guest", "retour à distance")
	visitor.toPlanetPortal()
	visitor.act("travel", "island")
	expect("guest", "retour par son propre portail")
	visitor.toPlanetPortal(owner)
	visitor.act("travel", "island")
	expect("island", "portail de la planète visitée")

	visitor.visit(OWNER)
	owner.toIsland()
	owner.toObservatory()
	visitor.move(WorldConfig.returnPortalCFrame(VISITOR).Position + STANDING)
	visitor.act("travel", "island")
	expect("guest", "retour par sa propre plateforme")
	visitor.move(WorldConfig.returnPortalCFrame(OWNER).Position + STANDING)
	visitor.act("travel", "island")
	expect("island", "portail de retour de l'observatoire visité")
end)

suite:test("départ du propriétaire ou du visiteur", function()
	local server, owner, visitor = visiting()
	server.hub:remove(owner.session)
	check(visitor.session.zone == "island", "visiteur resté chez un absent")
	check(visitor.told("notice.guestOwnerLeft"), "visiteur non prévenu")
	visitor.visit(OWNER)
	check(visitor.session.zone == "island", "visite chez un joueur parti")

	local again, host, guest = visiting()
	guest.session:spawned() -- son personnage réapparaît : il est de nouveau chez lui
	check(guest.session.zone == "planet" and again.hub:ownerOf(guest.session) == nil, "toujours en visite")
	local count = #guest.sent
	host.session.sim.data.blocks = 1
	host.act("setGuests", "nobody")
	check(#guest.sent == count, "il reçoit encore des nouvelles")
	guest.toIsland()
	host.act("setGuests", "everyone")
	guest.visit(OWNER)
	again.hub:remove(guest.session)
	host.session:step(1) -- ne doit pas échouer sans visiteur
end)

suite:test("l'amitié est gardée en mémoire, redemandée, et refusée sans réponse", function()
	local time, asked, answer, broken = 0, 0, true, false
	local areFriends = Friends.cache(function()
		asked += 1
		if broken then
			error("panne")
		end
		return answer
	end, function()
		return time
	end)
	local first, second = { UserId = 1 } :: any, { UserId = 2 } :: any
	check(areFriends(first, second) and areFriends(second, first), "ami")
	check(asked == 1, `{asked} demandes pour la même paire`)
	time, answer = 30, false
	check(areFriends(first, second) and asked == 1, "redemandé trop tôt")
	time = 61
	check(not areFriends(first, second) and asked == 2, "réponse non mise à jour")
	broken, time = true, 200
	check(not areFriends({ UserId = 3 } :: any, second), "sans réponse, pas amis")
end)

return suite
