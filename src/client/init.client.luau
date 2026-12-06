--!strict
-- Point d'entrée du client : affiche le monde et l'interface d'après ce que le serveur
-- envoie, déplace le personnage sur sa planète et le rend à Roblox sur l'île.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraConfig = require(Shared.Config.CameraConfig)
local CreatureConfig = require(Shared.Config.CreatureConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local EventConfig = require(Shared.Config.EventConfig)
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local SphereMath = require(Shared.Planet.SphereMath)
local RebirthTree = require(Shared.Game.RebirthTree)
local Autopilot = require(Shared.Game.Autopilot)
local Economy = require(Shared.Game.Economy)
local FriendBonus = require(Shared.Game.FriendBonus)
local Guests = require(Shared.Game.Guests)
local Loot = require(Shared.Game.Loot)
local Observatory = require(Shared.Game.Observatory)
local PlanetSim = require(Shared.Game.PlanetSim)
local SimCore = require(Shared.Game.SimCore)
local PlayerData = require(Shared.Game.PlayerData)
local RelicConfig = require(Shared.Config.RelicConfig)
local Relics = require(Shared.Game.Relics)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)
local Turbo = require(Shared.Game.Turbo)
local Unlocks = require(Shared.Game.Unlocks)
local Daily = require(Shared.Game.Daily)
local Collection = require(Shared.Game.Collection)
local CollectionConfig = require(Shared.Config.CollectionConfig)

Locale.setLanguage(LocalizationService.RobloxLocaleId)

-- Aide de test : le mode turbo réglé par le serveur (Studio seulement, voir Turbo).
if RunService:IsStudio() then
	local function applyTurbo()
		Turbo.set(ReplicatedStorage:GetAttribute("TestTurbo"))
	end
	ReplicatedStorage:GetAttributeChangedSignal("TestTurbo"):Connect(applyTurbo)
	applyTurbo()
end

local Audio = require(script.Audio)
local CameraInput = require(script.CameraInput)
local ClientState = require(script.ClientState)
local Effects = require(script.Effects)
local GraphicsQuality = require(script.GraphicsQuality)
local MoveInput = require(script.MoveInput)
local PlanetCamera = require(script.PlanetCamera)
local PlanetCharacter = require(script.PlanetCharacter)
local AutoMenu = require(script.UI.AutoMenu)
local AutoUnlock = require(script.UI.AutoUnlock)
local Card = require(script.UI.Card)
local EggScreen = require(script.UI.EggScreen)
local FriendBadge = require(script.UI.FriendBadge)
local BonusBar = require(script.UI.BonusBar)
local CometBanner = require(script.UI.CometBanner)
local EventBanner = require(script.UI.EventBanner)
local Hud = require(script.UI.Hud)
local Kit = require(script.UI.Kit)
local Panels = require(script.UI.Panels)
local SeedBar = require(script.UI.SeedBar)
local Tutorial = require(script.UI.Tutorial)
local CometSky = require(script.World.CometSky)
local CometView = require(script.World.CometView)
local DistantPlanets = require(script.World.DistantPlanets)
local EventView = require(script.World.EventView)
local IslandMeshes = require(script.World.IslandMeshes)
local IslandView = require(script.World.IslandView)
local LeaderboardView = require(script.World.LeaderboardView)
local NightSky = require(script.World.NightSky)
local Models = require(script.World.Models)
local ObservatoryView = require(script.World.ObservatoryView)
local PetFollowers = require(script.World.PetFollowers)
local PlanetView = require(script.World.PlanetView)
local RecordView = require(script.World.RecordView)
local RelicModels = require(script.World.RelicModels)
local StandView = require(script.World.StandView)
local BoardView = require(script.World.BoardView)
local TravelerView = require(script.World.TravelerView)
local Window = require(script.UI.Window)
local RebirthTreeView = require(script.World.RebirthTreeView)
local PlanetShopPage = require(script.UI.Pages.PlanetShopPage)
local SkyShopPage = require(script.UI.Pages.SkyShopPage)
local DailyPage = require(script.UI.Pages.DailyPage)
local BookPage = require(script.UI.Pages.BookPage)
local StorePage = require(script.UI.Pages.StorePage)

local MAX_FRAME_TIME = 0.1 -- au-delà, le jeu ralentit au lieu de faire un grand saut
local INTERFACE_INTERVAL = 0.2
local OFFLINE_CARD_DELAY = 1 -- le temps que l'écran de l'œuf s'ouvre
local TREE_INTERVAL = 1 -- les niveaux des arbres changent lentement
local PLACE_AHEAD = 8.5 -- distance devant le joueur où l'on pose un objet
local REMOVE_REACH = 9 -- distance à laquelle on désigne l'arbre à enlever
local PORTAL_REARM = 1.5
local TRAVEL_RETRY = 0.4
local REVEAL_SECONDS = 4
local ARRIVAL_SOUND_DELAY = 1.1 -- après le bruit de fusée du décollage
-- Une créature attrapée : un « pop » plus aigu pour les rares.
local CATCH_PITCH: { [string]: number } = { golden = 1.25, rainbow = 1.5 }
local COMBO_PITCH = 0.08 -- et un peu plus aigu à chaque palier de combo

local localPlayer = Players.LocalPlayer

-- La fenêtre de discussion passe en bas pour laisser la place aux ressources.
local chatWindow = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
if chatWindow then
	chatWindow.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

-- Ce que le joueur est en train de poser : l'action envoyée et son premier argument ; `key` :
-- la case choisie dans la barre de graines.
type Placing = { action: string, item: any, radius: number, key: string? }

local view: PlanetView.PlanetView? = nil
local controller: PlanetCharacter.PlanetCharacter? = nil
local characterReady: Model? = nil
local placing: Placing? = nil
local placeTile: number? = nil
local removing = false
local removeTarget: PlayerData.Tree? = nil
local confirmRemove: number? = nil -- arbre basique dont la destruction attend un second appui
-- Par destination : vrai une fois que le joueur s'est éloigné du portail qui y mène.
local portalArmed: { [string]: boolean } = {}
local shownZone: string? = nil -- zone affichée en dernier
local shownScene: string? = nil -- et, en visite, laquelle des images reçues
local generation = 0
-- En visite chez un autre : sa planète, dessinée à la place de la sienne.
local guestView: PlanetView.PlanetView? = nil
local guestSerial = 0
local controlled: PlanetView.PlanetView? = nil -- planète sous les pieds du personnage

local moveInput = MoveInput.new()
local camera = PlanetCamera.new(CameraInput.new())
local distant = DistantPlanets.new()
local pets = PetFollowers.new()
local observatory = ObservatoryView.new()
local arrow = Models.arrow()
local card = Card.new()
local eggScreen = EggScreen.new()
task.spawn(LeaderboardView.start) -- le classement de l'île, dès que l'île est là
task.spawn(RecordView.start) -- et les statues des records de la semaine
-- La pluie de comètes : mes comètes sur l'île (moi seul les vois) et le bandeau d'annonce.
local cometFolder = Instance.new("Folder")
cometFolder.Name = "MyComets"
cometFolder.Parent = workspace
local comets = CometView.new(cometFolder)
local cometSky = CometSky.new(cometFolder)
-- Le ciel de tous les jours, derrière le décor des comètes.
local nightSky = NightSky.new(cometFolder)
nightSky:setLow(GraphicsQuality.low())
-- Le voyageur du ciel : un engin passe près de moi, un appui dessus donne un bonus.
local travelerView = TravelerView.new(cometFolder)
local cometBanner = CometBanner.new(function()
	ClientState.send("goIsland")
end)
local cometsAsked = false
-- Les événements des planètes : le mien, et celui de la personne que je visite.
local myEvent = EventView.new(true)
local theirEvent = EventView.new(false)
local eventBanner = EventBanner.new(function()
	ClientState.send("goEvent")
end)
local cometsOn = false -- le bandeau des comètes est affiché
-- Ce qui concerne un événement de planète ; vrai si c'en est un.
local EVENT_TYPES = {
	planetEvent = true,
	bossHit = true,
	eventPiece = true,
	eventGone = true,
	eventHeat = true,
	eventTide = true,
	eventNote = true,
	bossAim = true,
	bossSlam = true,
	planetEventEnd = true,
}
local function eventNews(shown: EventView.EventView, event: any): boolean
	if not EVENT_TYPES[event.type] then
		return false
	end
	local before = shown.state
	shown:handle(event)
	if event.type == "planetEvent" and (not before or before.id ~= event.event.id) then
		Audio.play("arrival")
	elseif event.type == "eventGone" and event.caught then
		Audio.play("pop", 1.2)
	elseif event.type == "bossHit" and event.hp <= 0 and before and before.name == "pinata" then
		Audio.play("pop", 0.7) -- elle éclate
	elseif event.type == "bossAim" then
		Audio.play("knock", 0.7) -- attention !
	elseif event.type == "bossSlam" then
		Audio.play("knock", if event.hit then 0.45 else 0.9)
	elseif event.type == "eventHeat" and event.heat > 1 then
		Audio.play("pop", 0.6 + event.heat * 0.2) -- de plus en plus aigu en approchant
	elseif event.type == "eventTide" then
		Audio.play("arrival", if event.high then 0.7 else 1.3) -- la vague arrive, ou repart
	elseif event.type == "eventNote" then
		if event.what == "bad" then
			Audio.play("knock", 0.5)
		elseif event.what == "round" then
			Audio.play("rare")
		elseif event.crystal then
			Audio.play("pop", EventConfig.Crystals.Pitches[event.crystal] or 1) -- la note du cristal
		end
	elseif event.type == "planetEventEnd" and event.won then
		Audio.play("rare")
		Effects.confetti()
	end
	return true
