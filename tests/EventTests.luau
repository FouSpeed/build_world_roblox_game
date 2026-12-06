--!strict
-- Les événements des planètes : quand ils arrivent, le boss, le grand vent et leurs récompenses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local PlanetEvents = require(Shared.Game.PlanetEvents)
local BossShapes = require(Shared.Game.BossShapes)
local TrainTrack = require(Shared.Game.TrainTrack)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Événements des planètes")

-- Une partie avec assez de cases posées, et une place sur la planète.
local function ready(): (any, Vector3)
	local sim = Helpers.newSim() :: any
	Helpers.fill(sim, sim.surface.totalCount - 200)
	sim.data.playTime = EventConfig.MinPlayTime
	sim:drain()
	return sim, sim:tileCenter(sim.data.tiles[1])
end

local function pass(sim: any, seconds: number, up: Vector3?)
	for _ = 1, math.round(seconds / 0.1) do
		PlanetEvents.step(sim, 0.1, up)
	end
end

local function last(events: { any }, kind: string): any
	local found = nil
	for _, event in events do
		if event.type == kind then
			found = event
		end
	end
	return found
end

suite:test("le premier vient après quelques minutes : le grand vent, sur la Terre", function()
	local sim = ready()
	pass(sim, EventConfig.FirstMin - 1, nil)
	check(sim.event == nil, "un événement trop tôt")
	pass(sim, EventConfig.FirstMax, nil)
	local sent = last(sim:drain(), "planetEvent")
	check(sent and sent.event.name == "wind" and sent.event.planet == 1, "pas de grand vent")
end)

suite:test("il attend pendant une pluie de comètes, et les premiers pas", function()
	local sim = ready()
	sim.skyBusy = true
	pass(sim, EventConfig.FirstMax + 5, nil)
	check(sim.event == nil, "un événement pendant la pluie")
	sim.skyBusy = false
	sim.data.playTime = 0
	pass(sim, 5, nil)
	check(sim.event == nil, "un événement pour un tout nouveau")
end)

suite:test("raté, il ne coûte rien et le suivant vient plus tard", function()
	local sim = ready()
	local coins = sim.data.coins
	check(PlanetEvents.start(sim, "boss", 1), "pas parti")
	pass(sim, EventConfig.Arrive + 1, nil)
	check(sim.event == nil and sim.data.coins == coins, "toujours là, ou des pièces changées")
	check(sim.eventWait >= EventConfig.IntervalMin - 2, "le suivant trop tôt")
end)

suite:test("pas d'événement sur une planète sans événements ou hors d'atteinte", function()
	local sim = ready()
	check(not PlanetEvents.start(sim, "boss", 10), "la planète 10 n'a pas encore d'événement")
	check(not PlanetEvents.start(sim, "boss", 2), "la Roche n'est pas encore atteinte")
	check(not PlanetEvents.start(sim, "autre", 1), "sorte inconnue acceptée")
end)

suite:test("le boss : à portée, pas plus vite que permis, des pièces et un trophée une fois", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "boss", 1)
	check(not PlanetEvents.hit(sim, up), "frappé avant d'être arrivé")
	pass(sim, 0.1, up)
	local event = sim.event
	check(event.started and event.up, "le boss n'est pas sorti")
	check(not PlanetEvents.hit(sim, -event.up), "frappé de l'autre côté de la planète")
	check(PlanetEvents.hit(sim, event.up), "coup refusé")
	check(not PlanetEvents.hit(sim, event.up), "deux coups d'un coup")
	local before = sim.data.coins
	local moves = 0
	event.attackWait = math.huge -- ses attaques ont leur test
	for _ = 1, EventConfig.Boss.Health + 5 do
		if not sim.event then
			break
		end
		pass(sim, 0.2, sim.event.up)
		if sim.event then
			moves = sim.event.move
			PlanetEvents.hit(sim, sim.event.up)
		end
	end
	check(sim.event == nil, "le boss n'est pas battu")
	check(moves == EventConfig.Boss.Moves, `{moves} déplacements`)
	check(sim.data.coins > before and sim.data.trophies["1"], "pas de récompense ou de trophée")
	local ended = last(sim:drain(), "planetEventEnd")
	check(ended and ended.won and ended.trophy, "fin mal annoncée")
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, 0.1, up)
	sim.event.hp = 1
	PlanetEvents.hit(sim, sim.event.up)
	ended = last(sim:drain(), "planetEventEnd")
	check(ended and ended.won and not ended.trophy, "un second trophée")
