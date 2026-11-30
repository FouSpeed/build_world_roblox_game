--!strict
-- Les créatures à attraper (phase 7) : elles se promènent sur les cases posées de la planète
-- en cours, et chacune attrapée rapporte des pièces. Le joueur les attrape en passant tout près
-- ou en appuyant dessus ; les animaux ramasseurs en attrapent aussi. Le serveur décide de tout.

local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)

type Sim = SimCore.Sim
type Creature = SimCore.Creature

local Creatures = {}

-- Nombre de créatures à la fois sur la planète en cours.
function Creatures.target(sim: Sim): number
	local count = math.round(sim.surface.totalCount / CreatureConfig.TilesPerCreature)
	return math.clamp(count, CreatureConfig.MinCount, CreatureConfig.MaxCount) + Economy.extraCreatures(sim.data)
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

local function rollVariant(sim: Sim): string
	local roll = sim.random:NextNumber()
	local factor = Economy.rareFactor(sim.data) -- amélioration « créatures rares »
	for index = #CreatureConfig.Variants, 1, -1 do
		local entry = CreatureConfig.Variants[index]
		if roll < entry.Chance * factor then
			return entry.Key
		end
	end
	return "normal"
end

-- Une nouvelle créature sur la case `tile` (au hasard parmi les cases posées si absente).
local function spawn(sim: Sim, tile: number?, starter: boolean?): Creature?
	local tiles = sim.data.tiles
	if #tiles == 0 then
		return nil
	end
	local chosen = tile or tiles[sim.random:NextInteger(1, #tiles)]
	local center = SimCore.tileCenter(sim, chosen)
	local jitter = Vector3.new(sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1), sim.random:NextNumber(-1, 1))
	local up = (center + jitter * (1.5 / sim.surface.radius)).Unit
	local variant = if starter then "golden" else rollVariant(sim)
	local creature: Creature = {
		id = sim.nextCreatureId,
		variant = variant,
		from = up,
		to = up,
		duration = 0,
		elapsed = 0,
		pause = sim.random:NextNumber(CreatureConfig.PauseMin, CreatureConfig.PauseMax),
		life = if starter then CreatureConfig.Starter.Life else CreatureConfig.Flee[variant],
		starter = if starter then true else nil,
	}
	sim.nextCreatureId += 1
	sim.creatures[creature.id] = creature
	sim.creatureCount += 1
	announce(sim, creature)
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
	creature.duration = distance / CreatureConfig.Speed
	announce(sim, creature)
end

-- La créature attrapée : ses pièces au joueur. `by` : "player" ou "animal" ; `toward` : où
-- elle s'envole (vers le joueur ou l'animal).
local function caught(sim: Sim, creature: Creature, by: string, toward: Vector3?)
	local value = Economy.creatureValue(sim.data, creature.variant)
	sim.data.coins += value
	sim.creatures[creature.id] = nil
	sim.creatureCount -= 1
	if creature.starter then
		sim.starterId = nil
		sim.data.starterGolden = true -- gardée dans la sauvegarde : plus jamais d'autre
	end
	SimCore.emit(sim, {
		type = "creatureGone",
		id = creature.id,
		by = by,
		value = value,
		variant = creature.variant,
		toward = toward,
	})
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
	for _ = 1, Creatures.target(sim) do
		spawn(sim)
	end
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

	-- Réapparition, une à la fois.
	if sim.creatureCount < Creatures.target(sim) then
		sim.spawnTimer += dt
		if sim.spawnTimer >= Economy.spawnDelay(sim.data) then
			sim.spawnTimer = 0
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

-- Ce que le client doit savoir pour montrer les créatures de la planète en cours.
function Creatures.state(sim: Sim): { { [string]: any } }
	local list = {}
	for _, creature in sim.creatures do
		table.insert(list, describe(creature))
	end
	return list
end

return Creatures
