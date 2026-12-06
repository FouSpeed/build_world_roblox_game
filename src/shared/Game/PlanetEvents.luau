--!strict
-- Les événements d'une planète, côté serveur : un boss à battre à l'épée avec ses animaux, ou le
-- happening de la planète (grand vent sur la Terre, géodes sur la Roche, trésor enfoui dans le
-- Désert, marée sur l'Océan, éruption sur la Lave, piñata sur les Bonbons, trampolines sur les
-- Champignons, cristaux chantants sur le Cristal, course d'anneaux sur les Nuages, train jouet sur
-- les Jouets). Chaque joueur a les siens. Le serveur décide de tout ; le client ne fait que
-- montrer. Voir EventConfig.

local EventConfig = require(script.Parent.Parent.Config.EventConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local SphereMath = require(script.Parent.Parent.Planet.SphereMath)
local BossShapes = require(script.Parent.BossShapes)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)
local TrainTrack = require(script.Parent.TrainTrack)

type Sim = SimCore.Sim
type PlanetEvent = SimCore.PlanetEvent

local ANIMAL_REPORT = 0.5 -- secondes entre deux annonces des dégâts des animaux

local HAPPENINGS: { [string]: any } = {
	wind = EventConfig.Wind,
	geodes = EventConfig.Geodes,
	treasure = EventConfig.Treasure,
	tide = EventConfig.Tide,
	eruption = EventConfig.Eruption,
	pinata = EventConfig.Pinata,
	trampolines = EventConfig.Trampolines,
	crystals = EventConfig.Crystals,
	rings = EventConfig.Rings,
	train = EventConfig.Train,
}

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

-- Ce que le client sait de l'événement. Un trésor pas encore trouvé n'en fait pas partie.
function PlanetEvents.state(sim: Sim): { [string]: any }?
	local event = sim.event
	if not event then
		return nil
	end
	local pieces = {}
	for id, piece in event.pieces do
		if not piece.hidden then
			table.insert(pieces, { id = id, up = piece.up, age = piece.age, hp = piece.hp, wagon = piece.wagon })
		end
	end
	local happening = HAPPENINGS[event.name]
	local song = event.song
	return {
		id = event.id,
		kind = event.kind,
		name = event.name,
		planet = event.planet,
		started = event.started,
		run = event.run, -- train jouet : le client roule avec le même temps
		left = event.left,
		hp = event.hp,
		health = event.health,
		up = event.up,
		move = event.move,
		pieces = pieces,
		heat = event.heat,
		clue = event.clue,
		slam = event.slam,
		high = event.high,
		caught = event.caught,
		total = if happening then happening.Total else 0,
		-- Cristaux : écoute ou jeu, la manche, les notes rejouées et la longueur de la mélodie.
		phase = if song then song.phase else nil,
		round = if song then song.round else nil,
		progress = if song then song.progress else nil,
		length = if song then #song.sequence else nil,
	}
end

local function announce(sim: Sim)
	SimCore.emit(sim, { type = "planetEvent", event = PlanetEvents.state(sim) })
end