end
-- Les bonus en cours, en petit en bas de l'écran (amis, boost, pluie dorée, pass).
local bonusBar = BonusBar.new()
-- Bonus d'amis : les amis présents (le serveur les compte) et la pastille qui les montre.
local friendBadge = FriendBadge.new(bonusBar)
local friendCount = 0
-- Voyage rapide entre l'île, l'observatoire et sa planète (le serveur vérifie et déplace).
local function stopActions()
	placing = nil
	removing = false
	removeTarget = nil
	confirmRemove = nil
end

local function startPlacing(action: string, item: any, radius: number, key: string?)
	stopActions()
	placing = { action = action, item = item, radius = radius, key = key }
end

local treeRadius = GameConfig.Tree.Kinds.basic.Obstacle

-- Toutes les places d'arbres sont prises, là où le joueur plante.
local function treesFull(): boolean
	local _, trees = ClientState.plot()
	return #trees >= Economy.treeLimit(ClientState.data)
end

local panels: Panels.Panels
panels = Panels.new({
	placeMachine = function(id)
		for _, machine in ClientState.data.machines do
			if machine.id == id then
				startPlacing("placeMachine", id, GameConfig.Machines[machine.kind].Obstacle)
			end
		end
	end,
	plantSeed = function(seed)
		if treesFull() then
			stopActions()
			panels:openPlantExtra(seed)
		else
			startPlacing("plantSeed", seed, treeRadius)
		end
	end,
	plantTree = function(id, kind)
		startPlacing("plantTree", id, GameConfig.Tree.Kinds[kind].Obstacle)
	end,
	removeTrees = function()
		stopActions()
		removing = true
	end,
})

-- La barre de graines : toucher une case choisit quoi planter (la toucher encore : arrêter).
local seedBar = SeedBar.new(function(entry)
	if placing and placing.key == entry.key then
		stopActions()
	elseif entry.stored then
		startPlacing("plantTree", entry.stored, GameConfig.Tree.Kinds[entry.kind :: string].Obstacle, entry.key)
	elseif treesFull() then
		stopActions()
		panels:openPlantExtra(entry.seed :: string)
	else
		startPlacing("plantSeed", entry.seed, treeRadius, entry.key)
	end
end, function()
	stopActions()
	ClientState.send("plantAll")
end)

-- Mode Auto : le personnage marche tout seul (voir Autopilot). Attraper les créatures se
-- débloque une fois pour toutes en aimant le jeu et en le mettant en favori (voir AutoUnlock) ;
-- le pass « auto » ouvre tous les modes.
local autoOn = false
local autoMode = Autopilot.FreeMode -- ce qu'il fait (voir Autopilot.Modes), choisi dans la fenêtre du mode Auto
local autoMenu: AutoMenu.AutoMenu
local autoSent = false -- débloqué ici, en attendant que le serveur l'enregistre
local pilot = Autopilot.new()
local autoCenters: { [number]: Vector3 } = {}
local autoCentersOf: PlanetView.PlanetView? = nil
local autoForbidden: { Autopilot.Obstacle } = {}
local autoCreatures: { [number]: Vector3 } = {}

local function autoUnlocked(): boolean
	return autoSent or ClientState.data.autoUnlocked == true
end

local function autoPass(): boolean
	return Store.owns(ClientState.data, "auto")
end

local autoUnlock = AutoUnlock.new(function()
	autoSent = true
	autoOn = true
	autoMode = Autopilot.FreeMode
	ClientState.send("unlockAuto")
end)

-- Ce que le pilote doit savoir de sa planète : feuilles, emplacements vides, composteurs, sac.
local function autoWorld(floor: PlanetView.PlanetView, up: Vector3): Autopilot.World
	if autoCentersOf ~= floor then
		autoCentersOf = floor
		table.clear(autoCenters)
		autoForbidden = PlanetSim.autoForbidden(floor.index)
	end
	local n = floor.surface.tilesPerEdge
	local function center(tile: number): Vector3
		local found = autoCenters[tile]
		if not found then
			found = CubeSphere.center(tile, n)
			autoCenters[tile] = found
		end
		return found
	end
	local frontier: { Autopilot.Spot } = {}
	for tile in floor.surface.frontier do
		table.insert(frontier, { id = tile, up = center(tile) })
	end
	local composters: { Autopilot.Spot } = {}
	for _, machine in floor.machines do
		if machine.tile ~= 0 and SimCore.isComposter(machine.kind) then
			table.insert(composters, { id = machine.id, up = center(machine.tile) })
		end
	end
	floor.creatures:positions(autoCreatures)
	local data = ClientState.data
	return {
		up = up,
		radius = floor.surface.radius,
		mode = autoMode,
		leaves = floor.leaves,
		creatures = autoCreatures,
		frontier = frontier,
		composters = composters,
		obstacles = floor.surface.obstacles,
		forbidden = autoForbidden,
		bag = data.leaves,
		capacity = Economy.bagCapacity(data),
		blocks = data.blocks,
	}
end

-- Ce que rapporte une absence : au premier animal, puis par la pastille lune.
local function offlineHelp(): Card.Content
	local data = ClientState.data
	return {
		title = Locale.text("offline.help.title"),
		name = Locale.text("offline.help.name"),
		color = Color3.fromRGB(150, 190, 255),
		schema = {
			{ icon = "offline", color = Color3.fromRGB(150, 190, 255), text = Locale.text("offline.help.leave") },
			{ icon = "animals", color = Color3.fromRGB(200, 140, 250), text = Locale.text("offline.help.work") },
			{ icon = "coins", color = Kit.Colors.Coins, text = Locale.text("offline.help.back") },
		},
		body = Locale.text("offline.help.body", {
			n = math.floor(Economy.offlineEfficiency(data) * 100 + 0.5),
			h = Store.offlineSeconds(data) // 3600,
		}),
		tag = "offline",
	}
end

local hud: Hud.Hud
hud = Hud.new(bonusBar, {
	offline = function()
		card:close("offline")
		card:show(offlineHelp())
	end,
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
	reborn = function()
		stopActions()
		panels:openRebirthRun()
	end,
	settings = function()
		stopActions()
		panels:openSettings()
	end,
	stats = function()
		stopActions()
		panels:openStats()
	end,
	daily = function()
		stopActions()
		panels:openDaily()
	end,
	book = function()
		stopActions()
		panels:openBook()
	end,
	store = function()
		stopActions()
		panels:openStore()
	end,
	auto = function()
		autoUnlock:close() -- les deux fenêtres sont au même endroit
		autoMenu:open(if autoOn then autoMode else nil, autoUnlocked(), autoPass())
	end,
	travel = function(place: string)
		stopActions()
		ClientState.send("travelTo", place)
	end,
})

-- Le Sommaire : sa pastille est toujours là, en bas à droite.
bonusBar:pin("guide", Color3.fromRGB(130, 200, 255), Locale.text("guide.button"), function()
	stopActions()
	panels:openGuide()
end)

-- Un mode choisi dans la fenêtre du mode Auto, ou nil : arrêté.
autoMenu = AutoMenu.new(function(mode: string?)
	pilot = Autopilot.new()
	autoOn = mode ~= nil
	if mode then
		autoMode = mode
		hud:notice(Locale.text("auto.notice.mode", { mode = Locale.text(`auto.mode.{mode}`) }))
	else
		hud:notice(Locale.text("auto.notice.off"))
	end
	hud:auto(if autoOn then "on" elseif autoUnlocked() or autoPass() then "off" else "locked")
end, function()
	autoUnlock:open()
end)

-- La compétence Bottes et son amélioration accélèrent la marche, sur la planète comme sur l'île.
local function walkFactor(): number
	return Economy.walkFactor(ClientState.data)
end

local function stopController()
	if controller then
		controller:destroy()
		controller = nil
	end
end

-- La planète où marche le joueur : la sienne, celle qu'il visite chez un autre, ou aucune.
local function ground(): PlanetView.PlanetView?
	local guest = ClientState.guest
	if ClientState.zone == "planet" then
		return view
	elseif ClientState.zone == "guest" and guest and guest.place == "planet" then
		return guestView
	end
	return nil
end

-- Prend le personnage en main sur la planète, quand tout est prêt.
local function startController()
	local character = characterReady
	local current = ground()
	if controller and controlled ~= current then
		stopController()
	end
	if controller or not (character and current) then
		return
	end
	local created = PlanetCharacter.new(character, current, walkFactor)
	if created then
		controller = created
		controlled = current
		table.clear(portalArmed)
		camera:reset(created.state, current.surface.radius, current.center)
	end
end

-- Pose le personnage hors de sa planète (île ou observatoire) et rend la caméra à Roblox,
-- `height` studs au-dessus de lui, tournée vers un point `aim` studs au-dessus de lui.
local function teleport(arrival: CFrame, height: number, aim: number)
	local character = characterReady
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local currentCamera = workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and humanoid and currentCamera) then
		return
	end
	root.CFrame = arrival
	root.AssemblyLinearVelocity = Vector3.zero
	currentCamera.CameraType = Enum.CameraType.Custom
	currentCamera.CameraSubject = humanoid
	currentCamera.FieldOfView = CameraConfig.FieldOfView
	local behind = (arrival * CFrame.new(0, height, 15)).Position
	currentCamera.CFrame = CFrame.lookAt(behind, arrival.Position + Vector3.yAxis * aim)
	table.clear(portalArmed)
end

-- L'observatoire regardé : le sien, ou celui d'un joueur qu'on visite.
type Sky = {
	own: boolean,
	slot: number,
	data: PlayerData.Data,
	planets: { { planet: number, trees: { PlayerData.Tree } } },
	receivedAt: number,
	clock: () -> number,
	current: PlanetView.PlanetView, -- sa planète en cours, pour ses tuiles et ses arbres
}

