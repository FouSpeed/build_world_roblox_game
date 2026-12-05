--!strict
-- Les événements d'une planète, côté serveur : un boss à battre à l'épée avec ses animaux, ou le
-- happening de la planète (sur la Terre, le grand vent). Chaque joueur a les siens. Le serveur
-- décide de tout ; le client ne fait que montrer. Voir EventConfig.

local EventConfig = require(script.Parent.Parent.Config.EventConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)

type Sim = SimCore.Sim
type PlanetEvent = SimCore.PlanetEvent

local ANIMAL_REPORT = 0.5 -- secondes entre deux annonces des dégâts des animaux

local PlanetEvents = {}

local function between(sim: Sim, low: number, high: number): number
	return sim.eventRandom:NextNumber(low, high)
end

function PlanetEvents.reset(sim: Sim, seed: number?)
	-- Un tirage à part : les événements ne changent pas le reste de la partie.
	sim.eventRandom = if seed then Random.new(seed + 7919) else Random.new()
	sim.event = nil
	sim.eventWait = between(sim, EventConfig.FirstMin, EventConfig.FirstMax)
	sim.eventId = 0
	sim.eventKind = ""
end

-- La planète où se trouve le joueur, sa surface et ses cases posées.
local function shown(sim: Sim): (number, any, { number })
	local visit = sim.visit
	if visit then
		return visit.past.planet, visit.surface, visit.tiles
	end
	return sim.data.planet, sim.surface, sim.data.tiles
end

local function finished(sim: Sim, planet: number): boolean
	for _, past in sim.data.history do
		if past.planet == planet then
			return true
		end
	end
	return false
end

-- Vrai si le joueur peut encore se rendre sur cette planète.
local function reachable(sim: Sim, planet: number): boolean
	return sim.data.planet == planet or finished(sim, planet)
end

