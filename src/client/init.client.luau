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
local MovementConfig = require(Shared.Config.MovementConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local SphereMath = require(Shared.Planet.SphereMath)
local Economy = require(Shared.Game.Economy)
local Loot = require(Shared.Game.Loot)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

Locale.setLanguage(LocalizationService.RobloxLocaleId)

local CameraInput = require(script.CameraInput)
local ClientState = require(script.ClientState)
local MoveInput = require(script.MoveInput)
local PlanetCamera = require(script.PlanetCamera)
local PlanetCharacter = require(script.PlanetCharacter)
local Card = require(script.UI.Card)
local Hud = require(script.UI.Hud)
local Panels = require(script.UI.Panels)
local Tutorial = require(script.UI.Tutorial)
local DistantPlanets = require(script.World.DistantPlanets)
local IslandView = require(script.World.IslandView)
local Models = require(script.World.Models)
local PlanetView = require(script.World.PlanetView)

local MAX_FRAME_TIME = 0.1 -- au-delà, le jeu ralentit au lieu de faire un grand saut
local INTERFACE_INTERVAL = 0.2
local TREE_INTERVAL = 1 -- les niveaux des arbres changent lentement
local PLACE_AHEAD = 8.5 -- distance devant le joueur où l'on pose un objet
local REMOVE_REACH = 9 -- distance à laquelle on désigne l'arbre à enlever
local PORTAL_REARM = 1.5
local TRAVEL_RETRY = 0.4
local REVEAL_SECONDS = 4

local localPlayer = Players.LocalPlayer

-- La fenêtre de discussion passe en bas pour laisser la place aux ressources.
local chatWindow = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
if chatWindow then
	chatWindow.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

-- Ce que le joueur est en train de poser : l'action envoyée et son premier argument.
type Placing = { action: string, item: any, radius: number }

local view: PlanetView.PlanetView? = nil
local controller: PlanetCharacter.PlanetCharacter? = nil
local characterReady: Model? = nil
local placing: Placing? = nil
local placeTile: number? = nil
local removing = false
local removeTarget: PlayerData.Tree? = nil
local confirmRemove: number? = nil -- arbre basique dont la destruction attend un second appui
local portalArmed = false
local generation = 0

local moveInput = MoveInput.new()
local camera = PlanetCamera.new(CameraInput.new())
local distant = DistantPlanets.new()
local arrow = Models.arrow()
local card = Card.new()

local function stopActions()
	placing = nil
	removing = false
	removeTarget = nil
	confirmRemove = nil
end

local function startPlacing(action: string, item: any, radius: number)
	stopActions()
	placing = { action = action, item = item, radius = radius }
end

local treeRadius = GameConfig.Tree.Kinds.basic.Obstacle

local panels = Panels.new({
	placeMachine = function(id)
		for _, machine in ClientState.data.machines do
			if machine.id == id then
				startPlacing("placeMachine", id, GameConfig.Machines[machine.kind].Obstacle)
			end
		end
	end,
	plantSeed = function(seed)
		startPlacing("plantSeed", seed, treeRadius)
	end,
	plantTree = function(id, kind)
		startPlacing("plantTree", id, GameConfig.Tree.Kinds[kind].Obstacle)
	end,
	removeTrees = function()
		stopActions()
		removing = true
	end,
})

local hud = Hud.new({
	machines = function()
		stopActions()
		panels:openMachines()
	end,
	trees = function()
		stopActions()
		panels:openTrees()
	end,
	animals = function()
		stopActions()
		panels:openAnimals()
	end,
	skills = function()
		stopActions()
		panels:openSkills()
	end,
	rebirth = function()
		stopActions()
		panels:openRebirth()
	end,
})

-- La compétence Bottes accélère la marche, sur la planète comme sur l'île.
local function walkFactor(): number
	return Skills.factor(ClientState.data, "boots")
end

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
	local created = PlanetCharacter.new(character, current, walkFactor)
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
	stopActions()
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

-- Niveau d'un arbre et texte de son panneau : ses pièces, ou, sur une planète terminée, la
-- ressource qu'il apporte.
local function treeInfo(tree: PlayerData.Tree): (number, string)
	local data = ClientState.data
	local clock = ClientState.clock()
	local level = Economy.levelOf(data, tree, clock)
	local visit = ClientState.visit
	if visit then
		return level,
			Locale.text("tree.sign.resource", {
				level = level,
				n = Locale.decimal(Economy.resourceRate(data, visit.planet, { tree }, clock) * 60),
				resource = Locale.text(`resource.{PlanetCatalog.Planets[visit.planet].Resource}`),
			})
	end
	return level,
		Locale.text("tree.sign", { level = level, n = Locale.decimal(Economy.treeIncome(data, tree.kind, level)) })
end

local function showOffline(offline: any)
	local lines = {
		Locale.text("offline.time", { time = Locale.duration(offline.seconds) }),
		Locale.text("offline.coins", { n = Locale.number(offline.coins) }),
	}
	for _, key in { "leaves", "blocks", "tiles" } do
		if offline[key] > 0 then
			table.insert(lines, Locale.text(`offline.{key}`, { n = Locale.number(offline[key]) }))
		end
	end
	for resource, amount in offline.resources do
		if amount > 0 then
			table.insert(
				lines,
				Locale.text("offline.resource", {
					resource = Locale.text(`resource.{resource}`),
					n = Locale.number(amount),
				})
			)
		end
	end
	card:show({ title = Locale.text("offline.title"), body = table.concat(lines, "\n") })
end

-- Un nouvel animal (œuf ou achat) ou une fusion.
local function showAnimal(title: string, species: string, stars: number)
	local role, rarity = Loot.parseSpecies(species)
	card:show({
		title = title,
		name = Locale.animalName(PlayerData.animalKey(species, stars)),
		color = LootConfig.RarityColors[rarity :: string],
		body = `{Locale.text(`rarity.{rarity}`)} · {Locale.text(`role.{role}`)}\n{Locale.text(`role.{role}.desc`)}`,
		seconds = REVEAL_SECONDS,
	})
end

local function buildPlanet(snapshot: any)
	stopController()
	stopActions()
	if view then
		view:destroy()
	end
	local visit = snapshot.visit
	local planet = if visit then visit.planet else snapshot.planet
	local tiles = snapshot.tiles
	if visit then
		-- Une planète terminée est entière.
		tiles = {}
		for tile = 1, CubeSphere.tileCount(PlanetCatalog.Planets[planet].TilesPerEdge) do
			table.insert(tiles, tile)
		end
	end
	local created = PlanetView.new(
		planet,
		WorldConfig.planetCenter(snapshot.slot),
		tiles,
		if visit then visit.trees else snapshot.trees,
		if visit then {} else snapshot.machines,
		treeInfo
	)
	if visit then
		for _, pile in visit.piles do
			created:setPile(pile.id, pile.up, pile.amount)
		end
	else
		for _, leaf in snapshot.leaves do
			created:addLeaf(leaf.id, leaf.up)
		end
	end
	created.animals:set(snapshot.animals)
	view = created
	created:setQueue(snapshot.economy.hopper)

	if not islandReady then
		islandReady = true
		task.spawn(IslandView.setup, snapshot.slot, function()
			if ClientState.zone == "island" then
				stopActions()
				panels:openShop()
			end
		end, function()
			if ClientState.zone == "island" then
				stopActions()
				panels:openPlanetShop()
			end
		end)
	end
	hud:refresh()
	applyZone()
	if snapshot.offline then
		showOffline(snapshot.offline)
	end
end

-- Remplace les noms internes d'un message par des noms lisibles.
local function noticeText(event: any, current: PlanetView.PlanetView?): string
	local values = event.values
	if values and values.machine and current then
		values = { name = Locale.machineName(values.machine, current.kind.Key) }
	elseif values and values.seed then
		values = { seed = Locale.text(`seed.{values.seed}`) }
	elseif values and values.resource then
		values = { resource = Locale.text(`resource.{values.resource}`) }
	end
	return Locale.text(event.key, values)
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
		if view and not ClientState.visit then
			view:setMachines(ClientState.data.machines)
		end
		panels:refresh()
	end,
	trees = function()
		if view then
			local _, trees = ClientState.plot()
			view:setTrees(trees)
		end
		panels:refresh()
	end,
	inventory = function()
		hud:refresh() -- une compétence change la capacité du sac et les points
		panels:refresh()
	end,
	animals = function(animals)
		if view then
			view.animals:set(animals)
		end
	end,
	zone = applyZone,
	event = function(event)
		local current = view
		if event.type == "notice" then
			hud:notice(noticeText(event, current))
		elseif event.type == "hatched" then
			showAnimal(Locale.text(if event.guaranteed then "reveal.guaranteed" else "reveal.new"), event.species, 0)
		elseif event.type == "fused" then
			showAnimal(Locale.text("reveal.fused"), event.species, event.stars)
		elseif event.type == "seed" then
			hud:notice(Locale.text("notice.seedDrop", { seed = Locale.text(`seed.{event.seed}`) }))
			-- L'animation seulement si la graine tombe sur la planète affichée.
			if current and event.visit == (ClientState.visit ~= nil) then
				current:seedFall(event.tile)
			end
		elseif event.type == "planted" then
			hud:notice(Locale.text("notice.planted", { rarity = Locale.text(`rarity.{event.kind}`) }))
		elseif current then
			if event.type == "tile" then
				current:addTile(event.tile)
			elseif event.type == "leaf" then
				current:addLeaf(event.id, event.up)
			elseif event.type == "leafGone" then
				current:removeLeaf(event.id)
			elseif event.type == "animal" then
				current.animals:move(event.index, event.from, event.to, event.duration)
			elseif event.type == "pile" then
				current:setPile(event.id, event.up, event.amount)
			elseif event.type == "pileGone" then
				current:removePile(event.id)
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

-- L'arbre le plus proche du joueur, celui qu'on propose d'enlever.
local function updateRemoval(current: PlanetView.PlanetView, character: PlanetCharacter.PlanetCharacter?)
	removeTarget = nil
	if removing and character then
		local best = REMOVE_REACH
		for _, tree in current.trees do
			local up = CubeSphere.center(tree.tile, current.surface.tilesPerEdge)
			local distance = current.surface:distance(up, character.state.up)
			if distance <= best then
				removeTarget, best = tree, distance
			end
		end
	end
	current:markTree(if removeTarget then removeTarget.tile else nil)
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

local function contextButtons(): { Hud.ContextButton }
	local green = Color3.fromRGB(72, 190, 90)
	local grey = Color3.fromRGB(110, 106, 130)
	local red = Color3.fromRGB(220, 80, 80)
	local buttons: { Hud.ContextButton } = {}
	local current = placing
	if current then
		local tree = current.action ~= "placeMachine"
		table.insert(buttons, {
			text = Locale.text(if tree then "button.plant" else "button.place"),
			color = if placeTile then green else grey,
			run = function()
				if placing and placeTile then
					ClientState.send(placing.action, placing.item, placeTile)
					placing = nil
				end
			end,
		})
		table.insert(buttons, { text = Locale.text("button.cancel"), color = red, run = stopActions })
	elseif removing then
		local target = removeTarget
		local confirming = target ~= nil and confirmRemove == target.id
		table.insert(buttons, {
			text = if confirming
				then Locale.text("button.destroy")
				elseif target then `{Locale.text("button.remove")} : {Locale.text(`tree.{target.kind}`)}`
				else Locale.text("button.remove"),
			color = if not target then grey elseif confirming then red else green,
			run = function()
				if not target then
					return
				end
				-- Un arbre basique est détruit : on demande de confirmer.
				if target.kind == "basic" and confirmRemove ~= target.id then
					confirmRemove = target.id
					return
				end
				confirmRemove = nil
				ClientState.send("removeTree", target.id)
			end,
		})
		table.insert(buttons, { text = Locale.text("button.stop"), color = grey, run = stopActions })
	end
	return buttons
end

local advice: Tutorial.Advice = { text = nil, target = nil, highlight = nil }
local sinceInterface = INTERFACE_INTERVAL
local sinceTrees = 0

local function updateInterface()
	local current = view
	if not (current and ClientState.ready) then
		return
	end
	-- Sur une planète terminée : ni tutoriel, ni machines, ni renaissance.
	local visiting = ClientState.visit ~= nil
	local complete = not visiting and ClientState.placed >= current.surface.totalCount
	advice = Tutorial.advice()
	if visiting or (complete and advice.highlight ~= "trees") then
		advice = { text = nil, target = nil, highlight = nil }
	end
	local busy = placing ~= nil or removing
	hud:hint(if busy then nil else advice.text)

	local canRebirth = complete and PlanetCatalog.Planets[ClientState.data.planet + 1] ~= nil
	hud:sideButtons({
		planet = ClientState.zone == "planet" and not busy,
		machines = not visiting,
		animals = not busy,
		rebirth = canRebirth and not busy,
		highlight = advice.highlight,
	})
	hud:context(contextButtons())

	local humanoid = characterReady and characterReady:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = MovementConfig.WalkSpeed * walkFactor()
	end

	local position = rootPosition()
	-- Un menu de marchand se ferme quand on s'en éloigne.
	local opened = panels:current()
	if opened == "shop" or opened == "planetShop" then
		local merchant = if opened == "shop"
			then WorldConfig.Island.MerchantPosition
			else WorldConfig.Island.PlanetMerchantPosition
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
		updateRemoval(current, controller)
		current.animals:update(frameTime)
		local viewer = workspace.CurrentCamera
		if viewer then
			current:focusTrees(controller.state.up, viewer.CFrame.Position)
		end
	else
		current:setPreview(nil)
		current:markTree(nil)
		local position = rootPosition()
		if ClientState.zone == "island" and position then
			checkPortal(horizontalDistance(position, WorldConfig.portalCFrame(ClientState.slot).Position), "planet")
		end
	end

	sinceTrees += dt
	if sinceTrees >= TREE_INTERVAL then
		sinceTrees = 0
		current:refreshTrees()
	end
	sinceInterface += dt
	if sinceInterface >= INTERFACE_INTERVAL then
		sinceInterface = 0
		updateInterface()
	end
	updateArrow(if placing or removing then nil else advice.target)
end)