local function sky(): Sky?
	local guest = ClientState.guest
	local current = view
	local visited = guestView
	if ClientState.zone == "observatory" and current then
		return {
			own = true,
			slot = ClientState.slot,
			data = ClientState.data,
			planets = ClientState.observatory,
			receivedAt = ClientState.observatoryAt,
			clock = ClientState.clock,
			current = current,
		}
	elseif ClientState.zone == "guest" and guest and guest.place == "observatory" and visited then
		return {
			own = false,
			slot = guest.slot,
			data = guest.data,
			planets = guest.observatory,
			receivedAt = guest.observatoryAt,
			clock = function()
				return ClientState.guestClock(guest)
			end,
			current = visited,
		}
	end
	return nil
end

-- Les socles de l'observatoire et les reliques qu'ils portent.
local function showPedestals()
	local shown = sky()
	if not shown then
		return
	end
	local data = shown.data
	local open: { number } = {}
	local placed: { [number]: ObservatoryView.Placed } = {}
	for _, past in data.history do
		if Relics.hasPedestal(data, past.planet) then
			table.insert(open, past.planet)
			local key = Relics.on(data, past.planet)
			if key then
				placed[past.planet] = { key = key, level = Relics.level(data, key) }
			end
		end
	end
	table.sort(open)
	observatory:pedestals(open, placed)
end

-- Les planètes du ciel de l'observatoire, toutes d'un coup : les terminées telles que le serveur
-- les envoie, celle en cours telle qu'elle est dessinée ici.
local function showSky()
	local shown = sky()
	if not shown or (shown.own and ClientState.visit) then
		return -- on quitte une planète terminée : l'image de celle en cours arrive juste après
	end
	local current = shown.current
	local finished: { [number]: { PlayerData.Tree } } = {}
	for _, past in shown.planets do
		finished[past.planet] = past.trees
	end
	local planets: { ObservatoryView.Planet } = {}
	for _, entry in Observatory.entries(shown.data.planet, shown.planets) do
		local name = Locale.planetName(entry.planet)
		local tiles: { number }? = nil
		if not entry.finished then
			local placed = {}
			for tile in current.surface.placed do
				table.insert(placed, tile)
			end
			tiles = placed
			name = Locale.text("observatory.label.current", { planet = name })
		end
		table.insert(planets, {
			planet = entry.planet,
			finished = entry.finished,
			tiles = tiles,
			trees = if entry.finished then finished[entry.planet] else current.trees,
			label = name,
		})
	end
	observatory:show(shown.slot, planets, shown.clock())
	showPedestals()
end

local function applyZone()
	local current = view
	if not current then
		return
	end
	local zone = ClientState.zone
	local guest = ClientState.guest
	if zone == "guest" and not guest then
		return -- l'image de celui qu'on visite n'est pas encore là
	end
	local scene = if zone == "guest" then `guest{guestSerial}` else zone
	local arrived = scene ~= shownScene
	local from = shownZone
	shownZone, shownScene = zone, scene
	stopActions()
	panels:close()
	if zone ~= "guest" and guestView then
		stopController()
		guestView:destroy()
		guestView = nil
	end
	if arrived then
		travelerView:clear() -- il passait là où l'on n'est plus
		hud:refresh() -- la barre dit chez qui l'on est
		if from ~= nil then
			Audio.play("teleport") -- un voyage (pas l'arrivée dans la partie)
		end
	end
	local shown = sky()
	if not shown or arrived then
		card:close("observatory")
		observatory:hide()
	end
	local floor = ground()
	current:setVisible(zone == "planet")
	if guestView then
		guestView:setVisible(floor == guestView)
	end
	if floor then
		distant:hide(if guest then guest.slot else ClientState.slot)
		startController()
		return
	end
	stopController()
	if shown then
		distant:hideAll()
		showSky()
		if arrived then
			-- Le regard passe presque à l'horizontale, vers les planètes.
			teleport(ObservatoryView.arrival(shown.slot), 5, 3)
			-- Dès la première planète terminée, il y a des socles à toucher.
			local pedestals = shown.own and #shown.data.history > 0
			hud:notice(
				if guest
					then Locale.text("observatory.hint.guest", { name = guest.owner })
					else Locale.text(if pedestals then "observatory.hint.relics" else "observatory.hint")
			)
		end
	elseif zone == "island" then
		distant:hide(nil)
		if arrived then
			teleport(IslandView.arrival(), 8, 0)
		end
	end
end

-- Qualité changée dans les paramètres : les planètes se redessinent d'elles-mêmes (voir
-- PlanetRenderer), le ciel de l'observatoire est redessiné ici.
GraphicsQuality.changed:Connect(function()
	nightSky:setLow(GraphicsQuality.low())
	if sky() and not ground() then
		showSky()
	end
end)

-- La fiche d'une planète touchée dans le ciel.
local function showPlanetCard(planet: number)
	local shown = sky()
	if not shown then
		return
	end
	local data = shown.data
	local kind = PlanetCatalog.get(planet)
	local name = Locale.planetName(planet)
	local perk = Locale.perkLine(planet)
	for _, past in shown.planets do
		if past.planet == planet then
			local perHour = Observatory.perHour(data, planet, past.trees, shown.clock())
			local lines = {
				Locale.text("observatory.rate", { n = Locale.number(math.floor(perHour + 0.5)) }),
			}
			-- Seules les premières planètes ont un socle.
			if Relics.hasPedestal(data, planet) then
				local relic = Relics.on(data, planet)
				table.insert(
					lines,
					if relic
						then Locale.text("observatory.relic", {
							relic = Locale.relicName(relic, Relics.level(data, relic)),
						})
						else Locale.text("observatory.noRelic")
				)
			end
			if perk then
				table.insert(lines, perk)
			end
			card:show({
				title = name,
				name = Locale.text("observatory.finished"),
				color = kind.Colors.TileLight,
				body = table.concat(lines, "\n"),
				-- Seul le propriétaire peut y aller.
				action = if shown.own
					then {
						text = Locale.text("button.go"),
						run = function()
							ClientState.send("visit", planet)
						end,
					}
					else nil,
				tag = "observatory",
			})
			return
		end
	end
	local current = shown.current
	local guest = ClientState.guest
	if planet == data.planet then
		local placed = if guest then guest.placed else ClientState.placed
		local percent = math.floor(placed / current.surface.totalCount * 100)
		card:show({
			title = name,
			color = kind.Colors.TileLight,
			body = Locale.text("observatory.progress", { percent = percent }) .. (if perk then `\n{perk}` else ""),
			tag = "observatory",
		})
	end
end

local function touchSky(position: Vector2)
	local viewer = workspace.CurrentCamera
	local shown = sky()
	if not shown or not viewer then
		return
	end
	local ray = viewer:ScreenPointToRay(position.X, position.Y)
	-- Les socles passent devant : ils cachent le bas des planètes. Chez un autre, ils ne
	-- s'ouvrent pas.
	local pedestal = if shown.own then observatory:pickPedestal(ray.Origin, ray.Direction) else nil
	if pedestal then
		card:close("observatory")
		panels:openPedestal(pedestal)
		return
	end
	local planet = observatory:pick(ray.Origin, ray.Direction)
	if planet then
		panels:close()
		showPlanetCard(planet)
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
	ClientState.guest = nil
	if view then
		applyZone()
	end
end

local islandReady = false
-- Les structures des œufs et des graines de l'île, et la place de celle dont un menu est ouvert.
local standView: StandView.StandView? = nil
local shopAnchor: Vector3? = nil
-- Structure d'œufs en ouverture automatique (touche T) : un œuf, il se casse, le suivant...
local autoEgg: string? = nil

local function setAutoEgg(tier: string?)
	autoEgg = tier
	if standView then
		standView:setAuto(tier)
	end
end
-- Les panneaux : marchand des planètes et autel au lobby, améliorations dans le ciel.
local upgradeBoard: BoardView.BoardView? = nil
local altarBoard: RebirthTreeView.RebirthTreeView? = nil
local planetShopTab: string? = nil
-- Le panneau des améliorations de la planète, au sol près du portail.
local planetBoardModel: Model? = nil
local planetBoard: BoardView.BoardView? = nil
local altarLock: BoardView.BoardView? = nil -- l'autel, tant que le rebirth est loin

local function lockedPage(titleKey: string, lockKey: string): Window.Page
	return { title = Locale.text(titleKey), rows = { { title = "", detail = Locale.text(lockKey) } } }
end

local function refreshBoards()
	if not ClientState.data or not ClientState.data.machines then
		return
	end
	local island = ClientState.zone == "island"
	-- Fermés tant qu'ils ne servent à rien : une seule ligne dit quand ils s'ouvriront.
	if upgradeBoard then
		upgradeBoard:setVisible(island)
		if island then
			upgradeBoard:show(if Unlocks.planetShop(ClientState.data)
				then PlanetShopPage.page(planetShopTab)
				else lockedPage("planetShop.title", "lock.planetShop"))
		end
	end
	local altarOpen = Unlocks.altar(ClientState.data)
	if altarBoard then
		altarBoard:setVisible(island and altarOpen)
		if island and altarOpen then
			altarBoard:refresh()
		end
	end
	if altarLock then
		altarLock:setVisible(island and not altarOpen)
		if island and not altarOpen then
			altarLock:show(lockedPage("rtree.title", "lock.altar"))
		end
	end
	if planetBoard then
		planetBoard:setVisible(ClientState.zone == "planet")
		planetBoard:show(SkyShopPage.page())
	end
end

