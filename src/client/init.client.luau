--!strict
-- Point d'entrée du client : affiche le monde et l'interface d'après ce que le serveur
-- envoie, déplace le personnage sur sa planète et le rend à Roblox sur l'île.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraConfig = require(Shared.Config.CameraConfig)
local GameConfig = require(Shared.Config.GameConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local SphereMath = require(Shared.Planet.SphereMath)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local Locale = require(Shared.Locale)

Locale.setLanguage(LocalizationService.RobloxLocaleId)

local CameraInput = require(script.CameraInput)
local ClientState = require(script.ClientState)
local MoveInput = require(script.MoveInput)
local PlanetCamera = require(script.PlanetCamera)
local PlanetCharacter = require(script.PlanetCharacter)
local Hud = require(script.UI.Hud)
local Panels = require(script.UI.Panels)
local Tutorial = require(script.UI.Tutorial)
local DistantPlanets = require(script.World.DistantPlanets)
local IslandView = require(script.World.IslandView)
local Models = require(script.World.Models)
local PlanetView = require(script.World.PlanetView)

local MAX_FRAME_TIME = 0.1 -- au-delà, le jeu ralentit au lieu de faire un grand saut
local INTERFACE_INTERVAL = 0.2
local PLACE_AHEAD = 8.5 -- distance devant le joueur où l'on pose une machine
local PORTAL_REARM = 1.5
local TRAVEL_RETRY = 0.4

local localPlayer = Players.LocalPlayer

-- La fenêtre de discussion passe en bas pour laisser la place aux ressources.
local chatWindow = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
if chatWindow then
	chatWindow.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

local view: PlanetView.PlanetView? = nil
local controller: PlanetCharacter.PlanetCharacter? = nil
local characterReady: Model? = nil
local placing: number? = nil -- machine en cours de pose
local placeTile: number? = nil
local portalArmed = false
local generation = 0

local moveInput = MoveInput.new()
local camera = PlanetCamera.new(CameraInput.new())
local distant = DistantPlanets.new()
local arrow = Models.arrow()

local hud: Hud.Hud
local panels = Panels.new(function(id)
	placing = id
end)
hud = Hud.new(function()
	panels:openMachines()
end, function()
	panels:openRebirth()
end)

local function stopController()
	if controller then
		controller:destroy()
		controller = nil
	end
end

-- Prend le personnage en main sur la planète, quand tout est prêt.
local function startController()
	local character = characterReady
	local current = view
	if controller or not (character and current) or ClientState.zone ~= "planet" then
		return
	end
	local created = PlanetCharacter.new(character, current)
	if created then
		controller = created
		portalArmed = false
		camera:reset(created.state, current.surface.radius, current.center)
	end
end

local function sendToIsland()
	local character = characterReady
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local currentCamera = workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and humanoid and currentCamera) then
		return
	end
	local arrival = IslandView.arrival(ClientState.slot)
	root.CFrame = arrival
	root.AssemblyLinearVelocity = Vector3.zero
	currentCamera.CameraType = Enum.CameraType.Custom
	currentCamera.CameraSubject = humanoid
	currentCamera.FieldOfView = CameraConfig.FieldOfView
	local behind = (arrival * CFrame.new(0, 8, 15)).Position
	currentCamera.CFrame = CFrame.lookAt(behind, arrival.Position)
	portalArmed = false
end

local function applyZone()
	local current = view
	if not current then
		return
	end
	placing = nil
	panels:close()
	if ClientState.zone == "planet" then
		current:setVisible(true)
		distant:hide(ClientState.slot)
		startController()
	else
		stopController()
		current:setVisible(false)
		distant:hide(nil)
		sendToIsland()
	end
end

local function addCharacter(model: Model)
	generation += 1
	local mine = generation
	stopController()
	characterReady = nil
	model:WaitForChild("Humanoid", 15)
	model:WaitForChild("HumanoidRootPart", 15)
	while mine == generation and not model:IsDescendantOf(workspace) do
		task.wait()
	end
	if mine ~= generation then
		return
	end
	characterReady = model
	ClientState.zone = "planet" -- on apparaît toujours chez soi
	if view then
		applyZone()
	end
