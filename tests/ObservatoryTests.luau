--!strict
-- L'observatoire : planètes montrées et leur place, désignation, et voyages acceptés ou
-- refusés par le serveur (portails et « Y aller »).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraConfig = require(Shared.Config.CameraConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local Observatory = require(Shared.Game.Observatory)
local PlayerSession = require((ServerScriptService :: any).Server.PlayerSession)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Observatoire")

local SLOT = 3

-- Une session de serveur avec un faux joueur, qu'on déplace en posant son personnage.
local function newSession(rebirth: boolean)
	local sim = Helpers.newSim(1)
	sim.data.planet = 1
	if rebirth then
		Helpers.fill(sim, 0)
		assert(sim:rebirth(), "renaissance")
	end

	local character = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = character
	Instance.new("Humanoid").Parent = character

	local attributes = {}
	local player = {
		Character = character,
		SetAttribute = function(_, name: string, value: any)
			attributes[name] = value
		end,
	}
	local sent: { any } = {}
	local update = {
		FireClient = function(_, _, message: any)
			table.insert(sent, message)
		end,
	}
	local session = PlayerSession.new(player :: any, SLOT, { Data = sim.data }, false, update :: any)
	session:handle("ready", nil, nil)

	local function move(position: Vector3)
		root.CFrame = CFrame.new(position)
	end
	-- Sur le portail de la planète affichée.
	local function toPlanetPortal()
		local planet = session.sim:shownPlanet()
		local kind = PlanetCatalog.Planets[planet]
		local up = CubeSphere.center(CubeSphere.refId(kind.Portal, kind.TilesPerEdge), kind.TilesPerEdge)
		move(WorldConfig.planetCenter(SLOT) + up * (kind.Radius + 3))
	end
	local function act(action: string, value: any)
		session:step(1) -- rend des demandes disponibles
		session:handle(action, value, nil)
	end
	return {
		session = session,
		sent = sent,
		attributes = attributes,
		move = move,
		toPlanetPortal = toPlanetPortal,
		act = act,
	}
end

local STANDING = Vector3.new(0, 3, 0)
local FAR = Vector3.new(0, 3, 50)

local function atIslandPortal(): Vector3
	return WorldConfig.portalCFrame(SLOT).Position + STANDING
end

local function atObservatoryPortal(): Vector3
	return WorldConfig.observatoryPortalCFrame().Position + STANDING
end

local function atReturnPortal(slot: number): Vector3
	return WorldConfig.returnPortalCFrame(slot).Position + STANDING
end

suite:test("l'observatoire montre les planètes terminées puis celle en cours", function()
	local function describe(planet: number, history: { { planet: number } }): string
		local parts = {}
		for _, entry in Observatory.entries(planet, history) do
			table.insert(parts, `{entry.planet}{if entry.finished then "!" else ""}`)
		end
		return table.concat(parts, " ")
	end
	check(describe(0, {}) == "", "rien n'est commencé")
	check(describe(1, {}) == "1", "première planète")
	check(describe(2, { { planet = 1 } }) == "1! 2", "après une renaissance")
	check(describe(3, { { planet = 2 }, { planet = 1 } }) == "1! 2! 3", "ordre des renaissances")
	check(describe(2, { { planet = 1 }, { planet = 2 } }) == "1! 2!", "planète comptée une fois")
end)

suite:test("toutes les planètes du ciel se voient d'un coup, sans se toucher", function()
	-- Le pire cas : les planètes 1 à 10 puis la planète 11 à sa taille maximale.
	local biggest = PlanetCatalog.get(PlanetCatalog.Count + 1)
	for level = 2, 10 do
		local kind = PlanetCatalog.get(PlanetCatalog.Count + level)
		if kind.Radius > biggest.Radius then
			biggest = kind
		end
	end
	local horizontal = math.rad(50) -- moitié du champ de vision, écran large
	local vertical = math.rad(CameraConfig.FieldOfView / 2)
	local LABEL = 24 + 12 -- le nom au-dessus de la planète
	for count = 1, PlanetCatalog.Count + 1 do
		local radii = {}
		for index = 1, count - 1 do
			radii[index] = PlanetCatalog.get(index).Radius
		end
		radii[count] = biggest.Radius
		local places = Observatory.layout(radii)
		check(#places == count, `{count} planètes : places manquantes`)
		for index, place in places do
			local radius = radii[index]
			check(place.Z < 0 and place.Magnitude > 400, `{count} planètes : la {index} est mal placée`)
			local side = math.atan2(math.abs(place.X), -place.Z) + math.asin(radius / place.Magnitude)
			local top = math.asin((place.Y + radius + LABEL) / place.Magnitude)
			check(side < horizontal and top < vertical, `{count} planètes : la {index} sort de l'écran`)
			-- Le bord de la plateforme cache ce qui est plus bas que 9° environ sous le regard.
			check(math.asin((place.Y - radius) / place.Magnitude) > -math.rad(8), `{count} planètes : la {index} trop basse`)
			for other = 1, index - 1 do
				local below, above = places[other], place
				local gap = (above - below).Magnitude
				check(gap > radius + radii[other] + 20, `{count} planètes : {other} et {index} se touchent`)
				if above.Y > below.Y + 50 then
					-- Le nom de celle du bas ne cache pas celle du haut.
					local label = math.asin((below.Y + radii[other] + LABEL) / below.Magnitude)
					local bottom = math.asin((above.Y - radius) / above.Magnitude)
					check(bottom > label, `{count} planètes : le nom de la {other} cache la {index}`)
				elseif math.abs(above.Y - below.Y) < 1 and other == index - 1 then
					check(below.X < above.X, `{count} planètes : {other} et {index} pas de gauche à droite`)
				end
			end
		end
		check(count > 6 or math.abs(places[1].Y - places[count].Y) < 1, `{count} planètes : deux rangées`)
	end
end)

suite:test("on désigne la planète que traverse le regard, la plus proche d'abord", function()
	local spheres = {
		{ center = Vector3.new(0, 0, -100), radius = 10 },
		{ center = Vector3.new(40, 0, -100), radius = 10 },
		{ center = Vector3.new(0, 0, -300), radius = 50 },
	}
	local function pick(direction: Vector3): number?
		return Observatory.pick(Vector3.zero, direction, spheres)
	end
	check(pick(Vector3.new(0, 0, -1)) == 1, "la plus proche")
	check(pick(Vector3.new(40, 5, -100)) == 2, "celle de droite")
	check(pick(Vector3.new(0, 14, -100)) == 3, "celle de derrière, qui dépasse")
	check(pick(Vector3.new(0, 1, 0)) == nil, "le ciel vide")
	check(pick(Vector3.new(0, 0, 1)) == nil, "derrière le joueur")
end)

suite:test("la fiche donne la production d'une heure", function()
	local sim = Helpers.newSim()
	local data = sim.data
	local tree = { id = 1, tile = 1, kind = "epic", birth = data.clock }
	local expected = Economy.resourceRate(data, 1, { tree }) * 3600
	check(expected > 0 and Observatory.perHour(data, 1, { tree }) == expected, "production fausse")
	check(Observatory.perHour(data, 1, {}) == 0, "production sans arbre")
end)

suite:test("les portails mènent à l'observatoire et en reviennent, à portée seulement", function()
	local game = newSession(false)
	local session = game.session
	local function expect(zone: string, message: string)
		check(session.zone == zone, `{message} (zone {session.zone})`)
	end

	game.toPlanetPortal()
	game.act("travel", "observatory")
	expect("planet", "la planète en cours ne mène qu'à l'île")
	game.act("travel", "island")
	expect("island", "portail de la planète")

	game.move(STANDING)
	game.act("travel", "observatory")
	expect("island", "observatoire à distance")
	game.move(atObservatoryPortal())
	game.act("travel", "observatory")
	expect("observatory", "portail de l'observatoire")
	check(game.attributes.Zone == "observatory", "zone non publiée")

	game.move(atReturnPortal(SLOT) + FAR)
	game.act("travel", "island")
	expect("observatory", "retour à distance")
	game.move(atReturnPortal(SLOT + 1))
	game.act("travel", "island")
	expect("observatory", "retour par la plateforme d'un autre")
	game.move(atReturnPortal(SLOT))
	game.act("travel", "planet")
	expect("observatory", "pas de planète depuis l'observatoire")
	game.act("travel", "island")
	expect("island", "portail de retour")

	game.move(atIslandPortal())
	game.act("travel", "planet")
	expect("planet", "portail de sa planète")
end)

suite:test("« Y aller » n'emmène que sur une planète terminée, depuis sa plateforme", function()
	local game = newSession(true)
	local session = game.session
	local function refused(message: string)
		check(session.sim.visit == nil, message)
	end

	game.act("visit", 1)
	refused("départ depuis la planète en cours")
	game.toPlanetPortal()
	game.act("travel", "island")
	game.move(atObservatoryPortal())
	game.act("visit", 1)
	refused("départ depuis l'île")
	game.act("travel", "observatory")

	local payload = nil
	for _, message in game.sent do
		if message.zone == "observatory" then
			payload = message.observatory
		end
	end
	check(payload ~= nil and #payload == 1 and payload[1].planet == 1, "planètes terminées non envoyées")
	check(payload[1].trees ~= nil and payload[1].waiting ~= nil, "arbres ou ressource manquants")

	game.move(WorldConfig.observatoryCenter(SLOT + 1) + STANDING)
	game.act("visit", 1)
	refused("départ depuis la plateforme d'un autre")
	game.move(WorldConfig.observatoryCenter(SLOT) + STANDING)
	game.act("visit", 2)
	refused("planète en cours")
	game.act("visit", "1")
	refused("numéro de planète invalide")
	game.act("visit", 1)
	check(session.sim.visit ~= nil and session.zone == "planet", "visite refusée")

	game.toPlanetPortal()
	game.act("travel", "island")
	check(session.sim.visit ~= nil and session.zone == "planet", "la planète terminée ne mène pas à l'île")
	game.act("travel", "observatory")
	check(session.zone == "observatory", "pas de retour à l'observatoire")
	refused("la visite continue après le retour")
end)

return suite
