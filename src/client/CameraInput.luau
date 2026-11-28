--!strict
-- Gestes de caméra : clic droit et molette sur PC, glissement et pincement sur écran
-- tactile, stick droit à la manette. Les valeurs s'accumulent jusqu'à `consume`.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraConfig = require(Shared.Config.CameraConfig)

local localPlayer = Players.LocalPlayer

export type Gesture = {
	yaw: number, -- radians, positif vers la gauche
	pitch: number, -- radians, positif vers une vue plus plongeante
	zoom: number, -- facteur multiplicatif de la distance
	active: boolean, -- le joueur règle la caméra en ce moment
}

export type CameraInput = {
	consume: (self: CameraInput, dt: number) -> Gesture,
}

local CameraInput = {}

-- Zones de l'interface tactile de Roblox réservées au déplacement et au saut. Son
-- conteneur "TouchControlFrame" couvre tout l'écran : il ne doit pas compter.
local TOUCH_CONTROL_NAMES = {
	DynamicThumbstickFrame = true,
	ThumbstickFrame = true,
	JumpButton = true,
}

-- Vrai si le doigt commence sur le joystick ou le bouton de saut.
function CameraInput.isOnTouchControls(position: Vector3): boolean
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if TOUCH_CONTROL_NAMES[object.Name] and object:FindFirstAncestor("TouchGui") then
			return true
		end
	end
	return false
end

function CameraInput.new(): CameraInput
	local yaw, pitch, zoom = 0, 0, 1
	local changed = false
	local mouseRotating = false
	local stick = Vector2.zero
	local touches: { [InputObject]: Vector2 } = {}

	local function viewportSize(): Vector2
		local camera = workspace.CurrentCamera
		return if camera then camera.ViewportSize else Vector2.new(1280, 720)
	end

	local function rotate(yawDegrees: number, pitchDegrees: number)
		yaw += math.rad(yawDegrees)
		pitch += math.rad(pitchDegrees)
		changed = true
	end

	local function otherTouch(input: InputObject): Vector2?
		for other, position in touches do
			if other ~= input then
				return position
			end
		end
		return nil
	end

	local function stopMouseRotation()
		if mouseRotating then
			mouseRotating = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			mouseRotating = true
		elseif
			input.UserInputType == Enum.UserInputType.Touch
			and not CameraInput.isOnTouchControls(input.Position)
		then
			touches[input] = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)

	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if mouseRotating then
				local sensitivity = CameraConfig.MouseDegreesPerPixel
				rotate(-input.Delta.X * sensitivity, input.Delta.Y * sensitivity)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			if not processed then
				zoom *= (1 - CameraConfig.WheelZoomStep) ^ input.Position.Z
				changed = true
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			local previous = touches[input]
			if not previous then
				return
			end
			local position = Vector2.new(input.Position.X, input.Position.Y)
			touches[input] = position

			local other = otherTouch(input)
			if other then
				local before, after = (previous - other).Magnitude, (position - other).Magnitude
				if before > 1 and after > 1 then
					zoom *= before / after
					changed = true
				end
			else
				local size = viewportSize()
				local delta = position - previous
				rotate(
					-delta.X / size.X * CameraConfig.TouchYawPerScreenWidth,
					delta.Y / size.Y * CameraConfig.TouchPitchPerScreenHeight
				)
			end
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			stopMouseRotation()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			touches[input] = nil
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.zero
		end
	end)

	UserInputService.WindowFocusReleased:Connect(function()
		stopMouseRotation()
		table.clear(touches)
		stick = Vector2.zero
	end)

	return {
		consume = function(_, dt: number)
			if mouseRotating then
				-- Réaffirmé à chaque image, car la caméra par défaut le remet à zéro.
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
			if stick.Magnitude > CameraConfig.GamepadDeadzone then
				rotate(
					-stick.X * CameraConfig.GamepadYawSpeed * dt,
					-stick.Y * CameraConfig.GamepadPitchSpeed * dt
				)
			end
			local gesture: Gesture = {
				yaw = yaw,
				pitch = pitch,
				zoom = zoom,
				active = changed or mouseRotating or next(touches) ~= nil,
			}
			yaw, pitch, zoom, changed = 0, 0, 1, false
			return gesture
		end,
	}
end

return CameraInput