-- Niveau d'un arbre et texte de son panneau : ses feuilles, ou, sur une planète terminée, la
-- Poussière d'étoile qu'il apporte.
local function describeTree(
	data: PlayerData.Data,
	visit: { planet: number }?,
	clock: number,
	tree: PlayerData.Tree
): (number, string)
	local level = Economy.levelOf(data, tree, clock)
	if visit then
		return level,
			Locale.text("tree.sign.resource", {
				level = level,
				n = Locale.decimal(Economy.resourceRate(data, visit.planet, { tree }, clock) * 60),
			})
	end
	local text = Locale.text("tree.sign", {
		level = level,
		n = Locale.decimal(Economy.leafRate(tree.kind, level) * Economy.leafSpeed(data)),
	})
	return level, text .. "\n" .. Locale.text("tree.deposit", { n = math.floor(GameConfig.Tree.Kinds[tree.kind].DepositBonus * 100 + 0.5) })
end

local function treeInfo(tree: PlayerData.Tree): (number, string)
	return describeTree(ClientState.data, ClientState.visit, ClientState.clock(), tree)
end

local function showOffline(offline: any)
	local lines = {
		Locale.text("offline.time", {
			time = Locale.duration(offline.seconds),
			n = math.floor(offline.efficiency * 100 + 0.5),
			h = offline.maxSeconds // 3600,
		}),
		Locale.text("offline.coins", { n = Locale.number(offline.coins) }),
	}
	for _, key in { "leaves", "blocks", "tiles" } do
		if offline[key] > 0 then
			table.insert(lines, Locale.text(`offline.{key}`, { n = Locale.number(offline[key]) }))
		end
	end
	if offline.stardust > 0 then
		table.insert(lines, Locale.text("offline.stardust", { n = Locale.number(offline.stardust) }))
	end
	card:show({ title = Locale.text("offline.title"), body = table.concat(lines, "\n") })
end

-- Un nouvel animal (œuf ou achat) ou une fusion.
-- Le son d'une trouvaille : un « pop », et une fanfare à partir d'épique. Vrai si elle brille.
local EPIC_RANK = 3
local function revealSound(rarity: string?): boolean
	local special = rarity ~= nil and Loot.rank(rarity) >= EPIC_RANK
	Audio.play(if special then "rare" else "pop")
	return special
end

local function showAnimal(title: string, species: string, stars: number)
	local role, rarity = Loot.parseSpecies(species)
	card:show({
		title = title,
		name = Locale.animalName(PlayerData.animalKey(species, stars)),
		color = LootConfig.RarityColors[rarity :: string],
		body = `{Locale.text(`rarity.{rarity}`)} · {Locale.text(`role.{role}`)}\n{Locale.text(`role.{role}.desc`)}`,
		seconds = REVEAL_SECONDS,
		shine = revealSound(rarity),
	})
end

-- Les œufs ouverts à une structure : l'écran d'ouverture, au premier plan.
local function openScreen(stands: StandView.StandView, tier: string, title: string, event: any)
	local animals = {}
	for _, species in (event.all or { event.species }) :: { string } do
		local role, rarity = Loot.parseSpecies(species)
		table.insert(animals, {
			species = species,
			name = Locale.animalName(PlayerData.animalKey(species, 0)),
			color = LootConfig.RarityColors[rarity :: string],
			body = `{Locale.text(`rarity.{rarity}`)} · {Locale.text(`role.{role}`)}\n{Locale.text(`role.{role}.desc`)}`,
		})
	end
	local _, best = Loot.parseSpecies(event.species)
	local shell, accent = stands:eggColors(tier)
	eggScreen:play({
		title = if #animals > 1 then Locale.text("reveal.batch", { n = #animals }) else title,
		animals = animals,
		shell = shell,
		accent = accent,
		color = LootConfig.RarityColors[best :: string],
		reveal = function(): boolean
			Audio.play("hatch")
			return revealSound(best)
		end,
		auto = {
			running = function(): boolean
				return autoEgg == tier
			end,
			stop = function()
				setAutoEgg(nil)
			end,
			next = function()
				if ClientState.zone == "island" and not ClientState.restricted then
					ClientState.send("buyEgg", tier, 1)
				else
					setAutoEgg(nil)
					eggScreen:close()
				end
			end,
		},
	})
end

-- Une relique reçue : tombée du recyclage, ou offerte par une planète terminée.
local function showRelic(event: any)
	local data = ClientState.data
	local key: string = event.key
	local title = if event.planet
		then Locale.text("relic.reward", {
			planet = Locale.planetName(event.planet),
		})
		else Locale.text(if event.level == 1 then "relic.new" else "relic.stronger")
	Audio.play("rare")
	local hint = if Relics.placedOn(data, key)
		then "relic.hint.active"
		elseif #data.history == 0 then "relic.hint.later"
		else "relic.hint.place"
	card:queue({
		title = title,
		name = Locale.text(`relic.{key}`),
		color = (Relics.get(key) :: any).Color,
		shine = true,
		preview = RelicModels.create(key),
		body = table.concat({
			Locale.relicBonus(key, Relics.bonusAt(event.level)),
			`{Locale.text("relic.level", { level = event.level, max = RelicConfig.MaxLevel })} {string.rep("★", event.level)}`,
			Locale.text(hint),
		}, "\n"),
	})
end

-- L'arrivée sur une planète générée : son nom, un de ses arbres et son atout.
local function showArrival(planet: number)
	local kind = PlanetCatalog.get(planet)
	local tree = Models.tree(CFrame.identity, kind, "basic", 0.3)
	tree.WorldPivot = CFrame.new((tree:GetBoundingBox()).Position)
	card:queue({
		title = Locale.text("perk.title"),
		name = Locale.planetName(planet),
		color = kind.Colors.Foliage,
		preview = tree,
		body = `{Locale.perkLine(planet)}\n{Locale.text("perk.hint")}`,
	})
end

-- Au premier décollage : d'où vient la Poussière d'étoile et à quoi elle sert.
local function showStardust()
	card:queue({
		title = Locale.text("stardust.title"),
		name = Locale.text("resource.stardust"),
		color = Kit.Colors.Stardust,
		schema = {
			{ icon = "trees", color = Kit.Colors.Green, text = Locale.text("stardust.trees") },
			{ icon = "stardust", color = Kit.Colors.Stardust, text = Locale.text("stardust.dust") },
			{ icon = "store", color = Kit.Colors.Orange, text = Locale.text("stardust.shop") },
		},
		body = Locale.text("stardust.body"),
	})
end

-- La présentation d'un système qui vient de s'ouvrir (clés `intro.<key>.…`).
local function showIntro(key: string, color: Color3)
	card:queue({
		title = Locale.text(`intro.{key}.title`),
		name = Locale.text(`intro.{key}.name`),
		color = color,
		body = Locale.text(`intro.{key}.body`),
	})
end

-- Dessine en détail la planète montrée par une image du serveur : la sienne ou celle d'un
-- autre.
local function drawPlanet(
	shown: any,
	hopper: number,
	info: (tree: PlayerData.Tree) -> (number, string),
	portalKey: string
): PlanetView.PlanetView
	local visit = shown.visit
	local planet = if visit then visit.planet else shown.planet
	local tiles = shown.tiles
	if visit then
		-- Une planète terminée est entière.
		tiles = {}
		for tile = 1, CubeSphere.tileCount(PlanetCatalog.get(planet).TilesPerEdge) do
			table.insert(tiles, tile)
		end
	end
	local created = PlanetView.new(
		planet,
		WorldConfig.planetCenter(shown.slot),
		tiles,
		if visit then visit.trees else shown.trees,
		if visit then {} else shown.machines,
		info,
		portalKey
	)
	if not visit then
		for _, leaf in shown.leaves do
			created:addLeaf(leaf.id, leaf.up, leaf.value)
		end
	end
	created.animals:set(shown.animals)
	if not visit then
		created.creatures:set(shown.creatures or {})
	end
	created:setQueue(hopper)
	return created
end