end)

suite:test("les animaux au travail frappent aussi, tant que le joueur est là", function()
	local sim, up = ready()
	sim.data.animals["collector_celestial:0"] = 1
	sim.data.active = { "collector_celestial:0" }
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, 0.1, up)
	pass(sim, 2, nil)
	check(sim.event.hp == sim.event.health, "ils frappent sans le joueur")
	pass(sim, 4, up)
	local lost = sim.event.health - sim.event.hp
	check(lost >= 4 and lost <= 4 * EventConfig.Boss.AnimalCap + 1, `{lost} points de vie en moins`)
end)

-- La place du joueur à `distance` studs de `from`, dans une direction au hasard mais fixe.
local function away(sim: any, from: Vector3, distance: number): Vector3
	local side = from:Cross(Vector3.new(0.3, 0.9, 0.2)).Unit
	local angle = distance / sim.surface.radius
	return (from * math.cos(angle) + side * math.sin(angle)).Unit
end

suite:test("le boss attaque : resté dans la zone, assommé et lui soigné ; sorti, rien", function()
	local sim, up = ready()
	local settings = EventConfig.Boss
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, 0.1, up)
	local event = sim.event
	local hurt = event.health - 20 -- pas assez pour qu'il change de place
	event.hp = hurt
	event.attackWait = 0
	sim:drain()
	local there = away(sim, event.up, 12)
	pass(sim, 0.1, there)
	check(event.slam and last(sim:drain(), "bossAim"), "pas de zone rouge")
	pass(sim, settings.AttackWarn + 0.1, there)
	local slam = last(sim:drain(), "bossSlam")
	check(slam and slam.hit and event.hp == hurt + settings.Heal, "pas touché, ou pas soigné")
	check(not PlanetEvents.hit(sim, event.up), "frappe en étant assommé")
	check(PlanetEvents.hit(sim, event.up, "ami"), "l'ami est bloqué aussi")
	pass(sim, settings.Stun, nil)
	pass(sim, 0.1, event.up)
	event.slam = nil
	check(PlanetEvents.hit(sim, event.up), "toujours assommé")
	event.attackWait = 0
	pass(sim, 0.1, there)
	local hp = event.hp
	local aimed = event.slam
	local aside = BossShapes.toWorld(sim.surface.radius, aimed.up, aimed.forward, 7, 12)
	pass(sim, settings.AttackWarn + 0.1, aside)
	slam = last(sim:drain(), "bossSlam")
	check(slam and not slam.hit and event.hp == hp, "touché en étant sorti de la ligne")
end)

suite:test("chaque boss a sa zone, avec une place pour y échapper", function()
	local radius = 60
	local boss = Vector3.yAxis
	local side = Vector3.zAxis
	local player = (boss * math.cos(12 / radius) + side * math.sin(12 / radius)).Unit
	-- Où se mettre pour être épargné, par rapport au départ de la zone.
	local safe: { [string]: { number } } = {
		mole = { 7, 12 },
		golem = { 0, 6 },
		scorpion = { 0, 6 },
		kraken = { 2.9, 11.6 },
		dragon = { 12, 12 },
		gummyking = { 4.5, 0 },
		toad = { 5.2, 3 },
		crystalfox = { 3.2, 0 },
		stormcloud = { 4.8, 0 }, -- entre la foudre du centre et celle de la couronne
		robot = { 8, 18 }, -- en biais, hors de la ligne et de la barre
	}
	for _, settings in EventConfig.Planets do
		local name = settings.Boss
		local anchor, forward, reach = BossShapes.aim(name, boss, player, radius)
		check(math.abs(reach - 12) < 0.01, `{name} : distance {reach}`)
		local parts = BossShapes.parts(name, reach)
		local x, z = BossShapes.toLocal(radius, anchor, forward, player)
		check(BossShapes.contains(parts, x, z), `{name} : le joueur visé est épargné`)
		local spot = safe[name]
		check(spot and not BossShapes.contains(parts, spot[1], spot[2]), `{name} : pas d'échappatoire`)
		local back = BossShapes.toWorld(radius, anchor, forward, spot[1], spot[2])
		local bx, bz = BossShapes.toLocal(radius, anchor, forward, back)
		check(math.abs(bx - spot[1]) < 0.01 and math.abs(bz - spot[2]) < 0.01, `{name} : aller-retour faux`)
		for _, cell in BossShapes.cells(parts) do
			check(BossShapes.contains(parts, cell.x, cell.z), `{name} : un morceau dessiné hors de la zone`)
		end
	end
end)

