--!strict
-- Serveur de la phase 0 : ambiance, point d'apparition et personnages qui ne se bousculent pas.

local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetConfig = require(Shared.Config.PlanetConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local SphereMath = require(Shared.Planet.SphereMath)

local CHARACTER_GROUP = "Characters"

Lighting.TimeOfDay = WorldConfig.TimeOfDay
Lighting.Brightness = WorldConfig.Brightness
Lighting.Ambient = WorldConfig.Ambient
Lighting.OutdoorAmbient = WorldConfig.OutdoorAmbient
Lighting.GlobalShadows = WorldConfig.GlobalShadows

-- Point d'apparition invisible sur la tuile de départ. Le client prend ensuite le relais.
local function createSpawn()
	local spawnTile = PlanetConfig.Spawn
	local up = CubeSphere.direction(
		CubeSphere.faceIndex(spawnTile.Face),
		spawnTile.I + 0.5,
		spawnTile.J + 0.5,
		PlanetConfig.TilesPerEdge
	)
	local look = SphereMath.tangentUnit(spawnTile.Heading, up)

	local location = Instance.new("SpawnLocation")
	location.Name = "PlanetSpawn"
	location.Anchored = true
	location.Neutral = true
	location.Duration = 0
	location.Transparency = 1
	location.CanQuery = false
	location.CanTouch = false
	location.Size = Vector3.new(4, 1, 4)
	location.CFrame = CFrame.fromMatrix(
		PlanetConfig.Center + up * (PlanetConfig.Radius - 0.5),
		look:Cross(up),
		up,
		-look
	)
	for _, child in location:GetChildren() do
		child:Destroy() -- retire l'autocollant par défaut
	end
	location.Parent = workspace
end

PhysicsService:RegisterCollisionGroup(CHARACTER_GROUP)
PhysicsService:CollisionGroupSetCollidable(CHARACTER_GROUP, CHARACTER_GROUP, false)

local function ignoreOtherCharacters(instance: Instance)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = CHARACTER_GROUP
	end
end

local function onCharacterAdded(character: Model)
	character.DescendantAdded:Connect(ignoreOtherCharacters)
	for _, descendant in character:GetDescendants() do
		ignoreOtherCharacters(descendant)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

createSpawn()
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