-- Le panneau des améliorations de la planète dessinée : au sol, près du portail, tourné vers le
-- départ. On touche ses boutons directement.
local function placePlanetBoard(current: PlanetView.PlanetView)
	if planetBoardModel then
		planetBoardModel:Destroy()
		planetBoardModel = nil
	end
	if planetBoard then
		planetBoard:destroy()
		planetBoard = nil
	end
	local kind = PlanetCatalog.get(current.index)
	local n = kind.TilesPerEdge
	local up = CubeSphere.center(CubeSphere.refId(kind.Board, n), n)
	local spawn = CubeSphere.center(CubeSphere.refId(kind.Spawn, n), n)
	local base = current:frame(up, spawn - up)
	local model = Instance.new("Model")
	model.Name = "PlanetBoard"
	local function block(size: Vector3, cframe: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CastShadow = false
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Parent = model
		return part
	end
	local night, gold = Color3.fromRGB(42, 46, 100), Color3.fromRGB(255, 205, 70)
	for _, x in { -5.6, 5.6 } do
		block(Vector3.new(0.7, 9.5, 0.7), base * CFrame.new(x, 4.75, 0.4), night)
	end
	block(Vector3.new(12, 8.2, 0.5), base * CFrame.new(0, 6, 0.4), night)
	block(Vector3.new(12.4, 0.4, 0.8), base * CFrame.new(0, 10.2, 0.4), gold).Material = Enum.Material.Neon
	local screen = block(Vector3.new(11.4, 7.6, 0.1), base * CFrame.new(0, 6, 0.1), Color3.fromRGB(30, 26, 56))
	screen.Name = "Screen"
	model.Parent = workspace
	planetBoardModel = model
	planetBoard = BoardView.new(screen, nil, 0.05, 75)
	refreshBoards()
end

local function buildPlanet(snapshot: any)
	stopController()
	stopActions()
	if view then
		view:destroy()
	end
	view = drawPlanet(
		snapshot,
		snapshot.economy.hopper,
		treeInfo,
		if snapshot.visit then "sign.toObservatory" else "sign.toIsland"
	)
	if not snapshot.visit and ClientState.data then
		view:setRate(Economy.compostRate(ClientState.data))
	end
	placePlanetBoard(view :: PlanetView.PlanetView)

	if not islandReady then
		islandReady = true
		task.spawn(function()
			local function standAt(kind: string, tier: string): Vector3
				for index, stand in WorldConfig.Island.Stands do
					if stand.Kind == kind and stand.Tier == tier then
						return WorldConfig.standCFrame(index).Position
					end
				end
				return WorldConfig.Island.MerchantPosition
			end
			-- Œufs : pas d'ouverture tant que le précédent n'est pas cassé.
			local function openEggs(tier: string, count: number): boolean
				if ClientState.zone ~= "island" or ClientState.restricted then
					return false
				end
				if eggScreen:busy() then
					return false
				end
				ClientState.send("buyEgg", tier, count)
				return true
			end
			standView = StandView.setup({
				open = function(kind, tier)
					if ClientState.zone ~= "island" then
						return
					end
					stopActions()
					if kind == "void" then
						panels:openStore("void")
					elseif ClientState.restricted then
						shopAnchor = standAt(kind, tier)
						panels:openStand(kind)
					elseif kind == "egg" then
						setAutoEgg(nil)
						openEggs(tier, 1)
					else
						ClientState.send("buySeed", tier)
					end
				end,
				odds = function(kind, tier)
					if ClientState.zone == "island" then
						stopActions()
						shopAnchor = standAt(kind, tier)
						panels:openOdds({ egg = kind == "egg", tier = tier })
					end
				end,
				buyMax = function(kind, tier)
					if ClientState.zone == "island" and not ClientState.restricted and kind == "seed" then
						stopActions()
						if Store.owns(ClientState.data, "seedMax") then
							ClientState.send("buyMax", "buySeed", tier)
						else
							panels:openStore() -- sans le pass : la boutique, où il est en vente
						end
					end
				end,
				batch = function(kind, tier)
					if ClientState.zone ~= "island" or ClientState.restricted then
						return
					end
					stopActions()
					if kind == "egg" then
						setAutoEgg(nil)
						openEggs(tier, LootConfig.Batch)
					else
						ClientState.send("buySeed", tier, LootConfig.Batch)
					end
				end,
				auto = function(tier)
					stopActions()
					if autoEgg == tier then
						setAutoEgg(nil)
					elseif ClientState.zone == "island" and not ClientState.restricted then
						if not Store.owns(ClientState.data, "autoEggs") then
							panels:openStore() -- sans le pass : la boutique, où il est en vente
							return
						end
						setAutoEgg(tier)
						openEggs(tier, 1) -- si un œuf se casse déjà, la suite part après lui
					end
				end,
				left = function(kind, tier)
					if kind == "egg" and autoEgg == tier then
						setAutoEgg(nil)
					end
				end,
			})
			standView:refresh()
		end)
		observatory:decorate(snapshot.slot)
		task.spawn(IslandView.setup, snapshot.slot)
		task.spawn(IslandMeshes.start)
		-- Les deux panneaux du lobby : on touche leurs boutons directement.
		task.spawn(function()
			local island = workspace:WaitForChild("Island")
			local upgrade = island:WaitForChild("UpgradeBoard"):WaitForChild("Screen") :: BasePart
			local altar = island:WaitForChild("AltarBoard"):WaitForChild("Screen") :: BasePart
			upgradeBoard = BoardView.new(upgrade, function(tab)
				planetShopTab = tab
				refreshBoards()
			end)
			altarBoard = RebirthTreeView.new(altar)
			altarLock = BoardView.new(altar)
			refreshBoards()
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
		values = { seed = Locale.text(`seed.{values.seed}`), n = values.n }
	elseif values and values.pass then
		values = { name = Locale.text(`store.{values.pass}.name`) }
	elseif values and values.creature then
		values = {
			name = Locale.text(`creature.{values.creature}`),
			coins = if values.coins then Locale.number(values.coins) else nil,
			size = if values.size then Locale.length(values.creature, values.size) else nil,
		}
	elseif values and values.event then
		values = {
			n = values.n,
			total = values.total,
			coins = if values.coins then Locale.number(values.coins) else nil,
		}
	elseif values and values.kind then
		values = {
			kind = Locale.text(`tree.{values.kind}`),
			old = if values.old then Locale.text(`tree.{values.old}`) else nil,
		}
	end
	return Locale.text(event.key, values)
end

-- La créature recherchée, dans son panneau (nil : aucune pour l'instant).
local function showWanted(wanted: any)
	hud:wanted(if wanted
		then Locale.text("hud.wanted", {
			name = Locale.text(`creature.{wanted.species}`),
			n = wanted.count,
			goal = wanted.goal,
		})
		else nil)
end

-- Avec le ramassage automatique, ce que le joueur ramasse glisse vers lui : renvoie alors
-- sa place.
local function attracted(event: any): Vector3?
	-- L'aimant à feuilles : ce que le joueur ramasse vole toujours vers lui.
	if event.by ~= "player" or ClientState.guest then
		return nil
	end
	local root = characterReady and characterReady:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Le son d'une action réussie (le serveur l'annonce par l'événement `done`). Les actions
-- absentes ont déjà leur son ailleurs (capture, éclosion, cadeau, rebirth) ou le clic du bouton.
local ACTION_SOUNDS: { [string]: string } = {
	buy = "buy",
	buySeed = "buy",
	buyAnimal = "buy",
	buyUpgrade = "buy",
	buyNode = "buy",
	upgradeMachine = "upgrade",
	upgradeBag = "upgrade",
	upgradeCreature = "upgrade",
	learn = "upgrade",
	learnMax = "upgrade",
	learnAll = "upgrade",
	placeMachine = "place",
	autoPlaceMachine = "place",
	placeRelic = "place",
	pickUpMachine = "pickup",
	removeRelic = "pickup",
	removeTree = "pickup",
	unequip = "pickup",
	plantSeed = "plant",
	plantTree = "plant",
	plantAll = "plant",
	plantExtra = "plant",
	plantExtraAll = "plant",
	answerSwap = "plant",
	equip = "equip",
	equipBest = "equip",
	fuse = "fuse",
	fuseAll = "fuse",
	unlockAuto = "rare",
}

-- Les messages qui disent qu'une action est refusée : un petit son d'erreur.
local ERROR_NOTICES: { [string]: boolean } = {
	["notice.coins"] = true,
	["notice.stardust"] = true,
	["notice.points"] = true,
	["notice.tierLocked"] = true,
	["notice.far"] = true,
	["notice.tile"] = true,
	["notice.spacing"] = true,
	["notice.noRoom"] = true,
	["notice.maxOwned"] = true,
	["notice.treeLimit"] = true,
	["notice.activeFull"] = true,
	["notice.voidBlocked"] = true,
	["notice.bagFull"] = true,
}

local SEED_NOTICE_GAP = 1.5 -- secondes entre deux annonces de graine trouvée
local lastSeedNotice = -math.huge

-- Ce qui bouge sur une planète affichée.
local function planetEvent(current: PlanetView.PlanetView, event: any)
	if event.type == "tile" then
		current:addTile(event.tile)
		-- Le ciel de l'observatoire montre aussi la planète en cours de celui qu'on regarde.
		local shown = sky()
		if shown and shown.current == current then
			observatory:addTile(current.index, event.tile)
		end
	elseif event.type == "leaf" then
		current:addLeaf(event.id, event.up, event.value)
	elseif event.type == "leafGone" then
		local toward = attracted(event)
		if toward then
			Audio.play("collect", 0.9 + math.random() * 0.25) -- ramassée par ce joueur
		end
		current:removeLeaf(event.id, toward)
	elseif event.type == "animal" then
		current.animals:move(event.index, event.from, event.to, event.duration, event.load)
	elseif event.type == "creature" then
		current.creatures:move(
			event.id,
			event.variant,
			event.from,
			event.to,
			event.duration,
			event.life,
			event.starter,
			event.species,
			event.size
		)
	elseif event.type == "creatureGone" and event.by == "flee" then
		current.creatures:flee(event.id) -- une rare partie trop tôt
	elseif event.type == "creatureGone" then
		-- Elle file vers le joueur qui l'a eue (ou vers l'animal), en montrant ce qu'elle rapporte.
		local toward = if event.by == "player" then attracted(event) else nil
		-- Attrapée par moi en visite, pour un ami : elle vient vers moi avec ma part.
		local helping = event.by == "friend" and event.helper == localPlayer.UserId
		local value = if helping then event.reward else event.value
		if helping then
			local root = characterReady and characterReady:FindFirstChild("HumanoidRootPart")
			toward = if root and root:IsA("BasePart") then root.Position else nil
			Audio.play("pop", CATCH_PITCH[event.variant] or 1)
		end
		if event.by == "player" and toward then -- attrapée par ce joueur
			-- Le « pop » monte d'un cran à chaque capture enchaînée (combo).
			local steps = math.min((event.combo or 1) - 1, CreatureConfig.Combo.Max)
			Audio.play("pop", (CATCH_PITCH[event.variant] or 1) * (1 + steps * COMBO_PITCH))
			if event.variant == "rainbow" then
				Audio.play("rare")
			end
		end
		if not toward and event.toward then
			toward = (current:frame(event.toward) * CFrame.new(0, 1.5, 0)).Position
		end
		local size = if event.by == "player" then event.size else nil -- montrée pour ses captures
		current.creatures:remove(event.id, toward, value, event.variant, event.combo, size)
	end
end

ClientState.connect({
	snapshot = function(snapshot)
		myEvent:set(snapshot.planetEvent)
		buildPlanet(snapshot)
		showWanted(snapshot.wanted)
		Audio.refresh() -- la musique démarre avec la partie
		-- Prêt : le serveur dit où en est la pluie de comètes (une seule fois).
		if not cometsAsked then
			cometsAsked = true
			-- Pour l'écran de chargement (ReplicatedFirst) : la partie est affichée. Sans choix
			-- gardé pour ce type d'appareil, il demande la qualité.
			local device = GraphicsQuality.device()
			if ClientState.data.quality[device] == nil then
				localPlayer:SetAttribute("AskQuality", device)
				localPlayer:GetAttributeChangedSignal("QualityChoice"):Once(function()
					GraphicsQuality.set(localPlayer:GetAttribute("QualityChoice") :: string)
				end)
			end
			localPlayer:SetAttribute("ClientReady", true)
			ClientState.send("joined")
		end
	end,
	friends = function(names)
		friendCount = #names
		FriendBonus.set(ClientState.data, friendCount) -- vitesses et prix affichés comme au serveur
		friendBadge:set(names, FriendBonus.percent(ClientState.data))
	end,
	traveler = function(message)
		if message.gone then
			travelerView:caught(message.gone)
			local given = message.given
			local what = if given.coins
				then "coins"
				elseif given.boost then "boost"
				elseif given.creature then "creature"
				elseif given.leaves then "leaves"
				else "blocks"
			hud:notice(Locale.text(`traveler.{what}`, {
				name = Locale.text(`traveler.{message.kind}`),
				n = Locale.number(given.coins or given.leaves or given.blocks or 0),
				time = Locale.duration(given.boost or 0),
			}))
			Audio.play("rare")
			return
		end
		local character = characterReady
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local shown = travelerView:spawn(
				message.id,
				message.kind,
				message.mirrored,
				workspace.CurrentCamera.CFrame,
				root.Position,
				root.CFrame.UpVector
			)
			if shown then
				hud:notice(Locale.text("traveler.coming"))
			end
		end
	end,
	comets = function(message)
		if message.phase then
			cometBanner:set(message.phase, message.left or 0)
			cometsOn = message.phase ~= "idle"
			cometSky:set(message.phase)
			nightSky:setCalm(message.phase ~= "idle")
			if message.phase ~= "shower" then
				comets:clear() -- la pluie est finie : les comètes restantes disparaissent
			end
		end
		for _, comet in message.add or {} do
			comets:add(comet.id, comet.variant, comet.position, comet.fall)
		end
		local gone = message.gone
		if gone then
			-- Elle file vers le joueur en montrant ce qu'elle rapporte.
			local character = characterReady
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local toward = if root and root:IsA("BasePart") then root.Position else nil
			comets:remove(gone.id, toward, gone.value)
			Audio.play("pop", 1.4)
		end
	end,
	-- Une image complète de celui qu'on visite : à l'arrivée, puis quand il change de lieu.
	guestImage = function(image)
		local guest = ClientState.guest :: ClientState.Guest
		stopController()
		if guestView then
			guestView:destroy()
		end
		guestSerial += 1
		theirEvent:set(image.planetEvent)
		guestView = drawPlanet(image, image.hopper, function(tree)
			return describeTree(guest.data, guest.visit, ClientState.guestClock(guest), tree)
		end, "sign.toIsland")
		observatory:decorateExit(guest.slot)
		hud:refresh()
		applyZone()
	end,
	guestNews = function(news)
		local current = guestView
		if not (current and ClientState.guest) then
			return
		end
		if news.machines and not ClientState.guest.visit then
			current:setMachines(news.machines)
		end
		if news.trees then
			current:setTrees(news.trees)
		end
		if news.animals then
			current.animals:set(news.animals)
		end
		for _, event in news.events or {} do
			if event.type == "seed" then
				current:seedFall(event.tile)
			elseif not eventNews(theirEvent, event) then
				planetEvent(current, event)
			end
		end
		if news.hopper then
			current:setQueue(news.hopper)
		end
		if news.data then
			showPedestals()
		end
		hud:refresh()
	end,
	economy = function()
		if view then
			view:setQueue(ClientState.data.hopper)
			if not ClientState.visit then
				view:setRate(Economy.compostRate(ClientState.data))
			end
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
		GraphicsQuality.refresh()
		Audio.refresh() -- musique coupée ou remise
		if standView then
			standView:refresh() -- garantie des œufs, planète des graines
		end
		hud:refresh() -- une compétence change la capacité du sac et les points
		panels:refresh()
		if ClientState.zone == "observatory" then
			showPedestals()
		end
	end,
	animals = function(animals)
		if view then
			view.animals:set(animals)
		end
	end,
	zone = applyZone,
	event = function(event)
		local current = view
		if eventNews(myEvent, event) then
			return
		end
		if event.type == "notice" then
			hud:notice(noticeText(event, current))
			if ERROR_NOTICES[event.key] then
				Audio.play("error")
			end
			if (event.key == "notice.coins" or event.key == "notice.tierLocked") and autoEgg then
				setAutoEgg(nil) -- plus assez de pièces (ou œuf fermé) : l'ouverture automatique s'arrête
				eggScreen:close()
			end
		elseif event.type == "hatched" then
			local title = Locale.text(if event.guaranteed then "reveal.guaranteed" else "reveal.new")
			local stands = standView
			if stands and event.tier then
				openScreen(stands, event.tier, title, event)
			else
				showAnimal(title, event.species, 0)
			end
		elseif event.type == "wanted" then
			showWanted(event.wanted)
		elseif event.type == "stats" then
			panels:statsArrived(event)
		elseif event.type == "wantedDone" then
			Audio.play("rare") -- la créature recherchée : toutes attrapées
		elseif event.type == "dailyClaimed" then
			-- Le cadeau du jour : ce qu'il contenait, des confettis et la fanfare.
			local parts = {}
			if event.coins > 0 then
				table.insert(parts, Locale.text("daily.coins", { n = Locale.number(event.coins) }))
			end
			if event.boost > 0 then
				table.insert(parts, Locale.text("daily.boost", { time = Locale.duration(event.boost) }))
			end
			hud:notice(Locale.text("daily.got", { gift = table.concat(parts, " + ") }))
			Audio.play("rare")
			Effects.confetti()
		elseif event.type == "collected" then
			-- Une nouvelle trouvaille dans le carnet (plusieurs : un seul message).
			hud:notice(if event.count > 1
				then Locale.text("book.newMany", { n = event.count })
				else Locale.text("book.new", { name = BookPage.name(event.page, event.name) }))
			Audio.play("pop")
		elseif event.type == "pageClaimed" then
			hud:notice(Locale.text("book.pageTaken", { n = math.floor(CollectionConfig.Bonus * 100 + 0.5) }))
			Audio.play("rare")
			Effects.confetti()
		elseif event.type == "swapOffer" then
			panels:openSwap(event)
		elseif event.type == "extraAsk" then
			panels:openExtraAll()
		elseif event.type == "extraRun" then
			seedBar:setRunning(event.on == true)
		elseif event.type == "rebirth" then
			-- Décollage (ou niveau suivant de Nexus, ou rebirth) : fusée, éclair et secousse.
			Audio.play("launch")
			Effects.flash()
			Effects.shake(1.2, 0.8)
			if Unlocks.stardustCard(ClientState.data) then
				task.delay(ARRIVAL_SOUND_DELAY, showStardust)
				task.delay(ARRIVAL_SOUND_DELAY, showIntro, "observatory", Color3.fromRGB(120, 180, 255))
			end
			if Unlocks.rebirthCard(ClientState.data) then
				task.delay(ARRIVAL_SOUND_DELAY, showIntro, "rebirth", Color3.fromRGB(255, 205, 70))
			end
		elseif event.type == "done" then
			local sound = ACTION_SOUNDS[event.what or event.action]
			if sound then
				Audio.play(sound)
			end
		elseif event.type == "seedBought" then
			if standView then
				standView:sprout(event.seed)
			end
		elseif event.type == "fused" then
			showAnimal(Locale.text("reveal.fused"), event.species, event.stars)
		elseif event.type == "relic" then
			showRelic(event)
		elseif event.type == "arrival" then
			task.delay(ARRIVAL_SOUND_DELAY, Audio.play, "arrival")
			showArrival(event.planet)
		elseif event.type == "reborn" then
			task.delay(ARRIVAL_SOUND_DELAY, Audio.play, "arrival")
			card:queue({
				title = Locale.text("reborn.cardTitle", { n = event.count }),
				name = Locale.planetName(1),
				color = Color3.fromRGB(255, 205, 70),
				body = Locale.text("reborn.cardBody", { n = event.points }),
			})
		elseif event.type == "coreLevel" then
			-- Planète 11 : le niveau vient de monter.
			task.delay(ARRIVAL_SOUND_DELAY, Audio.play, "arrival")
			local kind = PlanetCatalog.get(ClientState.data.planet)
			card:queue({
				title = Locale.text("core.levelTitle", { level = event.level }),
				name = Locale.planetName(ClientState.data.planet),
				color = kind.Colors.TileLight,
				body = Locale.text("core.levelBody", { n = Locale.number(event.shards) }),
			})
		elseif event.type == "seed" then
			-- Une pluie de graines ne cache pas les autres messages : une annonce par moment.
			if os.clock() - lastSeedNotice >= SEED_NOTICE_GAP then
				lastSeedNotice = os.clock()
				Audio.play("seedDrop")
				hud:notice(Locale.text("notice.seedDrop", { seed = Locale.text(`seed.{event.seed}`) }))
			end
			-- L'animation seulement si la graine tombe sur la planète affichée.
			if current and event.visit == (ClientState.visit ~= nil) then
				current:seedFall(event.tile)
			end
		elseif event.type == "planted" then
			hud:notice(Locale.text("notice.planted", { rarity = Locale.text(`rarity.{event.kind}`) }))
			-- Un arbre épique ou mieux : une carte qui le montre.
			if Loot.rank(event.kind) >= 3 or event.kind == "unique" then
				local kind = PlanetCatalog.get(ClientState.data.planet)
				local tree = Models.tree(CFrame.identity, kind, event.kind, 0.3)
				tree.WorldPivot = CFrame.new((tree:GetBoundingBox()).Position)
				Audio.play("rare")
				card:queue({
					title = Locale.text("reveal.tree"),
					name = Locale.text(`tree.{event.kind}`),
					color = LootConfig.RarityColors[event.kind] or kind.Colors.Foliage,
					shine = true,
					preview = tree,
					body = Locale.text("reveal.treeBody"),
				})
			end
		elseif current then
			planetEvent(current, event)
		end
	end,
})

-- Toucher (ou cliquer) une planète de l'observatoire ouvre sa fiche.
UserInputService.TouchTapInWorld:Connect(function(position, processed)
	if not processed then
		touchSky(position)
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		touchSky(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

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
local function checkPortal(distance: number, destination: string, request: (() -> ())?)
	if distance > GameConfig.Reach.Portal + PORTAL_REARM then
		portalArmed[destination] = true
	elseif portalArmed[destination] and distance <= GameConfig.Reach.Portal then
		local now = os.clock()
		if now - lastTravelRequest >= TRAVEL_RETRY then
			lastTravelRequest = now
			if request then
				request()
			else
				ClientState.send("travel", destination)
			end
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

-- Sur l'île, le portail d'un autre joueur emmène chez lui, s'il est ouvert.
local board = ReplicatedStorage:WaitForChild("PlanetBoard")
local function checkNeighbours(position: Vector3)
	for slot = 1, WorldConfig.SlotCount do
		local entry = board:FindFirstChild(`Slot{slot}`)
		if slot ~= ClientState.slot and entry and entry:GetAttribute("Owner") ~= 0 then
			local distance = horizontalDistance(position, WorldConfig.portalCFrame(slot).Position)
			checkPortal(distance, `join{slot}`, function()
				if Guests.isOpen(localPlayer:GetAttribute("Doors"), slot) then
					ClientState.send("join", slot)
				end
			end)
		end
	end
end

-- La case de la planète sous un point de l'écran : le rayon de la caméra contre la sphère.
local function tileUnder(current: PlanetView.PlanetView, ray: Ray): number?
	local origin = ray.Origin - current.center
	local direction = ray.Direction.Unit
	local radius = current.surface.radius
	local b = origin:Dot(direction)
	local disc = b * b - (origin:Dot(origin) - radius * radius)
	if disc < 0 then
		return nil
	end
	local t = -b - math.sqrt(disc)
	if t < 0 then
		t = -b + math.sqrt(disc)
	end
	if t < 0 then
		return nil
	end
	return current.surface:tileAt((origin + direction * t).Unit)
end

-- Vrai si l'objet en cours de pose peut aller sur `tile` (mêmes règles que le serveur : case
-- posée et libre, une case d'écart, à portée, pas sous les pieds).
local function canUse(current: PlanetView.PlanetView, tile: number, up: Vector3, radius: number): boolean
	local n = current.surface.tilesPerEdge
	local distance = current.surface:distance(CubeSphere.center(tile, n), up)
	return distance <= GameConfig.Reach.Machine
		and distance >= radius + MovementConfig.FootRadius - 0.6
		and current.surface.placed[tile] == true
		and not PlanetSim.isOccupied(current.index, current.trees, current.machines, tile)
		and not SimCore.crowded(n, current.trees, current.machines, tile)
end

local lastHighlight = 0

local function updatePlacement(current: PlanetView.PlanetView, character: PlanetCharacter.PlanetCharacter)
	if not placing then
		placeTile = nil
		current:setPreview(nil)
		current:setHighlights({})
		return
	end
	local state = character.state
	-- À la souris, la case visée ; sinon, celle devant le joueur.
	local tile: number? = nil
	if UserInputService.MouseEnabled then
		local mouse = UserInputService:GetMouseLocation()
		tile = tileUnder(current, workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y))
	end
	if not tile then
		local axis = state.up:Cross(state.facing).Unit
		local ahead = SphereMath.rotateAround(state.up, axis, PLACE_AHEAD / current.surface.radius)
		tile = current.surface:tileAt(ahead)
	end
	local aimed = tile :: number
	local valid = canUse(current, aimed, state.up, placing.radius)
	placeTile = if valid then aimed else nil
	current:setPreview(aimed, valid)
	-- Les cases vertes : toutes celles où l'on peut planter, autour du joueur.
	if os.clock() - lastHighlight > 0.25 then
		lastHighlight = os.clock()
		local list = {}
		for candidate in current.surface.placed do
			if canUse(current, candidate, state.up, placing.radius) then
				table.insert(list, candidate)
			end
		end
		current:setHighlights(list)
	end
end

-- Toucher (ou cliquer) une case verte plante tout de suite. Un appui long ou un glissé sert à
-- bouger ou tourner la caméra, pas à planter.
local presses: { [InputObject]: { position: Vector3, time: number } } = {}

local function placesLeft(): number
	local current = placing
	if not current or current.action ~= "plantSeed" then
		return 0
	end
	local data = ClientState.data
	if current.item == "void" or current.key == "void" then
		return data.voidSeeds
	end
	return data.seeds[current.item] or 0
end

UserInputService.InputBegan:Connect(function(input, processed)
	local kind = input.UserInputType
	if not processed and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
		presses[input] = { position = input.Position, time = os.clock() }
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	local press = presses[input]
	presses[input] = nil
	local current, character = view, controller
	local tap = press
		and not processed
		and os.clock() - press.time <= 0.35
		and (input.Position - press.position).Magnitude <= 14
	if tap then
		-- Un appui sur le voyageur qui passe, où que l'on soit (le serveur vérifie).
		local id = travelerView:pick(Vector2.new(input.Position.X, input.Position.Y))
		if id then
			ClientState.send("catchTraveler", id)
			return
		end
	end
	if press and not processed and ClientState.zone == "island" then
		-- Sur l'île, un appui sur une de mes comètes l'attrape (le serveur vérifie la distance).
		if os.clock() - press.time <= 0.35 and (input.Position - press.position).Magnitude <= 14 then
			local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
			local id = comets:pick(ray)
			if id then
				ClientState.send("catchComet", id)
			end
		end
		return
	end
	-- Un appui sur le boss ou sur un objet du happening, chez soi ou chez un ami.
	local walking = ground()
	if walking and not placing and not removing and tap then
		local shown = if ClientState.zone == "guest" then theirEvent else myEvent
		local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local aimed = shown:pick(ray)
		-- Le personnage se tourne vers ce qu'il frappe.
		local target = if aimed then shown:where(aimed) else nil
		local character = controller
		if target and character then
			local up = character.state.up
			character.state.facing = SphereMath.tangentUnit(target - up, up)
		end
		if aimed == "boss" then
			if shown:swing() then -- rien quand le boss vient d'assommer le joueur
				Audio.play("knock", 1.3 + math.random() * 0.3)
				ClientState.send("eventHit")
			end
			return
		elseif aimed then
			if shown:swing() then -- pioche ou pelle ; rien pour une feuille
				Audio.play("knock", 1.1 + math.random() * 0.3)
			end
			ClientState.send("eventTouch", aimed)
			return
		end
	end
	-- En visite sur la planète d'un ami, un appui sur une de ses créatures l'attrape pour lui.
	local visited = guestView
	if press and not processed and visited and ClientState.zone == "guest" and ground() == visited then
		if os.clock() - press.time <= 0.35 and (input.Position - press.position).Magnitude <= 14 then
			local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
			local id = visited.creatures:pick(ray)
			if id then
				ClientState.send("catch", id)
			end
		end
		return
	end
	if not press or processed or not current or not character or ClientState.zone ~= "planet" then
		return
	end
	if os.clock() - press.time > 0.35 or (input.Position - press.position).Magnitude > 14 then
		return
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
	if not placing then
		-- Un appui sur une créature l'attrape (le serveur vérifie qu'elle est assez près).
		local id = if ClientState.visit then nil else current.creatures:pick(ray)
		if id then
			ClientState.send("catch", id)
		end
		return
	end
	local tile = tileUnder(current, ray)
	if not tile or not canUse(current, tile, character.state.up, placing.radius) then
		return
	end
	-- On enchaîne les graines tant qu'il en reste ; un arbre rangé ou une machine : une fois.
	local again = placesLeft() > 1
	ClientState.send(placing.action, placing.item, tile)
	if not again then
		stopActions()
	end
end)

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
	if target == "creature" then
		return current.creatures:nearest(from), 4
	end
	if target == "starter" then
		return current.creatures:starter(), 4
	end
	if target == "rare" then
		return current.creatures:rare(from), 4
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
			elseif target == "eggStand" then
				-- La première structure de la liste est l'œuf le moins cher.
				goal = CFrame.new(WorldConfig.standCFrame(1).Position + Vector3.new(0, 16, 0))
			elseif target == "planetMerchant" then
				goal = CFrame.new(WorldConfig.Island.PlanetMerchantPosition + Vector3.new(0, 18.5, 0))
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
					local again = placesLeft() > 1
					ClientState.send(placing.action, placing.item, placeTile)
					if not again then
						placing = nil
					end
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
local announcedDone: number? = nil -- planète dont la fin a déjà été annoncée
local announcedDaily: number? = nil -- jour dont le cadeau a déjà été annoncé par une carte
local hadAnimals: boolean? = nil -- à la première image : un ancien joueur n'a pas la carte
local offlineCardAt: number? = nil -- carte du gain hors ligne en attente
local shownRain = 0 -- secondes de pluie dorée affichées en haut (le serveur n'envoie que la fin)

local function updateInterface()
	local current = view
	if not (current and ClientState.ready) then
		return
	end
	refreshBoards() -- prix verts ou gris, niveaux : les panneaux suivent les pièces
	local rain = math.ceil(StorePage.rainLeft())
	if rain ~= shownRain then
		shownRain = rain
		hud:refresh()
	end
	-- Au premier animal, la carte du gain hors ligne, une fois l'écran de l'œuf fermé.
	local hasAnimals = Unlocks.animals(ClientState.data)
	if hadAnimals == false and hasAnimals then
		hud:refresh() -- la pastille lune
		offlineCardAt = os.clock() + OFFLINE_CARD_DELAY
	end
	hadAnimals = hasAnimals
	if offlineCardAt and os.clock() >= offlineCardAt and not eggScreen:shown() then
		offlineCardAt = nil
		card:queue(offlineHelp())
	end
	-- Sur une planète terminée : ni tutoriel, ni machines, ni renaissance.
	local visiting = ClientState.visit ~= nil
	local complete = not visiting and ClientState.placed >= current.surface.totalCount
	-- La dorée garantie de la première partie passe avant tout le reste du tutoriel.
	local starter = not visiting and ClientState.zone == "planet" and current.creatures:starter() ~= nil
	advice = Tutorial.advice(starter)
	local guest = ClientState.zone == "guest"
	if guest or ClientState.zone == "observatory" then
		advice = { text = nil, target = nil, highlight = nil } -- ne rien mettre devant les planètes
	elseif visiting or (complete and advice.highlight ~= "trees") then
		advice = { text = nil, target = nil, highlight = nil }
	end
	local busy = placing ~= nil or removing
	hud:hint(if busy and not placing then nil elseif placing then Locale.text("seedbar.hint") else advice.text)

	-- La barre de graines : sur sa planète (en cours ou terminée), pas pendant un retrait.
	seedBar:setVisible(ClientState.zone == "planet" and not removing)
	seedBar:set(SeedBar.entries(), if placing then placing.key else nil)

	-- Le décollage vers la planète suivante ; sur la planète 11, le niveau suivant.
	local canRebirth = complete
	-- Une fois par planète (ou par niveau de Nexus) et par partie : une fenêtre le dit.
	if complete and not busy and not guest and announcedDone ~= ClientState.data.planet then
		announcedDone = ClientState.data.planet
		panels:openPlanetDone()
		Audio.play("done")
		Effects.confetti()
	end
	hud:rebirthLabel(Locale.text(
		if PlanetCatalog.coreLevel(ClientState.data.planet) then "button.coreLevel" else "button.rebirth"
	))
	-- Le rebirth, quand Nexus est remplie jusqu'au niveau demandé : son bouton clignote.
	local coreLevel = PlanetCatalog.coreLevel(ClientState.data.planet)
	local canReborn = not busy
		and not guest
		and not visiting
		and coreLevel ~= nil
		and coreLevel - 1 >= RebirthTree.requirement(ClientState.data.reborn + 1)
	FriendBonus.set(ClientState.data, friendCount) -- une image complète peut remplacer les données
	local zone = ClientState.zone
	local here = if zone == "island" or zone == "observatory" then zone
		elseif zone == "planet" and not visiting then "planet"
		else ""
	hud:travel(here, not busy, here == "observatory" or Unlocks.observatory(ClientState.data))
	hud:sideButtons({
		planet = ClientState.zone == "planet" and not busy,
		machines = not visiting,
		animals = not busy and Unlocks.animals(ClientState.data),
		skills = not busy and Unlocks.skills(ClientState.data),
		rebirth = canRebirth and not busy and not guest,
		reborn = canReborn,
		settings = not busy,
		highlight = advice.highlight or (if canReborn then "reborn" else nil),
	})
	hud:context(contextButtons())
	if autoOn and not Autopilot.allowed(autoMode, autoUnlocked(), autoPass()) then
		autoOn = false
	end
	hud:auto(if autoOn then "on" elseif autoUnlocked() or autoPass() then "off" else "locked")

	-- Le cadeau du jour : le bouton 🎁, toujours là, bat tant qu'il attend ; après le tutoriel, une
	-- carte l'annonce une fois par jour.
	local data = ClientState.data
	local now = DailyPage.now()
	local dailyReady = Daily.available(data, now)
	hud:daily(if dailyReady then "ready" else "done")
	hud:book(Collection.anyClaimable(data))
	if dailyReady and Unlocks.announcements(data) and not guest and not busy and announcedDaily ~= Daily.today(now) then
		announcedDaily = Daily.today(now)
		local streak = Daily.current(data, now)
		card:queue({
			title = Locale.text("daily.cardTitle"),
			body = Locale.text("daily.cardBody", {
				n = Daily.index(streak),
				gift = DailyPage.describe(Daily.gift(streak)),
			}),
			tag = "daily",
			action = {
				text = Locale.text("daily.open"),
				run = function()
					stopActions()
					panels:openDaily()
				end,
			},
		})
	end
	if not dailyReady then
		card:close("daily") -- déjà pris (depuis le menu 🎁) : la carte n'a plus lieu d'être
	end

	local humanoid = characterReady and characterReady:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = MovementConfig.WalkSpeed * walkFactor()
	end

	local position = rootPosition()
	-- Un menu de marchand se ferme quand on s'en éloigne.
	local opened = panels:current()
	if opened == "shop" or opened == "planetShop" then
		local merchant = if opened == "shop"
			then shopAnchor or WorldConfig.Island.MerchantPosition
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
	if standView then
		standView:update(frameTime)
	end
	comets:update(frameTime)
	nightSky:update(frameTime)
	travelerView:update(frameTime)
	local body = characterReady and characterReady:FindFirstChild("HumanoidRootPart")
	if body and body:IsA("BasePart") then
		cometSky:update(frameTime, body.Position, body.CFrame.UpVector)
	end
	pets:update(math.min(frameTime, MAX_FRAME_TIME))
	cometBanner:update(frameTime, ClientState.zone == "island", comets:count())
	local current = view
	if not current then
		return
	end
	do
		local walking = ground()
		local guest = ClientState.guest
		local visiting = ClientState.zone == "guest" and guest ~= nil
		local root = if walking and body and body:IsA("BasePart") then body else nil
		local step = math.min(frameTime, MAX_FRAME_TIME)
		myEvent:update(
			step,
			if visiting then nil else walking,
			root,
			ClientState.data.active,
			ClientState.data.trophies
		)
		theirEvent:update(step, if visiting then walking else nil, root, {}, if guest then guest.data.trophies else {})
		local shown = if visiting then theirEvent.state else myEvent.state
		local here = shown ~= nil and walking ~= nil and walking.index == shown.planet
		-- Chez un autre, son événement ne se montre que sur place (pas de bouton pour mon compte).
		eventBanner:update(if visiting and not here then nil else shown, here, cometsOn)
	end
	local dt = math.min(frameTime, MAX_FRAME_TIME)
	observatory:update(dt)

	local floor = ground()
	local guest = ClientState.guest
	if floor and controller then
		local move, jumpHeld, jumpPressed = moveInput:read(controller.humanoid)
		local wanted = camera:toWorld(move)
		-- Mode Auto : seulement chez soi, sur sa planète en cours, et tant que le joueur ne
		-- touche pas aux commandes (elles reprennent la main tout de suite).
		if
			autoOn
			and floor == view
			and not guest
			and not ClientState.visit
			and move.Magnitude < 0.1
			and not placing
			and not removing
		then
			wanted = Autopilot.step(pilot, autoWorld(floor, controller.state.up), dt)
		end
		controller:step({
			move = wanted,
			jumpHeld = jumpHeld,
			jumpPressed = jumpPressed,
		}, dt)
		do
			local events = if guest then theirEvent else myEvent
			local height = events:bounce(controller.state.up, controller.state.height)
			if height then
				controller:launch(height)
				Audio.play("pop", 0.55)
			end
		end
		camera:update(controller.state, dt)
		floor:follow(controller.state.up)
		local destination = if ClientState.visit and not guest then "observatory" else "island"
		checkPortal(floor.surface:distance(controller.state.up, floor:portalUp()), destination)
		-- On ne pose et n'enlève que chez soi.
		if not guest then
			updatePlacement(floor, controller)
			updateRemoval(floor, controller)
		end
		floor.animals:update(frameTime)
		floor.creatures:update(frameTime)
		local viewer = workspace.CurrentCamera
		if viewer then
			floor:focusTrees(controller.state.up, viewer.CFrame.Position)
		end
	else
		current:setPreview(nil)
		current:markTree(nil)
		local position = rootPosition()
		if ClientState.zone == "island" and position then
			checkPortal(horizontalDistance(position, WorldConfig.portalCFrame(ClientState.slot).Position), "planet")
			checkPortal(horizontalDistance(position, WorldConfig.observatoryPortalCFrame().Position), "observatory")
			checkNeighbours(position)
		elseif ClientState.zone == "observatory" and position then
			checkPortal(horizontalDistance(position, WorldConfig.returnPortalCFrame(ClientState.slot).Position), "island")
		elseif guest and guest.place == "observatory" and position then
			checkPortal(horizontalDistance(position, WorldConfig.returnPortalCFrame(guest.slot).Position), "island")
		end
	end

	sinceTrees += dt
	if sinceTrees >= TREE_INTERVAL then
		sinceTrees = 0
		current:refreshTrees()
		if guestView then
			guestView:refreshTrees()
		end
	end
	sinceInterface += dt
	if sinceInterface >= INTERFACE_INTERVAL then
		sinceInterface = 0
		updateInterface()
	end
	-- Sans consigne du tutoriel, la flèche montre une dorée ou arc-en-ciel à attraper.
	updateArrow(if placing or removing then nil else advice.target or "rare")
end)