suite:test("le boss s'en va si on n'en vient pas à bout", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, EventConfig.Boss.Duration + 1, up)
	check(sim.event == nil and not sim.data.trophies["1"], "toujours là, ou un trophée")
end)

suite:test("le grand vent : attraper en marchant ou en appuyant, prime si tout est pris", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "happening", 1)
	pass(sim, EventConfig.Wind.Every + 0.2, up)
	local id, leaf = next(sim.event.pieces)
	check(id and leaf, "pas de feuille")
	check(not PlanetEvents.touch(sim, id, -leaf.up), "attrapée de l'autre côté de la planète")
	check(PlanetEvents.touch(sim, id, leaf.up), "appui refusé")
	check(not PlanetEvents.touch(sim, id, leaf.up), "attrapée deux fois")
	local before = sim.data.coins
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		pass(sim, 0.1, up)
		if sim.event then
			for other, one in sim.event.pieces do
				PlanetEvents.touch(sim, other, one.up)
			end
		end
	end
	check(sim.event == nil, "le vent souffle toujours")
	local ended = last(sim:drain(), "planetEventEnd")
	check(ended and ended.won, "pas de prime pour tout attrapé")
	check(sim.data.coins > before, "pas de pièces")
end)

suite:test("sans bouger sous elles, les feuilles retombent et se perdent", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "happening", 1)
	pass(sim, 0.1, up)
	pass(sim, EventConfig.Wind.Duration + 1, -up)
	check(sim.event == nil, "le vent souffle toujours")
end)

-- Une partie rendue sur la planète donnée, avec la place du joueur.
local function onPlanet(planet: number): (any, Vector3)
	local sim = Helpers.newSim() :: any
	for _ = 2, planet do
		Helpers.fill(sim, 0)
		sim:rebirth()
	end
	Helpers.fill(sim, sim.surface.totalCount - 200)
	sim.data.playTime = EventConfig.MinPlayTime
	sim:drain()
	return sim, sim:tileCenter(sim.data.tiles[1])
end

suite:test("la Roche et le Désert : leur boss et leur trophée", function()
	for planet, name in { [2] = "golem", [3] = "scorpion" } do
		local sim, up = onPlanet(planet)
		check(PlanetEvents.start(sim, "boss", planet), "pas parti")
		pass(sim, 0.1, up)
		check(sim.event.name == name and sim.event.up, `pas de {name}`)
		sim.event.hp = 1
		check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
		check(sim.data.trophies[tostring(planet)], "pas de trophée")
	end
end)

suite:test("les géodes : plusieurs coups chacune, prime si toutes sont cassées", function()
	local sim, up = onPlanet(2)
	check(PlanetEvents.start(sim, "happening", 2), "pas parti")
	pass(sim, 1, up)
	local id, geode = next(sim.event.pieces)
	check(sim.event.name == "geodes" and id, "pas de géode")
	check(not PlanetEvents.touch(sim, id, -geode.up), "cassée de l'autre côté de la planète")
	check(PlanetEvents.touch(sim, id, geode.up), "coup refusé")
	check(not PlanetEvents.touch(sim, id, geode.up), "deux coups d'un coup")
	check(sim.event.caught == 0 and geode.hp == EventConfig.Geodes.Hits - 1, "ouverte en un coup")
	local before = sim.data.coins
	for _ = 1, 400 do
		if not sim.event then
			break
		end
		pass(sim, 0.2, up)
		if sim.event then
			local other, one = next(sim.event.pieces)
			if other then
				PlanetEvents.touch(sim, other, one.up)
			end
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas toutes cassées à temps")
	check(sim.data.coins > before, "pas de pièces")
end)

