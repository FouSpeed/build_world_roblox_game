--!strict
-- Les événements des planètes : quand ils arrivent, le boss, le grand vent et leurs récompenses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local PlanetEvents = require(Shared.Game.PlanetEvents)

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
	check(sent and sent.event.kind == "wind" and sent.event.planet == 1, "pas de grand vent")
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
	check(not PlanetEvents.start(sim, "boss", 2), "la Roche n'a pas encore d'événement")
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
	check(sim.event.hp <= sim.event.health - 10, `{sim.event.hp} points de vie`)
end)

suite:test("le boss s'en va si on n'en vient pas à bout", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "boss", 1)
	pass(sim, EventConfig.Boss.Duration + 1, up)
	check(sim.event == nil and not sim.data.trophies["1"], "toujours là, ou un trophée")
end)

suite:test("le grand vent : attraper en marchant ou en appuyant, prime si tout est pris", function()
	local sim, up = ready()
	PlanetEvents.start(sim, "wind", 1)
	pass(sim, EventConfig.Wind.Every + 0.2, up)
	local id, leaf = next(sim.event.leaves)
	check(id and leaf, "pas de feuille")
	check(not PlanetEvents.catchLeaf(sim, id, -leaf.up), "attrapée de l'autre côté de la planète")
	check(PlanetEvents.catchLeaf(sim, id, leaf.up), "appui refusé")
	check(not PlanetEvents.catchLeaf(sim, id, leaf.up), "attrapée deux fois")
	local before = sim.data.coins
	for _ = 1, 600 do
		if not sim.event then
			break
		end
		pass(sim, 0.1, up)
		if sim.event then
			for other, one in sim.event.leaves do
				PlanetEvents.catchLeaf(sim, other, one.up)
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
	PlanetEvents.start(sim, "wind", 1)
	pass(sim, 0.1, up)
	pass(sim, EventConfig.Wind.Duration + 1, -up)
	check(sim.event == nil, "le vent souffle toujours")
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
