--!strict
-- Point d'entrée du client : dessine la planète puis, à chaque image, lit les commandes,
-- déplace le personnage et place la caméra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetConfig = require(Shared.Config.PlanetConfig)
local CameraConfig = require(Shared.Config.CameraConfig)
local PlanetSurface = require(Shared.Planet.PlanetSurface)

local CameraInput = require(script.CameraInput)
local MoveInput = require(script.MoveInput)
local PlanetCamera = require(script.PlanetCamera)
local PlanetCharacter = require(script.PlanetCharacter)
local PlanetRenderer = require(script.PlanetRenderer)

local MAX_FRAME_TIME = 0.1 -- au-delà, le jeu ralentit au lieu de faire un grand saut

local localPlayer = Players.LocalPlayer

local surface = PlanetSurface.new(PlanetConfig)
PlanetRenderer.render(surface)

local moveInput = MoveInput.new()
local camera = PlanetCamera.new(surface, CameraInput.new())

local character: PlanetCharacter.PlanetCharacter? = nil
local generation = 0

local function removeCharacter()
	generation += 1
	if character then
		character:destroy()
		character = nil
	end
end

local function addCharacter(model: Model)
	removeCharacter()
	local mine = generation
	local created = PlanetCharacter.new(model, surface)
	if not created then
		return
	end
	if mine ~= generation then
		created:destroy()
		return
	end

	-- Le point d'apparition ne doit pas gêner le personnage une fois qu'on le contrôle.
	local planetSpawn = workspace:WaitForChild("PlanetSpawn", 5)
	if planetSpawn and planetSpawn:IsA("BasePart") then
		planetSpawn.CanCollide = false
	end

	if mine ~= generation then
		created:destroy()
		return
	end
	camera:reset(created.state)
	character = created
end

localPlayer.CharacterAdded:Connect(addCharacter)
localPlayer.CharacterRemoving:Connect(removeCharacter)
if localPlayer.Character then
	task.spawn(addCharacter, localPlayer.Character)
end

-- Après la caméra par défaut, pour avoir le dernier mot.
RunService:BindToRenderStep("Planet", Enum.RenderPriority.Camera.Value + 1, function(frameTime)
	local current = character
	if not current then
		return
	end
	local dt = math.min(frameTime, MAX_FRAME_TIME)

	local move, jumpHeld, jumpPressed = moveInput:read(current.humanoid)
	current:step({
		move = camera:toWorld(move),
		jumpHeld = jumpHeld,
		jumpPressed = jumpPressed,
	}, dt)
	camera:update(current.state, dt)
end)