suite:test("le trésor : caché, chaud ou froid, puis on creuse la croix", function()
	local sim, up = onPlanet(3)
	check(PlanetEvents.start(sim, "happening", 3), "pas parti")
	pass(sim, 0.1, up)
	for number = 1, EventConfig.Treasure.Total do
		local id, treasure = next(sim.event.pieces)
		check(id and treasure.hidden, `trésor {number} pas caché`)
		check(#sim:eventState().pieces == 0, "le coffre est montré trop tôt")
		check(sim:eventState().clue == treasure.up, "la flèche ne mène nulle part")
		check(not PlanetEvents.touch(sim, id, treasure.up), "creusé avant d'être trouvé")
		sim:drain()
		pass(sim, 0.1, treasure.up)
		local found = last(sim:drain(), "eventPiece")
		check(found and found.piece == id and not treasure.hidden, "pas trouvé en passant dessus")
		for _ = 1, EventConfig.Treasure.Hits do
			pass(sim, 0.2, nil)
			check(PlanetEvents.touch(sim, id, treasure.up), "coup de pelle refusé")
		end
		if sim.event then
			pass(sim, 0.1, up)
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas de prime pour tous les trésors")
end)

suite:test("le trésor : « brûlant » tout près, « froid » à l'autre bout", function()
	local sim, up = onPlanet(3)
	PlanetEvents.start(sim, "happening", 3)
	pass(sim, 0.1, up)
	local _, treasure = next(sim.event.pieces)
	pass(sim, 0.1, -treasure.up)
	check(sim.event.heat == 1, "pas froid de l'autre côté")
	local side = treasure.up:Cross(Vector3.new(0.3, 0.9, 0.2)).Unit
	local angle = (EventConfig.Treasure.FindReach + 2) / sim.surface.radius
	pass(sim, 0.1, treasure.up * math.cos(angle) + side * math.sin(angle))
	check(sim.event.heat == 4 and treasure.hidden, `chaleur {sim.event.heat}`)
end)

suite:test("l'Océan et la Lave : leur boss et leur trophée", function()
	for planet, name in { [4] = "kraken", [5] = "dragon" } do
		local sim, up = onPlanet(planet)
		check(PlanetEvents.start(sim, "boss", planet), "pas parti")
		pass(sim, 0.1, up)
		check(sim.event.name == name and sim.event.up, `pas de {name}`)
		sim.event.hp = 1
		check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
		check(sim.data.trophies[tostring(planet)], "pas de trophée")
	end
end)

suite:test("la marée : des coquillages à marée basse, repris par la vague", function()
	local sim, up = onPlanet(4)
	local settings = EventConfig.Tide
	check(PlanetEvents.start(sim, "happening", 4), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "tide" and sim.event.high and next(sim.event.pieces) == nil, "pas de marée haute")
	-- Le joueur reste à l'autre bout : il ne ramasse rien en marchant.
	pass(sim, settings.Rise + 0.2, up)
	local count = 0
	for _ in sim.event.pieces do
		count += 1
	end
	check(not sim.event.high and count == settings.PerWave, `{count} coquillages`)
	pass(sim, settings.Low + 0.2, -up)
	check(sim.event.high and next(sim.event.pieces) == nil, "la vague n'a rien repris")
	check(sim.event.caught == 0, "pris de loin")
end)

suite:test("la marée : tout ramasser donne la prime, sans attendre la fin", function()
	local sim, up = onPlanet(4)
	PlanetEvents.start(sim, "happening", 4)
	pass(sim, 0.1, up)
	local before = sim.data.coins
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		pass(sim, 0.1, up)
		if sim.event then
			local id, shell = next(sim.event.pieces)
			if id then
				pass(sim, 0.1, shell.up) -- en passant dessus
			end
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas tous ramassés à temps")
	check(sim.data.coins > before, "pas de pièces")
end)

suite:test("l'éruption : un volcan, des pépites à ramasser une fois tombées", function()
	local sim, up = onPlanet(5)
	local settings = EventConfig.Eruption
	check(PlanetEvents.start(sim, "happening", 5), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "eruption" and sim.event.up and sim:eventState().up, "pas de volcan")
	sim.event.attackWait = math.huge -- les rochers ont leur test
	pass(sim, settings.Every, up)
	local id, ember = next(sim.event.pieces)
	check(id and ember, "pas de pépite")
	check(not PlanetEvents.touch(sim, id, ember.up), "prise en plein vol")
	pass(sim, settings.Fall, nil)
	check(PlanetEvents.touch(sim, id, ember.up), "appui refusé")
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		pass(sim, 0.1, up)
		if sim.event then
			for other, one in sim.event.pieces do
				PlanetEvents.touch(sim, other, one.up)
			end
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas de prime pour toutes les pépites")
end)

suite:test("l'éruption : un rocher assomme qui reste dans le rond", function()
	local sim, up = onPlanet(5)
	local settings = EventConfig.Eruption
	PlanetEvents.start(sim, "happening", 5)
	pass(sim, 0.1, up)
	local event = sim.event
	event.attackWait = 0
	sim:drain()
	pass(sim, 0.1, up)
	check(event.slam and last(sim:drain(), "bossAim"), "pas de rond rouge")
	event.attackWait = math.huge
	pass(sim, settings.RockWarn + 0.1, up)
	local slam = last(sim:drain(), "bossSlam")
	check(slam and slam.hit, "pas touché")
	event.pieces[99] = { up = up, age = settings.Fall, hp = 1 }
	pass(sim, 0.1, up)
	check(event.pieces[99] and not PlanetEvents.touch(sim, 99, up), "ramassée en étant assommé")
	check(PlanetEvents.touch(sim, 99, up, "ami"), "l'ami est bloqué aussi")
	pass(sim, settings.Stun, nil)
	event.pieces[100] = { up = up, age = settings.Fall, hp = 1 }
	pass(sim, 0.1, up)
	check(event.pieces[100] == nil, "toujours assommé")
end)

suite:test("les Bonbons : l'Ours gélatine et son trophée", function()
	local sim, up = onPlanet(6)
	check(PlanetEvents.start(sim, "boss", 6), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "gummyking" and sim.event.up, "pas d'ours")
	sim.event.hp = 1
	check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
	check(sim.data.trophies["6"], "pas de trophée")
end)

suite:test("la piñata : des coups, une pluie de bonbons, puis elle change de place", function()
	local sim, up = onPlanet(6)
	local settings = EventConfig.Pinata
	check(PlanetEvents.start(sim, "happening", 6), "pas parti")
	pass(sim, 0.1, up)
	local event = sim.event
	local first = event.up
	check(event.name == "pinata" and first and sim:eventState().up, "pas de piñata")
	check(not PlanetEvents.hit(sim, -first), "tapée de l'autre côté de la planète")
	check(PlanetEvents.hit(sim, first), "coup refusé")
	check(not PlanetEvents.hit(sim, first), "deux coups d'un coup")
	check(next(event.pieces) == nil, "des bonbons au premier coup")
	for _ = 2, settings.Hits do
		pass(sim, 0.2, nil)
		check(PlanetEvents.hit(sim, first), "coup refusé")
	end
	local count = 0
	local id, candy
	for key, value in event.pieces do
		count += 1
		id, candy = key, value
	end
	check(count == settings.Total // settings.Stages, `{count} bonbons`)
	check(event.hp == settings.Hits and event.up and event.up ~= first, "pas repartie ailleurs")
	check(not PlanetEvents.touch(sim, id, candy.up), "pris en plein vol")
	pass(sim, settings.Fall, nil)
	check(PlanetEvents.touch(sim, id, candy.up), "appui refusé")
end)

suite:test("la piñata : tout ramasser donne la prime", function()
	local sim, up = onPlanet(6)
	PlanetEvents.start(sim, "happening", 6)
	pass(sim, 0.1, up)
	local before = sim.data.coins
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		pass(sim, 0.2, nil)
		if sim.event then
			if sim.event.up then
				PlanetEvents.hit(sim, sim.event.up)
			end
			for other, one in sim.event.pieces do
				PlanetEvents.touch(sim, other, one.up)
			end
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas de prime pour tous les bonbons")
	check(sim.data.coins > before, "pas de pièces")
end)

suite:test("les Champignons : le Crapaud géant et son trophée", function()
	local sim, up = onPlanet(7)
	check(PlanetEvents.start(sim, "boss", 7), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "toad" and sim.event.up, "pas de crapaud")
	sim.event.hp = 1
	check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
	check(sim.data.trophies["7"], "pas de trophée")
end)

suite:test("les trampolines : un champignon sort, marcher dessus prend l'étoile", function()
	local sim, up = onPlanet(7)
	local settings = EventConfig.Trampolines
	check(PlanetEvents.start(sim, "happening", 7), "pas parti")
	pass(sim, 0.1, up)
	local id, mushroom = next(sim.event.pieces)
	check(sim.event.name == "trampolines" and id, "pas de champignon")
	check(not PlanetEvents.touch(sim, id, -mushroom.up), "prise de l'autre côté de la planète")
	local before = sim.data.coins
	pass(sim, settings.Grow + 0.1, mushroom.up)
	check(sim.event.pieces[id] == nil and sim.event.caught == 1, "pas prise en marchant dessus")
	check(sim.data.coins > before, "pas de pièces")
	-- Sans y aller, il rentre sous terre et l'étoile est perdue.
	local other = next(sim.event.pieces)
	pass(sim, 0.1, up)
	other = other or next(sim.event.pieces)
	check(other, "pas de champignon suivant")
	pass(sim, settings.Rest + 0.1, -up)
	check(sim.event.pieces[other] == nil and sim.event.caught == 1, "toujours là, ou prise de loin")
end)

suite:test("les trampolines : toutes les étoiles donnent la prime", function()
	local sim, up = onPlanet(7)
	PlanetEvents.start(sim, "happening", 7)
	pass(sim, 0.1, up)
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		local _, mushroom = next(sim.event.pieces)
		pass(sim, 0.1, if mushroom then mushroom.up else up)
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas toutes prises à temps")
end)

suite:test("le Cristal : le Renard de cristal et son trophée", function()
	local sim, up = onPlanet(8)
	check(PlanetEvents.start(sim, "boss", 8), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "crystalfox" and sim.event.up, "pas de renard")
	sim.event.hp = 1
	check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
	check(sim.data.trophies["8"], "pas de trophée")
end)

suite:test("les cristaux chantants : la mélodie, une erreur la rejoue, une manche rapporte", function()
	local sim, up = onPlanet(8)
	local settings = EventConfig.Crystals
	check(PlanetEvents.start(sim, "happening", 8), "pas parti")
	pass(sim, 0.1, up)
	local event = sim.event
	pass(sim, 0.1, up)
	local count = 0
	for _ in event.pieces do
		count += 1
	end
	check(event.name == "crystals" and count == settings.Count, `{count} cristaux`)
	local first = event.pieces[1]
	check(not PlanetEvents.touch(sim, 1, first.up), "appui pendant l'écoute")
	sim:drain()
	pass(sim, settings.Pause + settings.NoteEvery * settings.FirstLength + settings.Tail + 0.5, up)
	local shown = 0
	for _, news in sim:drain() do
		if news.type == "eventNote" and news.what == "show" then
			shown += 1
		end
	end
	check(shown == settings.FirstLength, `{shown} notes jouées`)
	check(event.song.phase == "play" and sim:eventState().phase == "play", "pas à nous de jouer")
	-- Un mauvais cristal : la mélodie recommence, la même, sans rien rapporter.
	local sequence = table.clone(event.song.sequence)
	local wrong = sequence[1] % settings.Count + 1
	local coins = sim.data.coins
	check(PlanetEvents.touch(sim, wrong, event.pieces[wrong].up), "appui refusé")
	check(event.song.phase == "listen" and event.song.progress == 0, "pas rejoué")
	check(table.concat(event.song.sequence, ",") == table.concat(sequence, ","), "la mélodie a changé")
	check(sim.data.coins == coins, "des pièces pour une erreur")
	-- Puis la bonne : la manche rapporte une pièce par note, et la suivante a une note de plus.
	pass(sim, settings.Pause + settings.NoteEvery * #sequence + settings.Tail + 0.5, up)
	check(event.song.phase == "play", "pas à nous de jouer, la deuxième fois")
	for _, id in sequence do
		check(PlanetEvents.touch(sim, id, event.pieces[id].up), "bon cristal refusé")
	end
	check(sim.data.coins > coins and event.caught == #sequence, "pas de pièces pour la manche")
	check(event.song.round == 2 and #event.song.sequence == #sequence + 1, "la manche suivante n'a pas une note de plus")
	check(event.song.phase == "listen", "pas d'écoute après la manche")
end)

suite:test("les cristaux chantants : toutes les manches donnent la prime", function()
	local sim, up = onPlanet(8)
	check(PlanetEvents.start(sim, "happening", 8), "pas parti")
	pass(sim, 0.1, up)
	local before = sim.data.coins
	for _ = 1, 800 do
		if not sim.event then
			break
		end
		pass(sim, 0.1, up)
		local song = sim.event and sim.event.song
		if song and song.phase == "play" then
			for _, id in table.clone(song.sequence) do
				PlanetEvents.touch(sim, id, sim.event.pieces[id].up)
				if not sim.event then
					break
				end
			end
		end
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas toutes les manches à temps")
	check(ended.reward > 0 and sim.data.coins > before, "pas de pièces")
end)

suite:test("les Nuages : le Nuage d'orage et son trophée", function()
	local sim, up = onPlanet(9)
	check(PlanetEvents.start(sim, "boss", 9), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "stormcloud" and sim.event.up, "pas de nuage d'orage")
	sim.event.hp = 1
	check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
	check(sim.data.trophies["9"], "pas de trophée")
end)

-- Le joueur court jusqu'à l'anneau en cours, sans jamais le toucher à distance.
local function runRings(sim: any, up: Vector3, seconds: number)
	for _ = 1, math.round(seconds / 0.1) do
		if not sim.event then
			break
		end
		local current: number? = nil
		for id in sim.event.pieces do
			if not current or id < current then
				current = id
			end
		end
		pass(sim, 0.1, if current then sim.event.pieces[current].up else up)
	end
end

suite:test("la course d'anneaux : deux à la fois, dans l'ordre, du temps en plus à chacun", function()
	local sim, up = onPlanet(9)
	local settings = EventConfig.Rings
	check(PlanetEvents.start(sim, "happening", 9), "pas parti")
	pass(sim, 0.1, up)
	local event = sim.event
	local ids = {}
	for id in event.pieces do
		table.insert(ids, id)
	end
	table.sort(ids)
	check(event.name == "rings" and #ids == 2 and ids[2] == ids[1] + 1, `{#ids} anneaux posés`)
	check(not PlanetEvents.touch(sim, ids[1], event.pieces[ids[1]].up), "un anneau pris à distance")
	-- Passer près du suivant sans avoir pris le premier ne compte pas.
	pass(sim, 0.1, event.pieces[ids[2]].up)
	check(event.caught == 0 and event.pieces[ids[2]], "l'ordre n'est pas respecté")
	-- Le premier : une prime de temps, et un nouvel anneau posé.
	sim:drain()
	local before, coins = event.left, sim.data.coins
	pass(sim, 0.1, event.pieces[ids[1]].up)
	check(event.caught == 1 and not event.pieces[ids[1]], "le premier n'est pas pris")
	check(event.left > before - 0.3 + settings.TimeBonus - 0.01, "pas de temps en plus")
	check(sim.data.coins > coins, "pas de pièces")
	local gone = last(sim:drain(), "eventGone")
	check(gone and gone.left == event.left, "le client n'est pas prévenu du temps")
	pass(sim, 0.1, up)
	local count = 0
	for _ in event.pieces do
		count += 1
	end
	check(count == 2, `{count} anneaux posés après le premier`)
end)

suite:test("la course d'anneaux : tous pris, c'est la prime ; trop lent, ça s'arrête", function()
	local sim, up = onPlanet(9)
	local settings = EventConfig.Rings
	check(PlanetEvents.start(sim, "happening", 9), "pas parti")
	pass(sim, 0.1, up)
	local before = sim.data.coins
	runRings(sim, up, settings.MaxTime + settings.Total * 2)
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas tous pris")
	check(ended.reward > 0 and sim.data.coins > before, "pas de pièces")
	-- Resté sur place : le temps s'écoule, aucun anneau.
	local slow, slowUp = onPlanet(9)
	PlanetEvents.start(slow, "happening", 9)
	pass(slow, settings.Duration + 1, slowUp)
	local over = last(slow:drain(), "planetEventEnd")
	check(slow.event == nil and over and not over.won, "toujours là, ou gagné sans bouger")
end)

suite:test("les Jouets : le Robot à clé et son trophée", function()
	local sim, up = onPlanet(10)
	check(PlanetEvents.start(sim, "boss", 10), "pas parti")
	pass(sim, 0.1, up)
	check(sim.event.name == "robot" and sim.event.up, "pas de Robot à clé")
	sim.event.hp = 1
	check(PlanetEvents.hit(sim, sim.event.up), "coup refusé")
	check(sim.data.trophies["10"], "pas de trophée")
end)

suite:test("le train jouet : un jouet par wagon, posé sur le rail, pris en passant", function()
	local sim, up = onPlanet(10)
	local settings = EventConfig.Train
	check(PlanetEvents.start(sim, "happening", 10), "pas parti")
	-- Le joueur est parti de l'autre côté de la planète, pour que le train ne lui passe pas dessus.
	local start, elsewhere = -up, up
	pass(sim, 0.1, start)
	local event = sim.event
	check(event.name == "train" and event.up, "pas de train")
	local id, toy = next(event.pieces)
	check(id and toy and toy.wagon and toy.wagon >= 2, "pas de jouet lancé par un wagon")
	-- Il retombe loin de son wagon : il faut courir.
	local wagon = TrainTrack.place(sim.surface.radius, event.up, TrainTrack.angle(event.run, toy.wagon))
	check(sim.surface:distance(wagon, toy.up) >= settings.MinThrow * 0.5, "le jouet est tombé sur son wagon")
	local sent = last(sim:drain(), "eventPiece")
	check(sent and sent.wagon == toy.wagon and sent.run == event.run, "le client n'est pas prévenu du wagon")
	-- En vol, on ne le prend pas ; une fois posé, pas à distance non plus.
	pass(sim, 0.1, toy.up)
	check(event.caught == 0 and event.pieces[id], "pris en plein vol")
	check(not PlanetEvents.touch(sim, id, toy.up), "un jouet pris à distance")
	-- Posé : on le ramasse en courant dessus.
	local coins = sim.data.coins
	pass(sim, settings.Fall, toy.up)
	check(event.caught == 1 and not event.pieces[id], "le jouet n'est pas ramassé")
	check(sim.data.coins > coins, "pas de pièces")
	local gone = last(sim:drain(), "eventGone")
	check(gone and gone.caught and gone.run and gone.run > 0, "le client n'est pas recalé")
	-- Laissé au sol, il disparaît.
	pass(sim, settings.Every, elsewhere)
	local left = next(event.pieces)
	pass(sim, settings.Fall + settings.Rest + 0.5, elsewhere)
	check(left and not event.pieces[left], "le jouet ne disparaît pas")
end)

suite:test("le train jouet : tous les jouets, c'est la prime ; resté loin, rien", function()
	local sim, up = onPlanet(10)
	local settings = EventConfig.Train
	check(PlanetEvents.start(sim, "happening", 10), "pas parti")
	pass(sim, 0.1, up)
	local before = sim.data.coins
	-- Le joueur court après un jouet à la fois.
	for _ = 1, math.round(settings.Duration / 0.1) do
		if not sim.event then
			break
		end
		local target = nil
		for _, toy in sim.event.pieces do
			target = toy.up
			break
		end
		pass(sim, 0.1, target or up)
	end
	local ended = last(sim:drain(), "planetEventEnd")
	check(sim.event == nil and ended and ended.won, "pas tous pris")
	check(ended.reward > 0 and sim.data.coins > before, "pas de pièces")
	-- Immobile à l'autre bout de la planète : le train passe sans lui.
	local far, farUp = onPlanet(10)
	PlanetEvents.start(far, "happening", 10)
	pass(far, 0.1, farUp)
	local away = far.event.up
	local opposite = -away
	pass(far, settings.Duration + 1, opposite)
	local over = last(far:drain(), "planetEventEnd")
	check(far.event == nil and over and not over.won and over.reward == 0, "des jouets pris de loin")
end)

suite:test("sur la Terre terminée, il faut y retourner", function()
	local sim = Helpers.newSim() :: any
	Helpers.fill(sim, 0)
	sim:rebirth()
	check(sim.data.planet == 2, "pas décollé")
	sim.data.playTime = EventConfig.MinPlayTime
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, 0.1, sim:tileCenter(sim.data.tiles[1] or 1))
	check(not sim.event.started, "commencé sur la mauvaise planète")
	check(sim:enterVisit(1), "pas de retour sur la Terre")
	pass(sim, 0.1, Vector3.yAxis)
	check(sim.event.started and sim.event.up, "le boss n'attend pas sur la Terre")
end)

return suite
