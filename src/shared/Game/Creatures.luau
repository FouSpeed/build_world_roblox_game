--!strict
-- Les créatures à attraper (phase 7) : elles se promènent sur les cases posées de la planète
-- en cours, et chacune attrapée rapporte des pièces. Le joueur les attrape en passant tout près
-- ou en appuyant dessus ; les animaux ramasseurs en attrapent aussi. Le serveur décide de tout.

local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local StoreConfig = require(script.Parent.Parent.Config.StoreConfig)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)
local Store = require(script.Parent.Store)

type Sim = SimCore.Sim
type Creature = SimCore.Creature

local Creatures = {}

-- Nombre de créatures que porte le sol posé, sans les améliorations : proportionnel à la part
-- de la planète complétée.
local function groundCount(sim: Sim): number
	local total = sim.surface.totalCount
	local full = math.min(CreatureConfig.MaxCount, total / CreatureConfig.TilesPerCreature)
	local count = math.round(full * sim.surface.placedCount / math.max(total, 1))
	return math.clamp(count, CreatureConfig.MinCount, CreatureConfig.MaxCount)
end

-- Nombre de créatures à la fois sur la planète en cours.
function Creatures.target(sim: Sim): number
	return groundCount(sim) + Economy.extraCreatures(sim.data)
end

-- Secondes entre deux apparitions : plus il y en a à la fois (part complétée, « +1 créature »),
-- plus elles reviennent vite.
function Creatures.spawnDelay(sim: Sim): number
	return Economy.spawnDelay(sim.data) * CreatureConfig.RespawnCount / Creatures.target(sim)
end

-- Les sortes de créatures de la planète en cours, de la plus courante à la plus rare.
function Creatures.species(planet: number): { string }
	local kind = PlanetCatalog.get(planet)
	local main = if kind then kind.Creature else CreatureConfig.Generated
	return CreatureConfig.Species[main] or { main }
end

-- Vitesse d'une créature, en studs par seconde : les grosses vont moins vite.
function Creatures.speed(creature: Creature): number
	return CreatureConfig.Speed * (CreatureConfig.SpeciesSpeed[creature.species] or 1) / math.sqrt(creature.size)
end

-- Numéro de la semaine des records (elles commencent le lundi à 0 h UTC).
function Creatures.week(time: number): number
	return (time - 4 * 86400) // (7 * 86400) -- le 1er janvier 1970 était un jeudi
end

-- Où se trouve une créature en ce moment.
function Creatures.position(creature: Creature): Vector3
	if creature.duration <= 0 or creature.elapsed >= creature.duration then
		return creature.to
	end
	return creature.from:Lerp(creature.to, creature.elapsed / creature.duration).Unit
end

-- Ce que le client sait d'une créature : où elle va, et dans combien de temps elle s'enfuit.
local function describe(creature: Creature): { [string]: any }
	return {
		id = creature.id,
		variant = creature.variant,
		species = creature.species,
		size = creature.size,
		from = Creatures.position(creature),
		to = creature.to,
		duration = math.max(0, creature.duration - creature.elapsed),
		life = creature.life,
		starter = creature.starter,
	}
end

local function announce(sim: Sim, creature: Creature)
	local event = describe(creature)
	event.type = "creature"
	event.from = creature.from -- un nouveau trajet part de son début
	SimCore.emit(sim, event)
end

local function isRare(variant: string): boolean
	return CreatureConfig.Flee[variant] ~= nil -- dorée ou arc-en-ciel
end

local function rollVariant(sim: Sim): string
	-- Pluie dorée achetée sur le serveur : toutes dorées, quelques-unes arc-en-ciel.
	if sim.goldRain then
		return if sim.random:NextNumber() < StoreConfig.GoldRain.RainbowChance then "rainbow" else "golden"
	end
	-- Trop longtemps sans dorée : la prochaine l'est (sauf s'il y en a déjà une à attraper).
	if sim.data.creatureLuck >= CreatureConfig.GoldenPity then
		local waiting = false
		for _, creature in sim.creatures do
			waiting = waiting or isRare(creature.variant)
		end
		if not waiting then
			return "golden"
		end
	end
	-- Chaque variante a sa part du tirage, sans empiéter sur les autres.
	local roll = sim.random:NextNumber()
	local factor = Economy.rareFactor(sim.data) -- amélioration « créatures rares »
	for index = #CreatureConfig.Variants, 1, -1 do
		local entry = CreatureConfig.Variants[index]
		roll -= entry.Chance * factor
		if roll < 0 then
			return entry.Key
		end
	end
	return "normal"
