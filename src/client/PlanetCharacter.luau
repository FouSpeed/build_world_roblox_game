--!strict
-- Prend le contrôle du personnage local sur la planète : la physique du Humanoid est
-- coupée, PlanetMotor calcule la position et on la reporte sur le personnage à chaque image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetConfig = require(Shared.Config.PlanetConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local CharacterAnimator = require(script.Parent.CharacterAnimator)

local R6_LEG_HEIGHT = 2

export type PlanetCharacter = {
	humanoid: Humanoid,
	state: PlanetMotor.State,
	step: (self: PlanetCharacter, input: PlanetMotor.Input, dt: number) -> (),
	destroy: (self: PlanetCharacter) -> (),
}

local PlanetCharacter = {}

local function spawnState(surface: PlanetSurface.Surface): PlanetMotor.State
	local spawn = PlanetConfig.Spawn
	local up = CubeSphere.direction(
		CubeSphere.faceIndex(spawn.Face),
		spawn.I + 0.5,
		spawn.J + 0.5,
		surface.tilesPerEdge
	)
	return PlanetMotor.new(up, spawn.Heading)
end

-- Attend les pièces du personnage. Renvoie nil s'il disparaît entre-temps.
function PlanetCharacter.new(character: Model, surface: PlanetSurface.Surface): PlanetCharacter?
	local humanoid = character:WaitForChild("Humanoid", 15)
	local root = character:WaitForChild("HumanoidRootPart", 15)
	if not (humanoid and humanoid:IsA("Humanoid") and root and root:IsA("BasePart")) then
		return nil
	end
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
		if not character.Parent then
			return nil
		end
	end
	if humanoid.Health <= 0 then
		return nil
	end

	local state = spawnState(surface)
	local animator = CharacterAnimator.new(character, humanoid)
	local active = true

	humanoid.EvaluateStateMachine = false
	humanoid.AutoRotate = false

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

	local function release()
		if not active then
			return
		end
		active = false
		animator:destroy()
		attachment:Destroy()
		antiGravity:Destroy()
	end

	-- Sans machine à états, le Humanoid ne meurt pas tout seul : on la rend à Roblox.
	humanoid.HealthChanged:Connect(function(health)
		if health <= 0 and active then
			release()
			humanoid.EvaluateStateMachine = true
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
			PlanetMotor.step(state, input, dt, surface, MovementConfig)

			local hipOffset = root.Size.Y / 2
				+ if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else R6_LEG_HEIGHT
			local up = state.up
			local distance = surface:groundRadius(up) + state.height + hipOffset
			root.CFrame = CFrame.fromMatrix(
				surface.definition.Center + up * distance,
				state.facing:Cross(up),
				up,
				-state.facing
			)
			root.AssemblyLinearVelocity = state.velocity + up * state.verticalSpeed
			root.AssemblyAngularVelocity = Vector3.zero
			antiGravity.Force = Vector3.yAxis * (root.AssemblyMass * workspace.Gravity)

			animator:update(state)
		end,
		destroy = function(_)
			release()
		end,
	}
end

return PlanetCharacter