-- Lance un événement ("boss" ou "happening") sur cette planète.
function PlanetEvents.start(sim: Sim, kind: string, planet: number): boolean
	local settings = EventConfig.Planets[planet]
	if not settings or not reachable(sim, planet) or (kind ~= "boss" and kind ~= "happening") then
		return false
	end
	sim.eventId += 1
	sim.eventKind = kind
	local name = if kind == "boss" then settings.Boss else settings.Happening
	local health = if kind == "boss"
		then EventConfig.Boss.Health
		elseif name == "pinata" then EventConfig.Pinata.Hits
		else 0
	sim.event = {
		id = sim.eventId,
		kind = kind,
		name = name,
		planet = planet,
		started = false,
		left = EventConfig.Arrive,
		hp = health, -- boss, ou piñata : les coups qui restent
		health = health,
		up = nil,
		move = 0,
		strikes = {},
		animalDamage = 0,
		animalTimer = 0,
		pieces = {},
		nextPiece = 1,
		spawnTimer = if name == "tide" then EventConfig.Tide.Rise elseif name == "train" then EventConfig.Train.Every else 0,
		high = name == "tide", -- la marée commence haute
		heat = 1,
		clue = nil,
		attackWait = EventConfig.Boss.AttackMax,
		slam = nil,
		stunnedUntil = 0,
		caught = 0,
		coins = 0,
		age = 0,
		run = 0,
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

local function happeningOver(sim: Sim)
	local event = sim.event :: PlanetEvent
	local settings = HAPPENINGS[event.name]
	local total = settings.Total
	local bonus = 0
	if event.caught >= total then
		bonus = math.floor(Economy.creatureValue(sim.data) * settings.AllBonus + 0.5)
		sim.data.coins += bonus
	end
	SimCore.notice(sim, `event.{event.name}.{if bonus > 0 then "all" else "done"}`, {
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
local function spot(
	sim: Sim,
	up: Vector3,
	low: number,
	high: number,
	clear: boolean?,
	avoid: { { up: Vector3, room: number } }?
): Vector3
	local planet, surface, tiles = shown(sim)
	local data = sim.data
	local visit = sim.visit
	local built = SimCore.builtTiles(
		planet,
		if visit then visit.past.trees else data.trees,
		if visit then {} else data.machines
	)
	local around = if clear then obstacles(sim) else {}
	for _, more in avoid or {} do
		table.insert(around, more)
	end
	local good: { Vector3 } = {}
	local open: { Vector3 } = {} -- à bonne distance et dégagées
	local apart: { Vector3 } = {} -- à bonne distance, loin au moins de ce qui est dans `avoid`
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
				local alone = avoid ~= nil
				for _, other in avoid or {} do
					if surface:distance(center, other.up) < other.room then
						alone = false
					end
				end
				if alone then
					table.insert(apart, center)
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
	if #apart > 0 then
		return apart[sim.eventRandom:NextInteger(1, #apart)]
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

-- Les bonbons jaillissent. La piñata va ensuite ailleurs, ou disparaît s'il n'en reste plus.
local function burstPinata(sim: Sim, hitterUp: Vector3)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Pinata
	local from = event.up :: Vector3
	local others = {}
	for _, candy in event.pieces do
		table.insert(others, { up = candy.up, room = settings.Room })
	end
	for _ = 1, settings.Total // settings.Stages do
		local id = event.nextPiece
		event.nextPiece += 1
		local up = spot(sim, from, settings.MinCandy, settings.MaxCandy, false, others)
		table.insert(others, { up = up, room = settings.Room })
		event.pieces[id] = { up = up, age = 0, hp = 1 }
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
	end
	if event.nextPiece <= settings.Total then
		event.move += 1
		event.hp = event.health
		event.up = spot(sim, hitterUp, settings.MinDistance, settings.MaxDistance, true, { { up = from, room = 12 } })
	else
		event.up = nil
	end
	announce(sim)
end

-- Le joueur (ou un ami en visite, `by`) donne un coup d'épée au boss, ou de bâton à la piñata :
-- vrai s'il porte.
function PlanetEvents.hit(sim: Sim, hitterUp: Vector3?, by: string?): boolean
	local event = sim.event
	if not event or not event.started or not hitterUp then
		return false
	end
	local pinata = event.name == "pinata"
	if event.kind ~= "boss" and not (pinata and event.hp > 0) then
		return false
	end
	local planet, surface = shown(sim)
	local up = event.up
	if planet ~= event.planet or not up then
		return false
	end
	local reach = if pinata then EventConfig.Pinata.TapReach else EventConfig.Boss.TapReach
	if surface:distance(up, hitterUp) > reach then
		return false
	end
	local who = by or "player"
	if who == "player" and event.age < event.stunnedUntil then
		return false -- assommé
	end
	local last = event.strikes[who]
	if last and event.age - last < EventConfig.Boss.TapGap - 1e-6 then
		return false
	end
	event.strikes[who] = event.age
	if pinata then
		event.hp -= 1
		SimCore.emit(sim, { type = "bossHit", id = event.id, hp = event.hp, by = who })
		if event.hp <= 0 then
			burstPinata(sim, hitterUp)
		end
	else
		damage(sim, 1, who)
	end
	return true
end

-- Un objet du happening est pris : ses pièces.
local function take(sim: Sim, id: number, by: string)
	local event = sim.event :: PlanetEvent
	local piece = event.pieces[id]
	event.pieces[id] = nil
	local value = math.floor(Economy.creatureValue(sim.data) * HAPPENINGS[event.name].Value + 0.5)
	sim.data.coins += value
	event.coins += value
	event.caught += 1
	-- Course d'anneaux : chaque anneau rajoute du temps ; le client recale son compte à rebours.
	local left: number? = nil
	if event.name == "rings" then
		event.left = math.min(event.left + EventConfig.Rings.TimeBonus, EventConfig.Rings.MaxTime)
		left = event.left
	end
	SimCore.emit(sim, {
		type = "eventGone",
		piece = id,
		caught = true,
		value = value,
		by = by,
		up = piece.up,
		left = left,
		run = event.run, -- train jouet : le client se recale
	})
end

-- La mélodie repart du début, après un temps d'attente.
local function listenAgain(sim: Sim)
	local event = sim.event :: PlanetEvent
	local song = event.song :: any
	song.phase = "listen"
	song.progress = 0
	song.shown = 0
	song.wait = EventConfig.Crystals.Pause
	SimCore.emit(sim, { type = "eventNote", id = event.id, what = "listen", length = #song.sequence, round = song.round })
end

-- Quelqu'un appuie sur un cristal pendant que c'est à lui de jouer. Un bon cristal avance la
-- mélodie ; la manche finie rapporte une pièce par note et ajoute une note à la suivante ; un
-- mauvais la fait rejouer. Vrai si l'appui a compté.
local function playCrystal(sim: Sim, id: number): boolean
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Crystals
	local song = event.song
	if not song or song.phase ~= "play" or not event.pieces[id] then
		return false
	end
	if song.sequence[song.progress + 1] ~= id then
		SimCore.emit(sim, { type = "eventNote", id = event.id, what = "bad", crystal = id })
		listenAgain(sim)
		return true
	end
	song.progress += 1
	local length = #song.sequence
	if song.progress < length then
		SimCore.emit(sim, { type = "eventNote", id = event.id, what = "good", crystal = id, progress = song.progress })
		return true
	end
	-- La manche est réussie.
	local value = math.floor(Economy.creatureValue(sim.data) * settings.Value * length + 0.5)
	sim.data.coins += value
	event.coins += value
	event.caught += length
	SimCore.emit(sim, { type = "eventNote", id = event.id, what = "round", crystal = id, value = value, round = song.round })
	if song.round >= settings.Rounds then
		happeningOver(sim)
		return true
	end
	song.round += 1
	table.insert(song.sequence, sim.eventRandom:NextInteger(1, settings.Count))
	listenAgain(sim)
	return true
end

-- Le joueur (ou un ami) appuie sur un objet du happening : une feuille est prise aussitôt, une
-- géode ou la croix d'un trésor demandent plusieurs coups.
function PlanetEvents.touch(sim: Sim, id: number, toucherUp: Vector3?, by: string?): boolean
	local event = sim.event
	if not event or event.kind ~= "happening" or not toucherUp then
		return false
	end
	local piece = event.pieces[id]
	local planet, surface = shown(sim)
	if not piece or piece.hidden or planet ~= event.planet then
		return false
	end
	local settings = HAPPENINGS[event.name]
	if
		event.name == "rings"
		or event.name == "train"
		or surface:distance(piece.up, toucherUp) > settings.TapReach
	then
		return false -- anneaux et jouets du train se prennent en passant, pas à distance
	end
	if event.name == "crystals" then
		return playCrystal(sim, id)
	end
	local who = by or "player"
	if event.name == "eruption" or event.name == "pinata" then
		-- Pas en plein vol, ni en étant assommé.
		if piece.age < settings.Fall - 1e-6 or (who == "player" and event.age < event.stunnedUntil) then
			return false
		end
	end
	if piece.hp > 1 then
		local last = event.strikes[who]
		if last and event.age - last < EventConfig.Boss.TapGap - 1e-6 then
			return false
		end
		event.strikes[who] = event.age
		piece.hp -= 1
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = piece.up, hp = piece.hp })
		return true
	end
	take(sim, id, who)
	return true
end

-- Le boss vise le joueur : sa zone rouge (voir BossShapes), puis le coup. Resté dedans, le joueur
-- est assommé et le boss reprend de la vie.
local function stepAttack(sim: Sim, dt: number, playerUp: Vector3)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Boss
	local _, surface = shown(sim)
	local slam = event.slam
	if slam then
		slam.left -= dt
		if slam.left > 0 then
			return
		end
		event.slam = nil
		event.attackWait = between(sim, settings.AttackMin, settings.AttackMax)
		local forward, reach = slam.forward :: Vector3, slam.reach :: number
		local x, z = BossShapes.toLocal(surface.radius, slam.up, forward, playerUp)
		local hit = BossShapes.contains(BossShapes.parts(event.name, reach), x, z)
		if hit then
			event.stunnedUntil = event.age + settings.Stun
			event.hp = math.min(event.health, event.hp + settings.Heal)
		end
		SimCore.emit(sim, {
			type = "bossSlam",
			id = event.id,
			up = slam.up,
			forward = forward,
			reach = reach,
			hit = hit,
			hp = event.hp,
		})
		return
	end
	event.attackWait -= dt
	local up = event.up
	if event.attackWait <= 0 and up and surface:distance(up, playerUp) <= settings.AttackRange then
		local anchor, forward, reach = BossShapes.aim(event.name, up, playerUp, surface.radius)
		event.slam = { up = anchor, forward = forward, reach = reach, left = settings.AttackWarn }
		SimCore.emit(sim, {
			type = "bossAim",
			id = event.id,
			up = anchor,
			forward = forward,
			reach = reach,
			left = settings.AttackWarn,
		})
	end
end

local function stepBoss(sim: Sim, dt: number, playerUp: Vector3)
	local event = sim.event :: PlanetEvent
	local rate = 0
	for _, key in sim.data.active do
		rate += Economy.animalRate(key) * EventConfig.Boss.AnimalDamage
	end
	event.animalDamage += math.min(rate, EventConfig.Boss.AnimalCap) * dt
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
		stepAttack(sim, dt, playerUp)
	end
end

local function stepWind(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Wind
	for id, leaf in event.pieces do
		leaf.age += dt
		if leaf.age >= settings.Fall + settings.Rest then
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		end
	end
	if not playerUp then
		return
	end
	local _, surface = shown(sim)
	-- En marchant dessous, quand elle est assez basse.
	for id, leaf in event.pieces do
		if
			leaf.age >= settings.Fall * settings.LowShare
			and surface:distance(leaf.up, playerUp) <= settings.TouchReach
		then
			take(sim, id, "player")
		end
	end
	event.spawnTimer += dt
	if event.spawnTimer >= settings.Every and event.nextPiece <= settings.Total then
		event.spawnTimer = 0
		local id = event.nextPiece
		event.nextPiece += 1
		local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance)
		event.pieces[id] = { up = up, age = 0, hp = 1 }
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
	end
end

-- Les géodes sortent de terre autour du joueur et y restent jusqu'à la fin.
local function stepGeodes(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Geodes
	if not playerUp or event.nextPiece > settings.Total then
		return
	end
	event.spawnTimer += dt
	if event.spawnTimer < settings.Every then
		return
	end
	event.spawnTimer = 0
	local id = event.nextPiece
	event.nextPiece += 1
	local others = {}
	for _, geode in event.pieces do
		table.insert(others, { up = geode.up, room = settings.Room })
	end
	local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance, true, others)
	event.pieces[id] = { up = up, age = 0, hp = settings.Hits }
	SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = settings.Hits })
end

-- Un trésor à la fois, caché : une flèche montre le chemin et « chaud ou froid » la distance,
-- jusqu'à passer tout près ; la croix apparaît alors et il n'y a plus qu'à creuser.
local function stepTreasure(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Treasure
	if not playerUp then
		return
	end
	local id, treasure = next(event.pieces)
	if not id then
		if event.nextPiece > settings.Total then
			return
		end
		id = event.nextPiece
		event.nextPiece += 1
		treasure = {
			up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance, true),
			age = 0,
			hp = settings.Hits,
			hidden = true,
		}
		event.pieces[id :: number] = treasure :: any
		event.heat = 1
		event.clue = (treasure :: any).up
		SimCore.emit(sim, { type = "eventHeat", id = event.id, heat = 1, clue = event.clue })
	end
	local piece = treasure :: any
	if not piece.hidden then
		return
	end
	local _, surface = shown(sim)
	local distance = surface:distance(piece.up, playerUp)
	if distance <= settings.FindReach then
		piece.hidden = false
		event.clue = nil
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = piece.up, hp = piece.hp })
		return
	end
	local heat = 1
	for step, near in settings.Warm do
		if distance <= near then
			heat = step + 1
		end
	end
	if heat ~= event.heat then
		event.heat = heat
		SimCore.emit(sim, { type = "eventHeat", id = event.id, heat = heat })
	end
end

-- La marée : la mer se retire et laisse des coquillages, puis la vague suivante emporte ceux qui
-- restent.
local function stepTide(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Tide
	if not playerUp then
		return
	end
	local _, surface = shown(sim)
	for id, shell in event.pieces do
		shell.age += dt
		if surface:distance(shell.up, playerUp) <= settings.TouchReach then
			take(sim, id, "player")
		end
	end
	event.spawnTimer -= dt
	-- Tout est ramassé : la vague suivante n'attend pas.
	if not event.high and next(event.pieces) == nil then
		event.spawnTimer = math.min(event.spawnTimer, 1)
	end
	if event.spawnTimer > 0 then
		return
	end
	if event.high then
		event.high = false
		event.spawnTimer = settings.Low
		SimCore.emit(sim, { type = "eventTide", id = event.id, high = false })
		local others = {}
		for _ = 1, settings.PerWave do
			if event.nextPiece > settings.Total then
				break
			end
			local id = event.nextPiece
			event.nextPiece += 1
			local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance, true, others)
			table.insert(others, { up = up, room = settings.Room })
			event.pieces[id] = { up = up, age = 0, hp = 1 }
			SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
		end
	else
		event.high = true
		event.spawnTimer = settings.High
		SimCore.emit(sim, { type = "eventTide", id = event.id, high = true })
		for id in event.pieces do
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		end
	end
end

-- L'éruption : des pépites tombent autour du joueur, et des rochers sur lui. Les annonces du rond
-- rouge sont les mêmes que pour un boss.
local function stepEruption(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Eruption
	local _, surface = shown(sim)
	for id, ember in event.pieces do
		ember.age += dt
		if ember.age >= settings.Fall + settings.Rest then
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		end
	end
	local slam = event.slam
	if slam then
		slam.left -= dt
		if slam.left <= 0 then
			event.slam = nil
			local hit = playerUp ~= nil and surface:distance(slam.up, playerUp) <= settings.RockRadius
			if hit then
				event.stunnedUntil = event.age + settings.Stun
			end
			SimCore.emit(sim, { type = "bossSlam", id = event.id, up = slam.up, hit = hit, hp = 0 })
		end
	end
	if not playerUp then
		return
	end
	if event.age >= event.stunnedUntil then
		for id, ember in event.pieces do
			if ember.age >= settings.Fall - 1e-6 and surface:distance(ember.up, playerUp) <= settings.TouchReach then
				take(sim, id, "player")
			end
		end
	end
	if event.nextPiece > settings.Total then
		return
	end
	event.spawnTimer += dt
	if event.spawnTimer >= settings.Every then
		event.spawnTimer = 0
		local id = event.nextPiece
		event.nextPiece += 1
		local volcano = { { up = event.up :: Vector3, room = settings.VolcanoRoom } }
		local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance, false, volcano)
		event.pieces[id] = { up = up, age = 0, hp = 1 }
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
	end
	event.attackWait -= dt
	if event.attackWait <= 0 and not event.slam then
		event.attackWait = settings.RockEvery
		event.slam = { up = playerUp, left = settings.RockWarn }
		SimCore.emit(sim, { type = "bossAim", id = event.id, up = playerUp, left = settings.RockWarn })
	end
end

-- La piñata ne lâche ses bonbons que sous les coups (voir `hit`) ; ici ils volent, se ramassent
-- en marchant dessus puis disparaissent.
local function stepPinata(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Pinata
	local _, surface = shown(sim)
	for id, candy in event.pieces do
		candy.age += dt
		if candy.age >= settings.Fall + settings.Rest then
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		elseif
			playerUp
			and candy.age >= settings.Fall - 1e-6
			and surface:distance(candy.up, playerUp) <= settings.TouchReach
		then
			take(sim, id, "player")
		end
	end
end

-- Les champignons sortent autour du joueur ; marcher sur l'un prend son étoile (le client fait
-- rebondir).
local function stepTrampolines(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Trampolines
	local _, surface = shown(sim)
	for id, mushroom in event.pieces do
		mushroom.age += dt
		if mushroom.age >= settings.Rest then
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		elseif
			playerUp
			and mushroom.age >= settings.Grow - 1e-6
			and surface:distance(mushroom.up, playerUp) <= settings.TouchReach
		then
			take(sim, id, "player")
		end
	end
	if not playerUp or event.nextPiece > settings.Total then
		return
	end
	event.spawnTimer += dt
	if event.spawnTimer < settings.Every and next(event.pieces) ~= nil then
		return
	end
	event.spawnTimer = 0
	local id = event.nextPiece
	event.nextPiece += 1
	local others = {}
	for _, mushroom in event.pieces do
		table.insert(others, { up = mushroom.up, room = settings.Room })
	end
	local up = spot(sim, playerUp, settings.MinDistance, settings.MaxDistance, true, others)
	event.pieces[id] = { up = up, age = 0, hp = 1 }
	SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
end

-- Les cristaux sortent en cercle, puis jouent la mélodie note après note ; ensuite c'est au joueur.
local function stepCrystals(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Crystals
	if not playerUp then
		return
	end
	local song = event.song
	if not song then
		local _, surface = shown(sim)
		local center = event.up :: Vector3
		local forward = SphereMath.tangentUnit(playerUp - center, center)
		for index = 1, settings.Count do
			local angle = (index - 1) / settings.Count * 2 * math.pi
			local up = BossShapes.toWorld(
				surface.radius,
				center,
				forward,
				math.sin(angle) * settings.Radius,
				math.cos(angle) * settings.Radius
			)
			event.pieces[index] = { up = up, age = 0, hp = 1 }
			SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = index, up = up, hp = 1 })
		end
		event.nextPiece = settings.Count + 1
		local sequence = {}
		for _ = 1, settings.FirstLength do
			table.insert(sequence, sim.eventRandom:NextInteger(1, settings.Count))
		end
		event.song = { phase = "listen", sequence = sequence, progress = 0, round = 1, wait = settings.Pause, shown = 0 }
		listenAgain(sim)
		return
	end
	for _, crystal in event.pieces do
		crystal.age += dt
	end
	if song.phase ~= "listen" then
		return
	end
	song.wait -= dt
	if song.wait > 0 then
		return
	end
	if song.shown < #song.sequence then
		song.shown += 1
		song.wait = if song.shown == #song.sequence then settings.Tail else settings.NoteEvery
		SimCore.emit(sim, { type = "eventNote", id = event.id, what = "show", crystal = song.sequence[song.shown] })
	else
		song.phase = "play"
		song.progress = 0
		SimCore.emit(sim, { type = "eventNote", id = event.id, what = "play", length = #song.sequence, round = song.round })
	end
end

-- La course d'anneaux : l'anneau en cours est le plus ancien ; le suivant attend en transparence.
-- Un anneau se prend en passant tout près ; on ne saute pas l'ordre.
local function stepRings(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Rings
	if not playerUp then
		return
	end
	local _, surface = shown(sim)
	local current: number? = nil
	for id, ring in event.pieces do
		ring.age += dt
		if not current or id < current then
			current = id
		end
	end
	if current and surface:distance(event.pieces[current].up, playerUp) <= settings.TouchReach then
		take(sim, current, "player")
	end
	-- Toujours deux anneaux posés : l'actuel et le suivant.
	local count = 0
	for _ in event.pieces do
		count += 1
	end
	while count < 2 and event.nextPiece <= settings.Total do
		local id = event.nextPiece
		event.nextPiece += 1
		local up = spot(sim, event.last or playerUp, settings.MinDistance, settings.MaxDistance, true)
		event.last = up
		event.pieces[id] = { up = up, age = 0, hp = 1 }
		SimCore.emit(sim, { type = "eventPiece", id = event.id, piece = id, up = up, hp = 1 })
		count += 1
	end
end

-- Le train jouet : les wagons roulent sur le rail et lancent chacun leur tour un jouet, qui
-- retombe un peu plus loin ; on le ramasse en courant dessus, avant qu'il disparaisse.
local function stepTrain(sim: Sim, dt: number, playerUp: Vector3?)
	local event = sim.event :: PlanetEvent
	local settings = EventConfig.Train
	local _, surface = shown(sim)
	local center = event.up :: Vector3
	event.run += dt
	for id, toy in event.pieces do
		toy.age += dt
		if toy.age >= settings.Fall + settings.Rest then
			event.pieces[id] = nil
			SimCore.emit(sim, { type = "eventGone", piece = id, caught = false })
		elseif
			playerUp
			and toy.age >= settings.Fall - 1e-6
			and surface:distance(toy.up, playerUp) <= settings.TouchReach
		then
			take(sim, id, "player")
		end
	end
	if event.nextPiece > settings.Total then
		return
	end
	event.spawnTimer += dt
	if event.spawnTimer >= settings.Every then
		event.spawnTimer = 0
		local id = event.nextPiece
		event.nextPiece += 1
		-- Les wagons à tour de rôle (la locomotive, le n° 1, n'en lance pas).
		local wagon = 2 + (id - 1) % (settings.Wagons - 1)
		local from = TrainTrack.place(surface.radius, center, TrainTrack.angle(event.run, wagon))
		local up = spot(sim, from, settings.MinThrow, settings.MaxThrow, true)
		event.pieces[id] = { up = up, age = 0, hp = 1, wagon = wagon }
		SimCore.emit(sim, {
			type = "eventPiece",
			id = event.id,
			piece = id,
			up = up,
			hp = 1,
			wagon = wagon,
			run = event.run,
		})
	end
end

local STEPS: { [string]: (Sim, number, Vector3?) -> () } = {
	wind = stepWind,
	geodes = stepGeodes,
	treasure = stepTreasure,
	tide = stepTide,
	eruption = stepEruption,
	pinata = stepPinata,
	trampolines = stepTrampolines,
	crystals = stepCrystals,
	rings = stepRings,
	train = stepTrain,
}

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
		PlanetEvents.start(sim, if sim.eventKind == "happening" then "boss" else "happening", planet)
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
			event.left = HAPPENINGS[event.name].Duration
			if event.name == "eruption" then
				local settings = EventConfig.Eruption
				event.up = spot(sim, here, settings.VolcanoMin, settings.VolcanoMax, true)
			elseif event.name == "pinata" then
				local settings = EventConfig.Pinata
				event.up = spot(sim, here, settings.MinDistance, settings.MaxDistance, true)
			elseif event.name == "crystals" then
				local settings = EventConfig.Crystals
				event.up = spot(sim, here, settings.MinDistance, settings.MaxDistance, true)
			elseif event.name == "train" then
				local settings = EventConfig.Train
				event.up = spot(sim, here, settings.MinDistance, settings.MaxDistance, true)
			end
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
			happeningOver(sim)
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
		STEPS[event.name](sim, dt, here)
		-- Tous les objets sont passés : fini sans attendre.
		if sim.event == event and event.nextPiece > HAPPENINGS[event.name].Total and next(event.pieces) == nil then
			happeningOver(sim)
		end
	end
end

return PlanetEvents
