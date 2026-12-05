--!strict
-- Simulation du déplacement d'un personnage sur une planète. La gravité pointe vers le
-- centre par construction : la position est une direction (`up`) et une hauteur au-dessus du sol.
-- Module pur, sans accès au jeu : testable seul, et réutilisable par le serveur pour valider.

local MovementConfig = require(script.Parent.Parent.Config.MovementConfig)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local SphereMath = require(script.Parent.Parent.Planet.SphereMath)

export type State = {
	up: Vector3, -- direction unitaire du centre de la planète vers le personnage
	facing: Vector3, -- direction unitaire du regard, tangente à la surface
	velocity: Vector3, -- vitesse le long de la surface, en studs par seconde
	height: number, -- hauteur des pieds au-dessus du sol
	verticalSpeed: number,
	grounded: boolean,
	jumpBuffer: number,
}

export type Input = {
	move: Vector3, -- direction voulue dans le monde, longueur de 0 à 1
	jumpHeld: boolean,
	jumpPressed: boolean,
}

local PlanetMotor = {}

function PlanetMotor.new(up: Vector3, facing: Vector3): State
	local unitUp = up.Unit
	return {
		up = unitUp,
		facing = SphereMath.tangentUnit(facing, unitUp),
		velocity = Vector3.zero,
		height = 0,
		verticalSpeed = 0,
		grounded = true,
		jumpBuffer = 0,
	}
end

local function moveTowards(current: Vector3, target: Vector3, maxDelta: number): Vector3
	local delta = target - current
	local distance = delta.Magnitude
	if distance <= maxDelta then
		return target
	end
	return current + delta * (maxDelta / distance)
end

local function substep(
	state: State,
	input: Input,
	dt: number,
	surface: PlanetSurface.Surface,
	config: MovementConfig.Movement
)
	local move = SphereMath.tangent(input.move, state.up)
	local intensity = math.min(input.move.Magnitude, 1)
	if move.Magnitude > 1e-4 then
		move = move.Unit * intensity
	else
		move = Vector3.zero
	end

	local acceleration = if state.grounded then config.GroundAcceleration else config.AirAcceleration
	state.velocity = moveTowards(state.velocity, move * config.WalkSpeed, acceleration * dt)

	-- Saut
	state.jumpBuffer = math.max(0, state.jumpBuffer - dt)
	if state.grounded and (input.jumpHeld or state.jumpBuffer > 0) then
		state.verticalSpeed = math.sqrt(2 * config.Gravity * config.JumpHeight)
		state.grounded = false
		state.jumpBuffer = 0
	end

	if not state.grounded then
		local height = state.height + (state.verticalSpeed - config.Gravity * dt / 2) * dt
		state.verticalSpeed -= config.Gravity * dt
		if height <= 0 and state.verticalSpeed <= 0 then
			height = 0
			state.verticalSpeed = 0
			state.grounded = true
		end
		state.height = height
	end

	-- Déplacement le long de la sphère, retenu par les bords (au sol comme en l'air)
	local speed = state.velocity.Magnitude
	if speed > 1e-4 then
		local previous = state.up
		local axis = previous:Cross(state.velocity / speed).Unit
		local target = SphereMath.rotateAround(previous, axis, speed * dt / surface.radius).Unit
		local resolved, collided = surface:resolve(target, config.FootRadius)
		if not surface:isSolid(resolved) then
			resolved, collided = previous, true -- filet de sécurité : ne jamais quitter le sol
		end

		state.facing = SphereMath.transport(state.facing, previous, resolved)
		if collided then
			-- La vitesse devient celle du glissement réellement effectué.
			local actual = SphereMath.tangent((resolved - previous) * surface.radius, resolved) / dt
			if actual.Magnitude > speed then
				actual = actual.Unit * speed
			end
			state.velocity = actual
		else
			state.velocity = SphereMath.transport(state.velocity, previous, resolved)
		end
		state.up = resolved
	end

	-- Orientation du personnage
	local facing = SphereMath.tangentUnit(state.facing, state.up)
	if move.Magnitude > 0.05 then
		local wanted = SphereMath.tangentUnit(move, state.up)
		local angle = SphereMath.signedAngle(facing, wanted, state.up)
		local limit = config.TurnSpeed * dt
		facing = SphereMath.rotateAround(facing, state.up, math.clamp(angle, -limit, limit))
	end
	state.facing = SphereMath.tangentUnit(facing, state.up)
end

-- Un rebond (trampoline) : le personnage monte jusqu'à `height` studs.
function PlanetMotor.launch(state: State, height: number, config: MovementConfig.Movement)
	state.verticalSpeed = math.sqrt(2 * config.Gravity * height)
	state.grounded = false
	state.jumpBuffer = 0
end

function PlanetMotor.step(
	state: State,
	input: Input,
	dt: number,
	surface: PlanetSurface.Surface,
	config: MovementConfig.Movement
)
	if input.jumpPressed then
		state.jumpBuffer = config.JumpBufferTime
	end

	-- Des pas courts : résultat proche à 30 ou 144 images par seconde, et bords infranchissables.
	local longest = math.min(config.MaxSubstep, config.FootRadius / (2 * config.WalkSpeed))
	local count = math.max(1, math.ceil(dt / longest - 1e-6))
	for _ = 1, count do
		substep(state, input, dt / count, surface, config)
	end
end

return PlanetMotor