end

local islandReady = false

local function buildPlanet(snapshot: any)
	stopController()
	if view then
		view:destroy()
	end
	local created = PlanetView.new(
		snapshot.planet,
		WorldConfig.planetCenter(snapshot.slot),
		snapshot.tiles,
		snapshot.trees,
		snapshot.machines,
		function(kind)
			return Economy.treeIncome(ClientState.data, kind)
		end
	)
	for _, leaf in snapshot.leaves do
		created:addLeaf(leaf.id, leaf.up)
	end
	view = created
	created:setQueue(snapshot.economy.hopper)

	if not islandReady then
		islandReady = true
		task.spawn(IslandView.setup, snapshot.slot, function()
			if ClientState.zone == "island" then
				panels:openShop()
			end
		end)
	end
	hud:refresh()
	applyZone()
end

ClientState.connect({
	snapshot = buildPlanet,
	economy = function()
		if view then
			view:setQueue(ClientState.data.hopper)
		end
		hud:refresh()
		panels:refresh()
	end,
	machines = function()
		if view then
			view:setMachines(ClientState.data.machines)
		end
		panels:refresh()
	end,
	zone = applyZone,
	event = function(event)
		local current = view
		if event.type == "notice" then
			local values = event.values
			if values and values.machine and current then
				values = { name = Locale.machineName(values.machine, current.kind.Key) }
			end
			hud:notice(Locale.text(event.key, values))
		elseif current then
			if event.type == "tile" then
				current:addTile(event.tile)
			elseif event.type == "leaf" then
				current:addLeaf(event.id, event.up)
			elseif event.type == "leafGone" then
				current:removeLeaf(event.id)
			end
		end
	end,
})

localPlayer.CharacterAdded:Connect(addCharacter)
localPlayer.CharacterRemoving:Connect(function()
	generation += 1
	characterReady = nil
	stopController()
end)
if localPlayer.Character then
	task.spawn(addCharacter, localPlayer.Character)
end

-- Entrer dans un portail demande au serveur de voyager. La demande est répétée tant qu'on
-- reste dedans : le serveur voit le personnage avec un léger retard et peut refuser la
-- première. Après un voyage, il faut ressortir du portail avant de pouvoir recommencer.
local lastTravelRequest = 0
local function checkPortal(distance: number, destination: string)
	if distance > GameConfig.Reach.Portal + PORTAL_REARM then
		portalArmed = true
	elseif portalArmed and distance <= GameConfig.Reach.Portal then
		local now = os.clock()
		if now - lastTravelRequest >= TRAVEL_RETRY then
			lastTravelRequest = now
			ClientState.send("travel", destination)
		end
	end
end

local function rootPosition(): Vector3?
	local root = characterReady and characterReady:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function updatePlacement(current: PlanetView.PlanetView, character: PlanetCharacter.PlanetCharacter)
	if not placing then
		placeTile = nil
		current:setPreview(nil)
		return
	end
	local state = character.state
	local axis = state.up:Cross(state.facing).Unit
	local ahead = SphereMath.rotateAround(state.up, axis, PLACE_AHEAD / current.surface.radius)
	local tile = current.surface:tileAt(ahead)
	local valid = current.surface.placed[tile] == true
		and not PlanetSim.isOccupied(current.index, current.trees, current.machines, tile)
	placeTile = if valid then tile else nil
	current:setPreview(tile, valid)
end

-- Direction du but sur la planète, et hauteur à laquelle placer la flèche.
local function planetTarget(target: string, current: PlanetView.PlanetView, from: Vector3): (Vector3?, number)
	if target == "portal" then
		return current:portalUp(), 8.5
	end
	if target == "composter" then
		for _, machine in current.machines do
			if machine.tile ~= 0 and (machine.kind == "basic" or machine.kind == "composter") then
				return CubeSphere.center(machine.tile, current.surface.tilesPerEdge), 5.5
			end
		end
		return nil, 0
	end
	local best, bestDot = nil :: Vector3?, -2
	if target == "leaf" then
		for _, up in current.leaves do
			if up:Dot(from) > bestDot then
				best, bestDot = up, up:Dot(from)
			end
		end
		return best, 1.5
	end
	for tile in current.surface.frontier do
		local up = CubeSphere.center(tile, current.surface.tilesPerEdge)
		if up:Dot(from) > bestDot then
			best, bestDot = up, up:Dot(from)
		end
	end
	return best, 1
