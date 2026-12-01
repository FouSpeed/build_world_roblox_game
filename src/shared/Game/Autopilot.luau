--!strict
-- Le pilote automatique du mode Auto : le personnage marche tout seul, à la vitesse d'un
-- joueur. Il pose ses blocs s'il en a, vide son sac au composteur s'il est plein (ou s'il
-- ne reste plus de feuille au sol), sinon va chercher la feuille la plus proche.
-- Module pur : le client lui passe ce qu'il voit ; testable seul.

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local SphereMath = require(script.Parent.Parent.Planet.SphereMath)

-- Un endroit où aller : une feuille, un emplacement vide ou un composteur.
export type Spot = { id: number, up: Vector3 }

-- Ce que le joueur voit de sa planète.
export type World = {
	up: Vector3, -- place du joueur (direction depuis le centre)
	radius: number, -- rayon de la planète
	leaves: { [number]: Vector3 }, -- feuilles au sol
	frontier: { Spot }, -- emplacements vides
	composters: { Spot },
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
}

local Autopilot = {
	StuckSeconds = 2, -- sans progrès pendant ce temps : on essaie une autre cible
	SkipSeconds = 8,
	Progress = 0.3, -- studs gagnés pour compter comme un progrès
}

function Autopilot.new(): Pilot
	return { key = nil, best = math.huge, stuck = 0, skip = {} }
end

local function distance(world: World, up: Vector3): number
	return world.radius * math.acos(math.clamp(up:Dot(world.up), -1, 1))
end

local function nearest(pilot: Pilot, world: World, prefix: string, spots: { Spot }): (string?, Vector3?)
	local bestKey, bestUp, bestDot = nil :: string?, nil :: Vector3?, -2
	for _, spot in spots do
		local key = `{prefix}{spot.id}`
		local dot = spot.up:Dot(world.up)
		if dot > bestDot and not pilot.skip[key] then
			bestKey, bestUp, bestDot = key, spot.up, dot
		end
	end
	return bestKey, bestUp
end

-- Où aller maintenant ; nil : rien à faire.
function Autopilot.choose(pilot: Pilot, world: World): Target?
	if world.blocks >= 1 then
		local key, up = nearest(pilot, world, "tile", world.frontier)
		if key and up then
			return { key = key, up = up, stop = GameConfig.Reach.Build * 0.6 }
		end
	end
	local leaves: { Spot } = {}
	for id, up in world.leaves do
		table.insert(leaves, { id = id, up = up })
	end
	local leafKey, leafUp = nil :: string?, nil :: Vector3?
	if world.bag < world.capacity then
		leafKey, leafUp = nearest(pilot, world, "leaf", leaves)
	end
	if world.bag > 0 and not leafKey then
		local key, up = nearest(pilot, world, "composter", world.composters)
		if key and up then
			return { key = key, up = up, stop = GameConfig.Reach.Composter * 0.5 }
		end
	end
	if leafKey and leafUp then
		return { key = leafKey, up = leafUp, stop = 1 }
	end
	return nil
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
	return SphereMath.tangentUnit(target.up - world.up, world.up), target
end

return Autopilot