end

-- Une taille au hasard : ×exp(N(0, Spread)), sans limite (voir CreatureConfig.Size).
local function drawSize(sim: Sim): number
	local u = 1 - sim.random:NextNumber() -- jamais 0
	local normal = math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * sim.random:NextNumber())
	return math.exp(CreatureConfig.Size.Spread * normal)
end

-- Avec le pass « grosses créatures », plusieurs tirages : la plus grosse est gardée.
local function rollSize(sim: Sim): number
	local size = drawSize(sim)
	for _ = 2, Store.sizeRolls(sim.data) do
		size = math.max(size, drawSize(sim))
	end
	return size
end

-- Une sorte de la planète en cours, la première plus souvent que les autres.
local function rollSpecies(sim: Sim): string
	local list = Creatures.species(sim.data.planet)
	local total = 0
	for index in list do
		total += CreatureConfig.Weights[index] or 1
	end
	local roll = sim.random:NextNumber() * total
	for index, species in list do
		roll -= CreatureConfig.Weights[index] or 1
		if roll < 0 then
			return species
		end
	end
	return list[1]
end

-- Parmi quelques cases posées tirées au hasard, celle qui est la plus loin de toute créature :
-- elles se répartissent sur la planète au lieu de s'entasser.
local function spreadTile(sim: Sim): number
	local tiles = sim.data.tiles
	local best, bestDot = tiles[sim.random:NextInteger(1, #tiles)], math.huge
	if sim.creatureCount == 0 then
		return best
	end
	for _ = 1, CreatureConfig.SpawnCandidates do
		local tile = tiles[sim.random:NextInteger(1, #tiles)]
		local center = SimCore.tileCenter(sim, tile)
		local closest = -2 -- le cosinus de l'angle avec la créature la plus proche
		for _, creature in sim.creatures do
			closest = math.max(closest, Creatures.position(creature):Dot(center))
		end
		if closest < bestDot then
			best, bestDot = tile, closest
		end
	end
	return best
end

-- Une nouvelle créature sur la case `tile` (sinon sur une case loin des autres). `variant` :
-- imposée (sinon tirée au sort), comme `size`. Une rare qui apparaît est annoncée au joueur (sauf
-- la dorée du tutoriel, qui a sa consigne, et pendant `quiet`, au retour sur la planète).
local function spawn(
	sim: Sim,
	tile: number?,
	starter: boolean?,
	variant: string?,
	quiet: boolean?,
	size: number?
): Creature?
	local tiles = sim.data.tiles
	if #tiles == 0 then
		return nil
	end
	local chosen = tile or spreadTile(sim)
	local center = SimCore.tileCenter(sim, chosen)
	local jitter = Vector3.new(sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1))
	local up = (center + jitter * (1.5 / sim.surface.radius)).Unit
	local chosenVariant = variant or (if starter then "golden" else rollVariant(sim))
	local creature: Creature = {
		id = sim.nextCreatureId,
		variant = chosenVariant,
		species = if starter then Creatures.species(sim.data.planet)[1] else rollSpecies(sim),
		size = size or (if starter then 1 else rollSize(sim)),
		from = up,
		to = up,
		duration = 0,
		elapsed = 0,
		pause = sim.random:NextNumber(CreatureConfig.PauseMin, CreatureConfig.PauseMax),
		life = if starter then CreatureConfig.Starter.Life else CreatureConfig.Flee[chosenVariant],
		starter = if starter then true else nil,
	}
	sim.nextCreatureId += 1
	sim.creatures[creature.id] = creature
	sim.creatureCount += 1
	announce(sim, creature)
	if isRare(chosenVariant) and not starter and not quiet and not sim.visit then
		SimCore.notice(sim, `creature.appeared.{chosenVariant}`, { creature = creature.species })
	end
	return creature
end

-- La case posée la plus proche du milieu de [MinDistance, MaxDistance] studs du joueur :
-- assez loin pour qu'il la voie venir, assez près pour l'attraper à temps.
local function starterTile(sim: Sim, playerUp: Vector3): number?
	local settings = CreatureConfig.Starter
	local ideal = (settings.MinDistance + settings.MaxDistance) / 2
	local best, bestGap = nil :: number?, math.huge
	for _, tile in sim.data.tiles do
		local distance = sim.surface:distance(SimCore.tileCenter(sim, tile), playerUp)
		local gap = math.abs(distance - ideal)
		if distance <= CreatureConfig.TouchReach + 1 then
			gap += 1000 -- trop près : attrapée sans la voir
		end
		if gap < bestGap then
			best, bestGap = tile, gap
		end
	end
	return best
end

-- La dorée garantie de la première partie, sur la Terre, tant qu'elle n'est pas attrapée.
local function stepStarter(sim: Sim, dt: number, playerUp: Vector3?)
	local data = sim.data
	if data.starterGolden or sim.starterId or data.planet ~= 1 then
		return
	end
	sim.starterWait = math.max(0, sim.starterWait - dt)
	if not playerUp or sim.visit or sim.starterWait > 0 or data.playTime < CreatureConfig.Starter.Delay then
		return
	end
	local tile = starterTile(sim, playerUp)
	local creature = tile and spawn(sim, tile, true)
	if creature then
		sim.starterId = creature.id
	end
end

-- Aide de test (Studio) : une créature de la variante (et de la taille) voulue, à quelques pas
-- du joueur.
function Creatures.spawnNear(sim: Sim, playerUp: Vector3, variant: string, size: number?): boolean
	if variant ~= "normal" and Economy.variantMultiplier(variant) == 1 then
		return false
	end
	local tile = starterTile(sim, playerUp)
	return tile ~= nil and spawn(sim, tile, false, variant, nil, size) ~= nil
end

-- La créature rare s'envole sans rien rapporter.
local function flee(sim: Sim, creature: Creature)
	sim.creatures[creature.id] = nil
	sim.creatureCount -= 1
	if creature.starter then
		sim.starterId = nil
		sim.starterWait = CreatureConfig.Starter.Retry
	end
	SimCore.emit(sim, { type = "creatureGone", id = creature.id, by = "flee", value = 0, variant = creature.variant })
end

-- Un petit trajet vers une case posée voisine ; reste sur place si elle est dans le vide.
local function wander(sim: Sim, creature: Creature)
	local here = creature.to
	local side = here:Cross(Vector3.new(sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1)))
	creature.pause = sim.random:NextNumber(CreatureConfig.PauseMin, CreatureConfig.PauseMax)
	if side.Magnitude < 1e-4 then
		return
	end
	local distance = sim.random:NextNumber(2, CreatureConfig.Hop)
	local target = (here + side.Unit * (distance / sim.surface.radius)).Unit
	if not sim.surface.placed[sim.surface:tileAt(target)] then
		return
	end
	creature.from = here
	creature.to = target
	creature.elapsed = 0
	creature.duration = distance / Creatures.speed(creature)
	announce(sim, creature)
end

-- Le client apprend la créature recherchée (nil : aucune pour l'instant).
local function emitWanted(sim: Sim)
	SimCore.emit(sim, { type = "wanted", wanted = sim.wanted })
end

-- Une nouvelle créature recherchée, parmi les sortes de la planète : les plus rares en
-- demandent moins.
local function newWanted(sim: Sim)
	local list = Creatures.species(sim.data.planet)
	local rank = sim.random:NextInteger(1, #list)
	local goals = CreatureConfig.Wanted.Goals
	sim.wanted = { species = list[rank], count = 0, goal = goals[rank] or goals[#goals] }
	emitWanted(sim)
end

-- Une capture de plus pour la créature recherchée ; la récompense quand il y en a assez.
local function progressWanted(sim: Sim, species: string)
	local wanted = sim.wanted
	if not wanted or wanted.species ~= species then
		return
	end
	wanted.count += 1
	if wanted.count >= wanted.goal then
		local reward = Economy.creatureValue(sim.data) * CreatureConfig.Wanted.Reward
		sim.data.coins += reward
		SimCore.notice(sim, "creature.wantedDone", { creature = species, coins = reward })
		SimCore.emit(sim, { type = "wantedDone" })
		sim.wanted = nil
		sim.wantedWait = CreatureConfig.Wanted.Pause
	end
	emitWanted(sim)
end

-- La créature attrapée : ses pièces au joueur. `by` : "player", "animal" ou "friend" (un
-- visiteur qui aide) ; `toward` : où elle s'envole. Le joueur seul fait monter les combos,
-- bat ses records et avance la créature recherchée. `helper` : pour une aide, qui a aidé et
-- ce qu'il reçoit (montré sur son écran).
local function caught(sim: Sim, creature: Creature, by: string, toward: Vector3?, helper: { [string]: any }?)
	local data = sim.data
	local value = Economy.creatureValue(data, creature.variant, creature.size)
	local combo: number? = nil
	if by == "player" then
		sim.combo = if sim.comboTimer > 0 then sim.combo + 1 else 1
		sim.comboTimer = CreatureConfig.Combo.Window
		local steps = math.min(sim.combo - 1, CreatureConfig.Combo.Max)
		value = math.floor(value * (1 + steps * CreatureConfig.Combo.Step) + 0.5)
		combo = sim.combo
	end
	data.coins += value
	sim.creatures[creature.id] = nil
	sim.creatureCount -= 1
	if creature.starter then
		sim.starterId = nil
		data.starterGolden = true -- gardée dans la sauvegarde : plus jamais d'autre
	end
	-- Pour le carnet de collection, et la dorée garantie.
	local catches = data.creatureCatches
	catches[creature.species] = (catches[creature.species] or 0) + 1
	if creature.variant ~= "normal" then
		local key = `{creature.species}/{creature.variant}`
		catches[key] = (catches[key] or 0) + 1
	end
	data.creatureLuck = if isRare(creature.variant) then 0 else data.creatureLuck + 1
	-- Les plus grosses que le joueur a attrapées lui-même : de tous les temps, et de la semaine
	-- (pour les statues de l'île). Un nouveau record assez gros est annoncé.
	if by == "player" then
		local species, size = creature.species, creature.size
		local best = data.creatureBiggest[species] or 0
		if size > best then
			data.creatureBiggest[species] = size
			if size >= CreatureConfig.Size.Notable then
				SimCore.notice(sim, "creature.record", { creature = species, size = size })
			end
		end
		local week = Creatures.week(os.time())
		if data.weekBiggest.week ~= week then
			data.weekBiggest = { week = week, sizes = {} }
		end
		data.weekBiggest.sizes[species] = math.max(data.weekBiggest.sizes[species] or 0, size)
	end
	SimCore.emit(sim, {
		type = "creatureGone",
		id = creature.id,
		by = by,
		value = value,
		variant = creature.variant,
		species = creature.species,
		size = creature.size,
		combo = combo,
		toward = toward,
		helper = helper and helper.id,
		reward = helper and helper.reward,
	})
	if by == "player" then
		progressWanted(sim, creature.species)
	end
end

-- Remet la planète à neuf : de nouvelles créatures, toutes là tout de suite.
function Creatures.reset(sim: Sim)
	sim.creatures = {}
	sim.creatureCount = 0
	sim.nextCreatureId = sim.nextCreatureId or 1
	sim.spawnTimer = 0
	sim.catchTimers = {}
	sim.starterId = nil
	sim.starterWait = 0
	sim.combo = 0
	sim.comboTimer = 0
	sim.wanted = nil
	sim.wantedWait = CreatureConfig.Wanted.Pause / 4 -- vite une première sur la nouvelle planète
	for _ = 1, Creatures.target(sim) do
		spawn(sim, nil, nil, nil, true)
	end
end

-- La créature recherchée en ce moment (pour l'image complète envoyée au client).
function Creatures.wanted(sim: Sim): { species: string, count: number, goal: number }?
	return sim.wanted
end

-- La créature la plus proche de `up`, à moins de `radius` studs.
local function nearest(sim: Sim, up: Vector3, radius: number): Creature?
	local best: Creature? = nil
	local bestDot = math.cos(math.min(radius / sim.surface.radius, math.pi)) - 1e-9
	for _, creature in sim.creatures do
		local dot = Creatures.position(creature):Dot(up)
		if dot >= bestDot then
			best, bestDot = creature, dot
		end
	end
	return best
end

function Creatures.step(sim: Sim, dt: number, playerUp: Vector3?)
	-- Les rares s'enfuient au bout de leur temps.
	for _, creature in sim.creatures do
		local life = creature.life
		if life then
			creature.life = life - dt
			if life - dt <= 0 then
				flee(sim, creature)
			end
		end
	end
	stepStarter(sim, dt, playerUp)

	-- Le combo retombe si le joueur tarde.
	if sim.comboTimer > 0 then
		sim.comboTimer = math.max(0, sim.comboTimer - dt)
		if sim.comboTimer == 0 then
			sim.combo = 0
		end
	end

	-- Une nouvelle créature recherchée, dès le premier décollage (la Terre reste simple pour
	-- apprendre).
	if not sim.wanted and sim.data.bestPlanet >= 2 and playerUp and not sim.visit then
		sim.wantedWait -= dt
		if sim.wantedWait <= 0 then
			newWanted(sim)
		end
	end

	-- Promenade
	for _, creature in sim.creatures do
		if creature.elapsed < creature.duration then
			creature.elapsed = math.min(creature.duration, creature.elapsed + dt)
		else
			creature.pause -= dt
			if creature.pause <= 0 then
				wander(sim, creature)
			end
		end
	end

	-- Le joueur, sur la planète en cours, attrape celles qu'il frôle.
	if playerUp and not sim.visit then
		while true do
			local creature = nearest(sim, playerUp, CreatureConfig.TouchReach)
			if not creature then
				break
			end
			caught(sim, creature, "player", playerUp)
		end
	end

	-- Les ramasseurs au travail sur la planète en cours attrapent aussi.
	local speed = Economy.speed(sim.data) * Economy.pickupFactor(sim.data)
	for index, worker in sim.workers do
		if worker.role == "collector" then
			local slot = tostring(index)
			local timer = (sim.catchTimers[slot] or 0) + dt * speed * Economy.animalRate(worker.key) * CreatureConfig.AnimalCatch
			if timer >= 1 then
				local creature = nearest(sim, worker.up, CreatureConfig.AnimalReach)
				if creature then
					caught(sim, creature, "animal", worker.up)
					timer -= 1
				else
					timer = 1
				end
			end
			sim.catchTimers[slot] = timer
		end
	end

	-- Réapparition, à un rythme qui suit le nombre de cases posées.
	local target = Creatures.target(sim)
	if sim.creatureCount < target then
		sim.spawnTimer += dt
		local delay = Creatures.spawnDelay(sim)
		while sim.spawnTimer >= delay and sim.creatureCount < target do
			sim.spawnTimer -= delay
			spawn(sim)
		end
	else
		sim.spawnTimer = 0
	end
end

-- Le joueur appuie sur une créature : attrapée si elle est assez près de lui.
function Creatures.catch(sim: Sim, id: number, playerUp: Vector3?): boolean
	local creature = sim.creatures[id]
	if not creature or not playerUp or sim.visit then
		return false
	end
	local reach = CreatureConfig.TapReach + GameConfig.Reach.Tolerance
	if sim.surface:distance(Creatures.position(creature), playerUp) > reach then
		return false
	end
	caught(sim, creature, "player", playerUp)
	return true
end

-- Un visiteur aide le propriétaire de `sim` : il attrape la créature `id` en appuyant dessus,
-- ou, sans `id`, celle qu'il frôle. Elle rapporte ses pièces au propriétaire ; `reward` dit
-- ce que reçoit le visiteur (d'après la créature), montré avec elle. Renvoie ce qu'il gagne
-- (0 : rien d'attrapé).
function Creatures.help(
	sim: Sim,
	helperUp: Vector3?,
	id: number?,
	helperId: number,
	reward: (variant: string, size: number) -> number
): number
	if not helperUp or sim.visit or not sim.creatures then
		return 0
	end
	local creature: Creature? = nil
	if id then
		creature = sim.creatures[id]
		local reach = CreatureConfig.TapReach + GameConfig.Reach.Tolerance
		if creature and sim.surface:distance(Creatures.position(creature), helperUp) > reach then
			creature = nil
		end
	else
		creature = nearest(sim, helperUp, CreatureConfig.TouchReach)
	end
	if not creature or creature.starter then
		return 0
	end
	local gained = reward(creature.variant, creature.size)
	caught(sim, creature, "friend", helperUp, { id = helperId, reward = gained })
	return gained
end

-- Ce que le client doit savoir pour montrer les créatures de la planète en cours.
function Creatures.state(sim: Sim): { { [string]: any } }
	local list = {}
	for _, creature in sim.creatures do
		table.insert(list, describe(creature))
	end
	return list
end

return Creatures