end

local function updateArrow(target: string?)
	local current = view
	local goal: CFrame? = nil
	if target and current then
		if ClientState.zone == "planet" and controller then
			local up, height = planetTarget(target, current, controller.state.up)
			if up then
				goal = current:frame(up) * CFrame.new(0, height, 0)
			end
		elseif ClientState.zone == "island" then
			if target == "islandPortal" then
				goal = WorldConfig.portalCFrame(ClientState.slot) * CFrame.new(0, 12.5, 0)
			elseif target == "merchant" then
				goal = CFrame.new(WorldConfig.Island.MerchantPosition + Vector3.new(0, 13.5, 0))
			end
		end
	end
	if goal then
		local time = os.clock()
		arrow:PivotTo(goal * CFrame.new(0, math.sin(time * 4) * 0.5, 0) * CFrame.Angles(0, time * 2, 0))
		arrow.Parent = workspace
	else
		arrow.Parent = nil
	end
end

local advice: Tutorial.Advice = { text = nil, target = nil, highlightMachines = false }
local sinceInterface = INTERFACE_INTERVAL

local function updateInterface()
	local current = view
	if not (current and ClientState.ready) then
		return
	end
	local complete = ClientState.placed >= current.surface.totalCount
	advice = if complete then { text = nil, target = nil, highlightMachines = false } else Tutorial.advice()
	hud:hint(if placing then nil else advice.text)

	local canRebirth = complete and PlanetCatalog.Planets[ClientState.data.planet + 1] ~= nil
	hud:sideButtons(ClientState.zone == "planet" and not placing, canRebirth, advice.highlightMachines)

	local buttons: { Hud.ContextButton } = {}
	if placing then
		table.insert(buttons, {
			text = Locale.text("button.place"),
			color = if placeTile then Color3.fromRGB(72, 190, 90) else Color3.fromRGB(110, 106, 130),
			run = function()
				if placing and placeTile then
					ClientState.send("placeMachine", placing, placeTile)
					placing = nil
				end
			end,
		})
		table.insert(buttons, {
			text = Locale.text("button.cancel"),
			color = Color3.fromRGB(220, 80, 80),
			run = function()
				placing = nil
			end,
		})
	end
	hud:context(buttons)

	local position = rootPosition()
	if panels:current() == "shop" then
		local merchant = WorldConfig.Island.MerchantPosition
		if
			ClientState.zone ~= "island"
			or not position
			or horizontalDistance(position, merchant) > GameConfig.Reach.Merchant + 4
		then
			panels:close()
		end
	end
end

-- Après la caméra par défaut, pour avoir le dernier mot sur la planète.
RunService:BindToRenderStep("Planet", Enum.RenderPriority.Camera.Value + 1, function(frameTime)
	local current = view
	if not current then
		return
	end
	local dt = math.min(frameTime, MAX_FRAME_TIME)

	if ClientState.zone == "planet" and controller then
		local move, jumpHeld, jumpPressed = moveInput:read(controller.humanoid)
		controller:step({
			move = camera:toWorld(move),
			jumpHeld = jumpHeld,
			jumpPressed = jumpPressed,
		}, dt)
		camera:update(controller.state, dt)
		checkPortal(current.surface:distance(controller.state.up, current:portalUp()), "island")
		updatePlacement(current, controller)
	else
		current:setPreview(nil)
		local position = rootPosition()
		if ClientState.zone == "island" and position then
			checkPortal(horizontalDistance(position, WorldConfig.portalCFrame(ClientState.slot).Position), "planet")
		end
	end

	sinceInterface += dt
	if sinceInterface >= INTERFACE_INTERVAL then
		sinceInterface = 0
		updateInterface()
	end
	updateArrow(if placing then nil else advice.target)
end)
