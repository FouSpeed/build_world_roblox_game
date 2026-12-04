--!strict
-- Le pilote automatique du mode Auto : le personnage marche tout seul, à la vitesse d'un
-- joueur. Il pose ses blocs s'il en a, vide son sac au composteur s'il est plein (ou s'il
-- ne reste plus de feuille au sol), sinon va chercher la feuille ou la créature la plus proche.
-- Le joueur choisit ce qu'il automatise (`Autopilot.Modes`).
-- Module pur : le client lui passe ce qu'il voit ; testable seul.

local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local MovementConfig = require(script.Parent.Parent.Config.MovementConfig)
local SphereMath = require(script.Parent.Parent.Planet.SphereMath)

-- Un arbre, une machine ou le panneau : un cercle que le personnage ne traverse pas.
export type Obstacle = { up: Vector3, radius: number }

-- Un endroit où aller : une feuille, un emplacement vide ou un composteur.
export type Spot = { id: number, up: Vector3 }

-- Ce que le joueur voit de sa planète.
export type World = {
	up: Vector3, -- place du joueur (direction depuis le centre)
	radius: number, -- rayon de la planète
	mode: string?, -- ce qu'il fait (voir Autopilot.Modes) ; nil : tout
	leaves: { [number]: Vector3 }, -- feuilles au sol
	creatures: { [number]: Vector3 }?, -- créatures (attrapées en passant tout près)
	frontier: { Spot }, -- emplacements vides
	composters: { Spot },
	obstacles: { Obstacle }?, -- à contourner
	forbidden: { Obstacle }?, -- à contourner toujours, sans y aller chercher quoi que ce soit (le portail)
	bag: number, -- feuilles dans le sac
	capacity: number,
	blocks: number,
}

export type Target = { key: string, up: Vector3, stop: number }

export type Pilot = {
	key: string?, -- la cible suivie
	best: number, -- sa plus petite distance atteinte
	stuck: number, -- secondes sans s'en rapprocher
	skip: { [string]: number }, -- cibles laissées de côté (bloquées) → secondes restantes
	emptying: boolean, -- il vide son sac : il reste au composteur jusqu'au bout
}

local Autopilot = {
	StuckSeconds = 2, -- sans progrès pendant ce temps : on essaie une autre cible
	SkipSeconds = 8,
	Progress = 0.3, -- studs gagnés pour compter comme un progrès
	Margin = 0.8, -- écart gardé autour des obstacles, en plus du rayon du personnage
	LookAhead = 12, -- distance à laquelle il voit un obstacle sur son chemin
	-- Ce que le joueur peut automatiser, dans l'ordre de la fenêtre de choix.
	Modes = { "blocks", "leaves", "creatures", "all" },
	FreeMode = "creatures", -- gratuit avec le favori et le 👍 ; les autres demandent le pass « auto »
}

-- Ce que fait chaque mode.
local DOES = {
	blocks = { blocks = true },
	leaves = { leaves = true },
	creatures = { creatures = true },
	all = { blocks = true, leaves = true, creatures = true },
}

function Autopilot.isMode(mode: any): boolean
	return type(mode) == "string" and DOES[mode] ~= nil
end

-- Vrai si ce joueur peut lancer ce mode. `liked` : favori et 👍 donnés ; `pass` : le pass
-- « auto », qui ouvre tous les modes.
function Autopilot.allowed(mode: any, liked: boolean, pass: boolean): boolean
	return Autopilot.isMode(mode) and (pass or (liked and mode == Autopilot.FreeMode))
end

function Autopilot.new(): Pilot
	return { key = nil, best = math.huge, stuck = 0, skip = {}, emptying = false }
end

local function distance(world: World, up: Vector3): number
	return world.radius * math.acos(math.clamp(up:Dot(world.up), -1, 1))
end

-- L'écart à garder autour d'un obstacle : son rayon, celui du personnage et une marge.
local function clearance(obstacle: Obstacle): number
	return obstacle.radius + MovementConfig.FootRadius + Autopilot.Margin
end

-- Vrai si cet endroit ne s'atteint qu'en entrant dans une zone interdite (une feuille tombée
-- dans le portail) ; `stop` : la distance d'où il agit (une case se pose de plus loin).
local function isForbidden(world: World, up: Vector3, stop: number): boolean
	for _, zone in world.forbidden or {} do
		if (zone.up - up).Magnitude * world.radius < clearance(zone) - stop then
			return true
		end
	end
	return false
end

local function nearest(
	pilot: Pilot,
	world: World,
	prefix: string,
	spots: { Spot },
	stop: number
): (string?, Vector3?)
	local bestKey, bestUp, bestDot = nil :: string?, nil :: Vector3?, -2
	for _, spot in spots do
		local key = `{prefix}{spot.id}`
		local dot = spot.up:Dot(world.up)
		if dot > bestDot and not pilot.skip[key] and not isForbidden(world, spot.up, stop) then
			bestKey, bestUp, bestDot = key, spot.up, dot
		end
	end
	return bestKey, bestUp
end

