--!strict
-- Point d'entrée du serveur : monde commun, arrivée et départ des joueurs, boucle du jeu.

local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CoarsePlanet = require(Shared.Planet.CoarsePlanet)
local Locale = require(Shared.Locale)

local DataService = require(script.DataService)
local Friends = require(script.Friends)
local GuestHub = require(script.GuestHub)
local IslandBuilder = require(script.IslandBuilder)
local ObservatoryBuilder = require(script.ObservatoryBuilder)
local PlayerSession = require(script.PlayerSession)
local Policy = require(script.Policy)
local StudioTools = require(script.StudioTools)

local CHARACTER_GROUP = "Characters"
local BOARD_INTERVAL = 2

Lighting.TimeOfDay = WorldConfig.TimeOfDay
Lighting.Brightness = WorldConfig.Brightness
Lighting.Ambient = WorldConfig.Ambient
Lighting.OutdoorAmbient = WorldConfig.OutdoorAmbient
Lighting.GlobalShadows = WorldConfig.GlobalShadows

PhysicsService:RegisterCollisionGroup(CHARACTER_GROUP)
PhysicsService:CollisionGroupSetCollidable(CHARACTER_GROUP, CHARACTER_GROUP, false)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local actionRemote = Instance.new("RemoteEvent")
actionRemote.Name = "Action"
actionRemote.Parent = remotes
local updateRemote = Instance.new("RemoteEvent")
updateRemote.Name = "Update"
updateRemote.Parent = remotes

-- Ce que tout le monde voit des planètes : propriétaire et forme simplifiée.
local board = Instance.new("Folder")
board.Name = "PlanetBoard"
local slots: { Configuration } = {}
for slot = 1, WorldConfig.SlotCount do
	local entry = Instance.new("Configuration")
	entry.Name = `Slot{slot}`
	entry:SetAttribute("Owner", 0)
	entry:SetAttribute("OwnerName", "")
	entry:SetAttribute("Planet", 0)
	entry:SetAttribute("Coarse", "")
	entry.Parent = board
	slots[slot] = entry
end

IslandBuilder.build()
ObservatoryBuilder.build()
board.Parent = ReplicatedStorage
remotes.Parent = ReplicatedStorage

local sessions: { [Player]: PlayerSession.Session } = {}
local profiles: { [Player]: any } = {}
local taken: { [number]: Player } = {}

local friends = Friends.cache(Friends.ask, os.clock)
local hub = GuestHub.new(function(owner: Player, visitor: Player): boolean
	local forced = StudioTools.friends()
	if forced ~= nil then
		return forced
	end
	return friends(owner, visitor)
end)

-- Portes ouvertes et visites encore permises, à revoir quand quelque chose change.
local function reviewVisits()
	local ok, problem = pcall(function()
		hub:review()
	end)
	if not ok then
		warn(`Visites : {problem}`)
	end
end

local function publish(session: PlayerSession.Session)
	local entry = slots[session.slot]
	-- La planète affichée est celle où se trouve le joueur : un autre le voit marcher dessus.
	local planet, _, tiles = session.sim:shownPlanet()
	entry:SetAttribute("Planet", planet)
	entry:SetAttribute("Coarse", CoarsePlanet.encode(tiles, PlanetCatalog.get(planet).TilesPerEdge))
	session.tilesChanged = false
end

local function release(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		hub:remove(session) -- ses visiteurs rentrent sur l'île
	end
	for slot, owner in taken do
		if owner == player then
			taken[slot] = nil
			slots[slot]:SetAttribute("Owner", 0)
			slots[slot]:SetAttribute("OwnerName", "")
			slots[slot]:SetAttribute("Planet", 0)
			slots[slot]:SetAttribute("Coarse", "")
		end
	end
end

local function ignoreOtherCharacters(instance: Instance)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = CHARACTER_GROUP
	end
end

local function onCharacterAdded(player: Player, character: Model)
	character.DescendantAdded:Connect(ignoreOtherCharacters)
	for _, descendant in character:GetDescendants() do
		ignoreOtherCharacters(descendant)
	end
	local session = sessions[player]
	if session then
		session:spawned()
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end

	local slot: number? = nil
	for candidate = 1, math.min(WorldConfig.SlotCount, GameConfig.MaxPlayers) do
		if not taken[candidate] then
			slot = candidate
			break
		end
	end
	if not slot then
		player:Kick(Locale.textFor(player.LocaleId, "notice.serverFull"))
		return
	end
	taken[slot] = player -- réservé avant d'attendre la sauvegarde

	local profile = DataService.load(player)
	if not profile then
		release(player)
		player:Kick(Locale.textFor(player.LocaleId, "notice.loadFailed"))
		return
	end
	if player.Parent ~= Players then
		profile:EndSession()
		release(player)
		return
	end
	profiles[player] = profile
	profile.OnSessionEnd:Connect(function()
		-- La partie a été ouverte ailleurs, ou le serveur la ferme.
		profiles[player] = nil
		release(player)
		player:Kick(Locale.textFor(player.LocaleId, "notice.loadFailed"))
	end)

	local restricted = StudioTools.restricted()
	if restricted == nil then
		restricted = Policy.check(player)
	end
	if profiles[player] ~= profile then
		return -- parti pendant l'attente
	end

	local session = PlayerSession.new(player, slot, profile, restricted :: boolean, updateRemote, hub)
	StudioTools.prepare(session.sim)
	sessions[player] = session
	slots[slot]:SetAttribute("Owner", player.UserId)
	slots[slot]:SetAttribute("OwnerName", player.DisplayName)
	publish(session)
	player:SetAttribute("Slot", slot)
	reviewVisits()
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	profiles[player] = nil
	release(player)
	if profile then
		profile:EndSession()
	end
end

StudioTools.watch(function(name: string, value: number)
	for _, session in sessions do
		if name == "TestCoins" then
			session.sim.data.coins += value
		elseif name == "TestXp" then
			session.sim.data.xp += value
		elseif name == "TestResource" then
			StudioTools.giveResources(session.sim, value)
		elseif name == "TestRelics" then
			StudioTools.giveRelics(session.sim, value)
		elseif name == "TestAbsence" then
			session:absent(value)
		elseif name == "TestTrees" then
			StudioTools.plantTrees(session.sim, value)
			session:resend()
		elseif name == "TestFill" then
			StudioTools.fill(session.sim, value)
			session:resend()
		elseif name == "TestVisit" then
			session:visit(value)
		elseif name == "TestPlanet" then
			StudioTools.advance(session.sim, value)
		end
	end
end)

actionRemote.OnServerEvent:Connect(function(player: Player, action: any, first: any, second: any)
	local session = sessions[player]
	if session and type(action) == "string" then
		session:handle(action, first, second)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

local elapsed, sinceBoard = 0, 0
RunService.Heartbeat:Connect(function(frameTime)
	elapsed += frameTime
	sinceBoard += frameTime
	if elapsed < GameConfig.TickInterval then
		return
	end
	local dt = math.min(elapsed, 0.5)
	elapsed = 0
	local refreshBoard = sinceBoard >= BOARD_INTERVAL
	if refreshBoard then
		sinceBoard = 0
	end
	for _, session in sessions do
		-- Une erreur chez un joueur ne doit pas arrêter le jeu des autres.
		local ok, problem = pcall(function()
			session:step(dt)
			if refreshBoard and session.tilesChanged then
				publish(session)
			end
		end)
		if not ok then
			warn(`Erreur pour {session.player.Name} : {problem}`)
		end
	end
	if refreshBoard then
		reviewVisits() -- une amitié peut changer, ou sa réponse arriver
	end
end)