-- Les planètes où un événement peut avoir lieu maintenant.
local function candidates(sim: Sim): { number }
	local found = {}
	for planet in EventConfig.Planets do
		if finished(sim, planet) or (sim.data.planet == planet and #sim.data.tiles >= EventConfig.MinTiles) then
			table.insert(found, planet)
		end
	end
	table.sort(found)
	return found
end

-- Ce que le client sait de l'événement.
function PlanetEvents.state(sim: Sim): { [string]: any }?
	local event = sim.event
	if not event then
		return nil
	end
	local leaves = {}
	for id, leaf in event.leaves do
		table.insert(leaves, { id = id, up = leaf.up, age = leaf.age })
	end
	return {
		id = event.id,
		kind = event.kind,
		name = event.name,
		planet = event.planet,
		started = event.started,
		left = event.left,
		hp = event.hp,
		health = event.health,
		up = event.up,
		move = event.move,
		leaves = leaves,
		caught = event.caught,
		total = EventConfig.Wind.Leaves,
	}
end

local function announce(sim: Sim)
	SimCore.emit(sim, { type = "planetEvent", event = PlanetEvents.state(sim) })
end

-- Lance un événement ("boss" ou "wind") sur cette planète.
function PlanetEvents.start(sim: Sim, kind: string, planet: number): boolean
	local settings = EventConfig.Planets[planet]
	if not settings or not reachable(sim, planet) or (kind ~= "boss" and kind ~= "wind") then
		return false
	end
	sim.eventId += 1
	sim.eventKind = kind
	sim.event = {
		id = sim.eventId,
		kind = kind,
		name = if kind == "boss" then settings.Boss else settings.Happening,
		planet = planet,
		started = false,
		left = EventConfig.Arrive,
		hp = if kind == "boss" then EventConfig.Boss.Health else 0,
		health = if kind == "boss" then EventConfig.Boss.Health else 0,
		up = nil,
		move = 0,
		strikes = {},
		animalDamage = 0,
		animalTimer = 0,
		leaves = {},
		nextLeaf = 1,
		spawnTimer = EventConfig.Wind.Every,
		caught = 0,
		coins = 0,
		age = 0,
	}
	announce(sim)
	return true
end

local function close(sim: Sim, won: boolean, reward: number, trophy: boolean)
	local event = sim.event :: PlanetEvent
	sim.event = nil
	sim.eventWait = between(sim, EventConfig.IntervalMin, EventConfig.IntervalMax)
	SimCore.emit(sim, {
		type = "planetEventEnd",
		id = event.id,
		kind = event.kind,
		name = event.name,
		won = won,
		reward = reward,
		trophy = trophy,
	})
end

local function bossWon(sim: Sim)
	local event = sim.event :: PlanetEvent
	local data = sim.data
	local reward = math.floor(Economy.creatureValue(data) * EventConfig.Boss.Reward + 0.5)
	data.coins += reward
	local key = tostring(event.planet)
	local trophy = data.trophies[key] ~= true
	if trophy then
		data.trophies[key] = true
		SimCore.emit(sim, { type = "inventory" })
	end
	SimCore.notice(sim, `event.{event.name}.won`, { event = event.name, coins = reward })
	if trophy then
		SimCore.notice(sim, `event.{event.name}.trophy`)
	end
	close(sim, true, reward, trophy)
end

local function windOver(sim: Sim)
	local event = sim.event :: PlanetEvent
	local total = EventConfig.Wind.Leaves
	local bonus = 0
	if event.caught >= total then
		bonus = math.floor(Economy.creatureValue(sim.data) * EventConfig.Wind.AllBonus + 0.5)
		sim.data.coins += bonus
	end
	SimCore.notice(sim, if bonus > 0 then "event.wind.all" else "event.wind.done", {
		event = event.name,
		n = event.caught,
		total = total,
		coins = event.coins + bonus,
	})
	close(sim, event.caught >= total, event.coins + bonus, false)
end

-- Les endroits à ne pas serrer de près : le panneau et le portail (grands), arbres et machines.
local function obstacles(sim: Sim): { { up: Vector3, room: number } }
	local planet, surface = shown(sim)
	local data = sim.data
	local visit = sim.visit
	local kind = PlanetCatalog.get(planet)
	local n = surface.tilesPerEdge
	local found = {}
	local function add(tile: number, room: number)
		if tile ~= 0 then
			table.insert(found, { up = CubeSphere.center(tile, n), room = room })
		end
	end
	add(CubeSphere.refId(kind.Board, n), EventConfig.Boss.BoardRoom)
	add(CubeSphere.refId(kind.Portal, n), EventConfig.Boss.BoardRoom)
	for _, tree in if visit then visit.past.trees else data.trees do
		add(tree.tile, EventConfig.Boss.TreeRoom)
	end
	for _, machine in if visit then {} else data.machines do
		add(machine.tile, EventConfig.Boss.TreeRoom)
	end
	return found
end

-- Une case posée à `low`..`high` studs de `up`, sans arbre ni machine ; la plus proche de ces
-- distances s'il n'y en a pas. `clear` (le boss) : de préférence loin de ce qui le cacherait.
local function spot(sim: Sim, up: Vector3, low: number, high: number, clear: boolean?): Vector3
	local planet, surface, tiles = shown(sim)
	local data = sim.data
	local visit = sim.visit
	local built = SimCore.builtTiles(
		planet,
		if visit then visit.past.trees else data.trees,
		if visit then {} else data.machines
	)
	local around = if clear then obstacles(sim) else {}
	local good: { Vector3 } = {}
	local open: { Vector3 } = {} -- à bonne distance et dégagées
	local best, bestGap = up, math.huge
	for _, tile in tiles do
		if not built[tile] then
			local center = CubeSphere.center(tile, surface.tilesPerEdge)
			local distance = surface:distance(center, up)
			if distance >= low and distance <= high then
				table.insert(good, center)
				local free = clear == true
				for _, obstacle in around do
					if free and surface:distance(center, obstacle.up) < obstacle.room then
						free = false
					end
				end
				if free then
					table.insert(open, center)
				end
			else
				local gap = if distance < low then low - distance else distance - high
				if gap < bestGap then
					best, bestGap = center, gap
				end
			end
		end
	end
	if #open > 0 then
		return open[sim.eventRandom:NextInteger(1, #open)]
	end
	if #good > 0 then
		return good[sim.eventRandom:NextInteger(1, #good)]
	end
	return best
end

local function damage(sim: Sim, amount: number, by: string)
	local event = sim.event :: PlanetEvent
	event.hp = math.max(0, event.hp - amount)
	SimCore.emit(sim, { type = "bossHit", id = event.id, hp = event.hp, by = by })
	if event.hp <= 0 then
		bossWon(sim)
	end
end

-- Il replonge et ressort ailleurs quand sa vie passe sous 2/3 puis 1/3.
local function maybeMove(sim: Sim, playerUp: Vector3)
	local event = sim.event
	local settings = EventConfig.Boss
	if not event or event.kind ~= "boss" or event.move >= settings.Moves then
		return
	end
	if event.hp > event.health * (1 - (event.move + 1) / (settings.Moves + 1)) then
		return
	end
	event.move += 1
	event.up = spot(sim, event.up or playerUp, settings.MinDistance, settings.MaxDistance + 4, true)
	announce(sim)
end

-- Le joueur (ou un ami en visite, `by`) donne un coup d'épée au boss : vrai s'il porte.
function PlanetEvents.hit(sim: Sim, hitterUp: Vector3?, by: string?): boolean
	local event = sim.event
	if not event or event.kind ~= "boss" or not event.started or not hitterUp then
		return false
	end
	local planet, surface = shown(sim)
	local up = event.up
	if planet ~= event.planet or not up then
		return false
	end
	if surface:distance(up, hitterUp) > EventConfig.Boss.TapReach then
		return false
	end
	local who = by or "player"
	local last = event.strikes[who]
	if last and event.age - last < EventConfig.Boss.TapGap - 1e-6 then
		return false
	end
	event.strikes[who] = event.age
	damage(sim, 1, who)
	return true
end

local function takeLeaf(sim: Sim, id: number, by: string)
	local event = sim.event :: PlanetEvent
	local leaf = event.leaves[id]
	event.leaves[id] = nil
	local value = math.floor(Economy.creatureValue(sim.data) * EventConfig.Wind.Value + 0.5)
	sim.data.coins += value
	event.coins += value
	event.caught += 1
	SimCore.emit(sim, { type = "windGone", leaf = id, caught = true, value = value, by = by, up = leaf.up })
end

-- Le joueur (ou un ami) appuie sur une feuille du tourbillon.
function PlanetEvents.catchLeaf(sim: Sim, id: number, catcherUp: Vector3?, by: string?): boolean
	local event = sim.event
	if not event or event.kind ~= "wind" or not catcherUp then
		return false
	end
	local leaf = event.leaves[id]
	local planet, surface = shown(sim)
	if not leaf or planet ~= event.planet then
		return false
	end
	if surface:distance(leaf.up, catcherUp) > EventConfig.Wind.TapReach then
		return false
	end
	takeLeaf(sim, id, by or "player")
	return true
end

local function stepBoss(sim: Sim, dt: number, playerUp: Vector3)
	local event = sim.event :: PlanetEvent
	local rate = 0
	for _, key in sim.data.active do
		rate += Economy.animalRate(key) * EventConfig.Boss.AnimalDamage
	end
	event.animalDamage += rate * dt
	event.animalTimer += dt
	if event.animalTimer >= ANIMAL_REPORT then
		event.animalTimer = 0
		local whole = math.floor(event.animalDamage)
		if whole >= 1 then
			event.animalDamage -= whole
			damage(sim, whole, "animal")
		end
	end
	if sim.event == event then
		maybeMove(sim, playerUp)
	end
end

local function stepWind(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Wind
	for id, leaf in event.leaves do
		leaf.age += dt
		if leaf.age >= settings.Fall + settings.Rest then
			event.leaves[id] = nil
			SimCore.emit(sim, { type = "windGone", leaf = id, caught = false })
		end
	end
	if not playerUp then
		return
	end
	local _, surface = shown(sim)
	-- En marchant dessous, quand elle est assez basse.
	for id, leaf in event.leaves do
		if
			leaf.age >= settings.Fall * settings.LowShare
			and surface:distance(leaf.up, playerUp) <= settings.TouchReach
		then
			takeLeaf(sim, id, "player")
		end
	end
	event.spawnTimer += dt
	if event.spawnTimer >= settings.Every and event.nextLeaf <= settings.Leaves then
		event.spawnTimer = 0
		local id = event.nextLeaf
		event.nextLeaf += 1
		local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance)
		event.leaves[id] = { up = up, age = 0 }
		SimCore.emit(sim, { type = "windLeaf", id = event.id, leaf = id, up = up })
	end
end

-- `playerUp` : la place du joueur sur la planète où il se trouve, nil s'il n'est sur aucune.
function PlanetEvents.step(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event
	if not event then
		if sim.skyBusy then
			return -- une pluie de comètes : l'événement attend
		end
		sim.eventWait = math.max(0, sim.eventWait - dt)
		if sim.eventWait > 0 or sim.data.playTime < EventConfig.MinPlayTime then
			return
		end
		local list = candidates(sim)
		if #list == 0 then
			sim.eventWait = EventConfig.Retry
			return
		end
		local planet = list[sim.eventRandom:NextInteger(1, #list)]
		local here = shown(sim)
		if table.find(list, here) then
			planet = here
		end
		-- Le happening d'abord (plus doux), puis ils alternent.
		PlanetEvents.start(sim, if sim.eventKind == "wind" then "boss" else "wind", planet)
		return
	end

	if not reachable(sim, event.planet) then
		close(sim, false, 0, false) -- après un rebirth, la planète n'est plus là
		return
	end
	event.age += dt
	local planet = shown(sim)
	local here = if planet == event.planet then playerUp else nil
	if here and not event.started then
		event.started = true
		if event.kind == "boss" then
			event.left = EventConfig.Boss.Duration
			event.up = spot(sim, here, EventConfig.Boss.MinDistance, EventConfig.Boss.MaxDistance, true)
		else
			event.left = EventConfig.Wind.Duration
		end
		announce(sim)
	end

	event.left -= dt
	if event.left <= 0 then
		if not event.started then
			SimCore.notice(sim, `event.{event.name}.missed`)
			close(sim, false, 0, false)
		elseif event.kind == "boss" then
			SimCore.notice(sim, `event.{event.name}.fled`)
			close(sim, false, 0, false)
		else
			windOver(sim)
		end
		return
	end
	if not event.started then
		return
	end
	if event.kind == "boss" then
		if here then
			stepBoss(sim, dt, here)
		end
	else
		stepWind(sim, dt, here)
		-- Toutes les feuilles sont passées : fini sans attendre.
		if sim.event == event and event.nextLeaf > EventConfig.Wind.Leaves and next(event.leaves) == nil then
			windOver(sim)
		end
	end
end

return PlanetEvents
