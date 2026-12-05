--!strict
-- Prend le contrôle du personnage local sur la planète : la physique du Humanoid est
-- coupée, PlanetMotor calcule la position et on la reporte sur le personnage à chaque image.
-- `destroy` rend le personnage à Roblox, pour l'île et sa gravité normale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared.Config.MovementConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local CharacterAnimator = require(script.Parent.CharacterAnimator)
local PlanetView = require(script.Parent.World.PlanetView)

local R6_LEG_HEIGHT = 2

export type PlanetCharacter = {
	humanoid: Humanoid,
	state: PlanetMotor.State,
	step: (self: PlanetCharacter, input: PlanetMotor.Input, dt: number) -> (),
	launch: (self: PlanetCharacter, height: number) -> (), -- un trampoline
	destroy: (self: PlanetCharacter) -> (),
}

local PlanetCharacter = {}

-- `view` est relue à chaque image : la planète change quand le joueur renaît. `speed` donne le
-- multiplicateur de la vitesse de marche (compétence Bottes).
function PlanetCharacter.new(
	character: Model,
	view: PlanetView.PlanetView,
	speed: () -> number
): PlanetCharacter?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) or humanoid.Health <= 0 then
		return nil
	end

	local kind = view.kind
	local spawnUp = CubeSphere.center(CubeSphere.refId(kind.Spawn, kind.TilesPerEdge), kind.TilesPerEdge)
	local state = PlanetMotor.new(spawnUp, kind.SpawnHeading)
	local animator = CharacterAnimator.new(character, humanoid)
	local active = true

	humanoid.EvaluateStateMachine = false
	humanoid.AutoRotate = false

	local movement = table.clone(MovementConfig)

	-- Annule la gravité de Roblox (vers le bas) : la nôtre est calculée par PlanetMotor.
	local attachment = Instance.new("Attachment")
	attachment.Name = "PlanetAttachment"
	attachment.Parent = root
	local antiGravity = Instance.new("VectorForce")
	antiGravity.Name = "PlanetAntiGravity"
	antiGravity.Attachment0 = attachment
	antiGravity.RelativeTo = Enum.ActuatorRelativeTo.World
	antiGravity.ApplyAtCenterOfMass = true
	antiGravity.Parent = root

	local healthConnection: RBXScriptConnection

	local function release()
		if not active then
			return
		end
		active = false
		healthConnection:Disconnect()
		animator:destroy()
		attachment:Destroy()
		antiGravity:Destroy()
		humanoid.AutoRotate = true
		humanoid.EvaluateStateMachine = true
	end

	-- Sans machine à états, le Humanoid ne meurt pas tout seul : on la rend à Roblox.
	healthConnection = humanoid.HealthChanged:Connect(function(health)
		if health <= 0 and active then
			release()
			humanoid:ChangeState(Enum.HumanoidStateType.Dead)
		end
	end)

	return {
		humanoid = humanoid,
		state = state,
		step = function(_, input: PlanetMotor.Input, dt: number)
			if not active or not root.Parent then
				return
			end
			local surface = view.surface
			movement.WalkSpeed = MovementConfig.WalkSpeed * speed() * PlanetCatalog.stretch(surface.tilesPerEdge)
			PlanetMotor.step(state, input, dt, surface, movement)

			local hipOffset = root.Size.Y / 2
				+ if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else R6_LEG_HEIGHT
			local up = state.up
			local distance = surface:groundRadius(up) + state.height + hipOffset
			root.CFrame = CFrame.fromMatrix(view.center + up * distance, state.facing:Cross(up), up, -state.facing)
			root.AssemblyLinearVelocity = state.velocity + up * state.verticalSpeed
			root.AssemblyAngularVelocity = Vector3.zero
			antiGravity.Force = Vector3.yAxis * (root.AssemblyMass * workspace.Gravity)

			animator:update(state)
		end,
		launch = function(_, height: number)
			PlanetMotor.launch(state, height, movement)
		end,
		destroy = function(_)
			if active then
				release()
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end,
	}
end

return PlanetCharacter
