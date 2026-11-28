--!strict
-- Caméra qui tourne autour de la planète avec le joueur : son "haut" est celui du
-- personnage, et sa direction est transportée le long de la sphère (pas de pirouette
-- aux pôles).

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraConfig = require(Shared.Config.CameraConfig)
local PlanetMotor = require(Shared.Movement.PlanetMotor)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local SphereMath = require(Shared.Planet.SphereMath)

local CameraInput = require(script.Parent.CameraInput)

export type PlanetCamera = {
	reset: (self: PlanetCamera, state: PlanetMotor.State) -> (),
	toWorld: (self: PlanetCamera, move: Vector3) -> Vector3,
	update: (self: PlanetCamera, state: PlanetMotor.State, dt: number) -> (),
}

local PlanetCamera = {}

local function smoothing(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

function PlanetCamera.new(surface: PlanetSurface.Surface, input: CameraInput.CameraInput): PlanetCamera
	local up = Vector3.yAxis
	local heading = -Vector3.zAxis
	local pitch = math.rad(CameraConfig.Pitch)
	local distance = CameraConfig.Distance
	local wantedDistance = distance
	local smoothedHeight = 0
	local sinceManual = math.huge

	-- La caméra suit le déplacement tactile, surtout quand le joueur va de côté.
	local function autoFollow(state: PlanetMotor.State, dt: number)
		local speed = state.velocity.Magnitude
		if
			UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
			or sinceManual < CameraConfig.AutoFollowDelay
			or speed < 1
		then
			return
		end
		local angle = SphereMath.signedAngle(heading, state.velocity.Unit, up)
		local turn = math.rad(CameraConfig.TouchAutoFollowSpeed) * math.sin(angle) * dt
		heading = SphereMath.rotateAround(heading, up, turn)
	end

	return {
		reset = function(_, state: PlanetMotor.State)
			up = state.up
			heading = state.facing
			pitch = math.rad(CameraConfig.Pitch)
			smoothedHeight = state.height
			sinceManual = math.huge
		end,

		-- Convertit une commande (X à droite, Z vers l'arrière) en direction sur la planète.
		toWorld = function(_, move: Vector3)
			local right = heading:Cross(up)
			return right * move.X - heading * move.Z
		end,

		update = function(_, state: PlanetMotor.State, dt: number)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end

			heading = SphereMath.transport(heading, up, state.up)
			up = state.up
			heading = SphereMath.tangentUnit(heading, up)

			local gesture = input:consume(dt)
			sinceManual = if gesture.active then 0 else sinceManual + dt
			heading = SphereMath.rotateAround(heading, up, gesture.yaw)
			pitch = math.clamp(
				pitch + gesture.pitch,
				math.rad(CameraConfig.MinPitch),
				math.rad(CameraConfig.MaxPitch)
			)
			wantedDistance = math.clamp(
				wantedDistance * gesture.zoom,
				CameraConfig.MinDistance,
				CameraConfig.MaxDistance
			)
			distance += (wantedDistance - distance) * smoothing(CameraConfig.ZoomSmoothing, dt)

			autoFollow(state, dt)

			smoothedHeight += (state.height - smoothedHeight) * smoothing(CameraConfig.HeightSmoothing, dt)
			local focus = surface.definition.Center
				+ up * (surface.radius + smoothedHeight + CameraConfig.FocusHeight)
			local back = up * math.sin(pitch) - heading * math.cos(pitch)
			local right = heading:Cross(up).Unit

			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = CameraConfig.FieldOfView
			camera.CFrame = CFrame.fromMatrix(focus + back * distance, right, back:Cross(right), back)
			camera.Focus = CFrame.new(focus)
		end,
	}
end

return PlanetCamera