-- Où aller maintenant ; nil : rien à faire. Un sac à vider l'est jusqu'au bout, sans repartir
-- chercher une feuille dès la première déposée.
function Autopilot.choose(pilot: Pilot, world: World): Target?
	local does = DOES[world.mode or "all"] or DOES.all
	local composterStop = GameConfig.Reach.Composter * 0.5
	local buildStop = GameConfig.Reach.Build * 0.6
	local leafStop = 1
	local creatureStop = CreatureConfig.TouchReach * 0.5
	if not does.leaves or world.bag <= 0 then
		pilot.emptying = false
	elseif world.bag >= world.capacity then
		pilot.emptying = true
	end
	if pilot.emptying then
		local key, up = nearest(pilot, world, "composter", world.composters, composterStop)
		if key and up then
			return { key = key, up = up, stop = composterStop }
		end
	end
	if does.blocks and world.blocks >= 1 then
		local key, up = nearest(pilot, world, "tile", world.frontier, buildStop)
		if key and up then
			return { key = key, up = up, stop = buildStop }
		end
	end
	local leafKey, leafUp = nil :: string?, nil :: Vector3?
	if does.leaves then
		local leaves: { Spot } = {}
		for id, up in world.leaves do
			table.insert(leaves, { id = id, up = up })
		end
		if world.bag < world.capacity then
			leafKey, leafUp = nearest(pilot, world, "leaf", leaves, leafStop)
		end
		if world.bag > 0 and not leafKey then
			local key, up = nearest(pilot, world, "composter", world.composters, composterStop)
			if key and up then
				pilot.emptying = true
				return { key = key, up = up, stop = composterStop }
			end
		end
	end
	local creatureKey, creatureUp = nil :: string?, nil :: Vector3?
	if does.creatures then
		local creatures: { Spot } = {}
		for id, up in world.creatures or {} do
			table.insert(creatures, { id = id, up = up })
		end
		-- Une créature qui bouge près du portail l'y entraînerait : il la laisse tant qu'elle est
		-- à moins de son arrêt du bord de la zone interdite (elle finit par s'éloigner).
		creatureKey, creatureUp = nearest(pilot, world, "creature", creatures, -creatureStop)
	end
	-- Une feuille et une créature : la plus proche des deux.
	if creatureKey and creatureUp and (not leafUp or creatureUp:Dot(world.up) > leafUp:Dot(world.up)) then
		return { key = creatureKey, up = creatureUp, stop = creatureStop }
	end
	if leafKey and leafUp then
		return { key = leafKey, up = leafUp, stop = leafStop }
	end
	return nil
end

-- La direction vers `target`, déviée pour passer à côté de l'obstacle le plus proche qui
-- barre le chemin (vers le côté où il dépasse le moins).
function Autopilot.steer(world: World, target: Vector3): Vector3
	local up = world.up
	local radius = world.radius
	local here = up * radius
	local toTarget = SphereMath.tangent(target * radius - here, up)
	local length = toTarget.Magnitude
	if length < 1e-4 then
		return Vector3.zero
	end
	local direction = toTarget / length
	local blocking, blockingDistance, blockingClear = nil :: Vector3?, math.huge, 0
	local function consider(obstacle: Obstacle, always: boolean)
		local clear = clearance(obstacle)
		-- La cible est collée à cet obstacle (le composteur, une feuille au pied d'un arbre) :
		-- on va droit dessus, le ramassage ou le dépôt se fait à distance. Jamais pour une zone
		-- interdite.
		if (always or (obstacle.up - target).Magnitude * radius > clear) and obstacle.up:Dot(up) > 0.5 then
			local offset = SphereMath.tangent(obstacle.up * radius - here, up)
			local distance = offset.Magnitude
			local ahead = offset:Dot(direction)
			local side = (offset - direction * ahead).Magnitude
			if
				ahead > 0
				and distance < math.min(length, Autopilot.LookAhead)
				and side < clear
				and distance < blockingDistance
			then
				blocking, blockingDistance, blockingClear = offset, distance, clear
			end
		end
	end
	for _, obstacle in world.obstacles or {} do
		consider(obstacle, false)
	end
	for _, zone in world.forbidden or {} do
		consider(zone, true)
	end
	if not blocking then
		return direction
	end
	-- Vers le bord du cercle à éviter, du côté où l'obstacle laisse le plus de place.
	local angle = SphereMath.signedAngle(direction, blocking, up)
	local spread = math.asin(math.min(1, blockingClear / math.max(blockingDistance, 1e-3)))
	local turn = if angle >= 0 then angle - spread else angle + spread
	return SphereMath.tangentUnit(SphereMath.rotateAround(direction, up, turn), up)
end

-- La direction où marcher (tangente à la planète, longueur 0 ou 1) et la cible choisie.
function Autopilot.step(pilot: Pilot, world: World, dt: number): (Vector3, Target?)
	for key, left in pilot.skip do
		pilot.skip[key] = if left - dt > 0 then left - dt else nil
	end
	local target = Autopilot.choose(pilot, world)
	if not target then
		pilot.key = nil
		return Vector3.zero, nil
	end
	local gap = distance(world, target.up)
	if target.key ~= pilot.key then
		pilot.key, pilot.best, pilot.stuck = target.key, gap, 0
	end
	if gap <= target.stop then
		pilot.best, pilot.stuck = gap, 0
		return Vector3.zero, target
	end
	-- Bloqué contre un bord (un trou entre lui et la cible) : il essaie ailleurs.
	if gap < pilot.best - Autopilot.Progress then
		pilot.best, pilot.stuck = gap, 0
	else
		pilot.stuck += dt
		if pilot.stuck >= Autopilot.StuckSeconds then
			pilot.skip[target.key] = Autopilot.SkipSeconds
			pilot.key = nil
		end
	end
	return Autopilot.steer(world, target.up), target
end

return Autopilot
