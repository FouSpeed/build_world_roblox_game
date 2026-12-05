--!strict
-- Point d'entrée du serveur : monde commun, arrivée et départ des joueurs, boucle du jeu.

local AnalyticsService = game:GetService("AnalyticsService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local LeaderboardConfig = require(Shared.Config.LeaderboardConfig)
local CreatureConfig = require(Shared.Config.CreatureConfig)
local Creatures = require(Shared.Game.Creatures)
local CoarsePlanet = require(Shared.Planet.CoarsePlanet)
local StoreConfig = require(Shared.Config.StoreConfig)
local CometShower = require(Shared.Game.CometShower)
local TravelerConfig = require(Shared.Config.TravelerConfig)
local Travelers = require(Shared.Game.Travelers)
local FriendBonus = require(Shared.Game.FriendBonus)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local BadgeAwards = require(script.BadgeAwards)
local DataService = require(script.DataService)
local Friends = require(script.Friends)
local GuestHub = require(script.GuestHub)
local IslandBuilder = require(script.IslandBuilder)
local Leaderboards = require(script.Leaderboards)
local MeshLoader = require(script.MeshLoader)
local ObservatoryBuilder = require(script.ObservatoryBuilder)
local Onboarding = require(script.Onboarding)
local Passes = require(script.Passes)
local PlayerSession = require(script.PlayerSession)
local Policy = require(script.Policy)
local Receipts = require(script.Receipts)
local SizeRecords = require(script.SizeRecords)
local StudioTools = require(script.StudioTools)

local CHARACTER_GROUP = "Characters"
local BOARD_INTERVAL = 2

local badges = BadgeAwards.new() -- badges Roblox mérités, vérifiés toutes les BOARD_INTERVAL secondes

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
MeshLoader.start()
board.Parent = ReplicatedStorage
remotes.Parent = ReplicatedStorage

local sessions: { [Player]: PlayerSession.Session } = {}
local profiles: { [Player]: any } = {}
local taken: { [number]: Player } = {}

local friends = Friends.cache(Friends.ask, os.clock)

-- Vrai si les deux joueurs sont amis sur Roblox (réponse gardée en mémoire, voir Friends).
local function areFriends(first: Player, second: Player): boolean
	local forced = StudioTools.friends()
	if forced ~= nil then
		return forced
	end
	return friends(first, second)
end

-- Mesure des premières minutes : vers les statistiques de Roblox dans un jeu publié ; Studio ne
-- peut rien envoyer, il écrit donc chaque envoi dans le journal pour vérifier qu'il part.
local onboarding = Onboarding.new({
	funnel = function(player: Player, step: number, name: string)
		if RunService:IsStudio() then
			print(`[Mesure] {player.Name} : étape {step} {name}`)
			return
		end
		local ok, problem = pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
		if not ok then
			warn(`Mesure : {problem}`)
		end
	end,
	custom = function(player: Player, name: string, value: number)
		if RunService:IsStudio() then
			print(`[Mesure] {player.Name} : {name} ({value})`)
			return
		end
		local ok, problem = pcall(function()
			AnalyticsService:LogCustomEvent(player, name, value)
		end)
		if not ok then
			warn(`Mesure : {problem}`)
		end
	end,
})

-- Numéro de la pluie en cours sur ce serveur, pour ne compter qu'une fois chaque participation.
local showerCount, showerPhase = 0, "idle"
local shower: CometShower.Shower

local function noteShower()
	if shower.phase == "shower" and showerPhase ~= "shower" then
		showerCount += 1
	end
	showerPhase = shower.phase
end

-- La pluie de comètes de ce serveur, sur l'île commune (une seule pour tous).
shower = CometShower.new({
	position = function(session: PlayerSession.Session): Vector3?
		return session:position()
	end,
	send = function(session: PlayerSession.Session, message: { [string]: any })
		updateRemote:FireClient(session.player, message)
	end,
	paid = function(session: PlayerSession.Session)
		session:flush()
		noteShower()
		onboarding:comet(session.player, showerCount)
	end,
})
-- Les voyageurs du ciel : chaque joueur a les siens.
local travelers = Travelers.new({
	send = function(session: PlayerSession.Session, message: { [string]: any })
		updateRemote:FireClient(session.player, { traveler = message })
	end,
	paid = function(session: PlayerSession.Session)
		session:flush()
	end,
})
local hub = GuestHub.new(areFriends)

-- Classements : le top 10 de tous les joueurs (panneau de l'île), publié pour les clients.
local leaderboards = Leaderboards.new({
	open = function(name: string): any
		-- Les essais de Studio ne vont jamais dans le vrai classement.
		return DataStoreService:GetOrderedDataStore(if RunService:IsStudio() then `{name}_Studio` else name)
	end,
	nameOf = function(userId: number): string
		return Players:GetNameFromUserIdAsync(userId)
	end,
	publish = function(board: Leaderboards.Board)
		ReplicatedStorage:SetAttribute("Leaderboard", HttpService:JSONEncode(board))
	end,
})

-- Records de la semaine : la plus grosse créature de chaque sorte (statues de l'île).
local sizeRecords = SizeRecords.new({
	open = function(name: string): any
		return DataStoreService:GetOrderedDataStore(if RunService:IsStudio() then `{name}_Studio` else name)
	end,
	nameOf = function(userId: number): string
		return Players:GetNameFromUserIdAsync(userId)
	end,
	publish = function(board: SizeRecords.Board)
		ReplicatedStorage:SetAttribute("Records", HttpService:JSONEncode(board))
	end,
})

-- Nom court de la planète pour la liste des joueurs : « Terre », « Nexus 5 ».
local function shortPlanet(planet: number): string
	local level = PlanetCatalog.coreLevel(planet)
	if level then
		return `Nexus {level}`
	end
	local kind = PlanetCatalog.get(planet)
	return kind.Name or Locale.textFor("fr", `planet.{kind.Key}`)
end

-- Liste des joueurs de Roblox (en haut à droite) : rebirths, puis planète en cours.
local function addStats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	local planet = Instance.new("StringValue")
	planet.Name = "Planète"
	planet.Parent = stats
	stats.Parent = player
end

-- Met la liste des joueurs à jour et garde les scores à envoyer au classement.
local function updateStats(player: Player, session: PlayerSession.Session)
	local data = session.sim.data
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats :: any).Rebirths.Value = data.reborn
		local planet = stats:FindFirstChild("Planète") :: StringValue?
		if planet then
			planet.Value = shortPlanet(data.planet)
		end
	end
	leaderboards:submit(player.UserId, "rebirths", data.reborn)
	leaderboards:submit(player.UserId, "nexus", data.coreBest)
end

-- Bonus d'amis : les amis présents de chaque joueur, tels qu'on les lui a montrés.
local shownFriends: { [Player]: { string } } = {}

local function contains(list: { string }, name: string): boolean
	return table.find(list, name) ~= nil
end

-- Compte les amis présents de chacun, règle son bonus et le prévient d'un changement.
local function reviewFriends()
	for player, session in sessions do
		local names = {}
		for other in sessions do
			if other ~= player and areFriends(player, other) then
				table.insert(names, other.DisplayName)
			end
		end
		table.sort(names)
		local data = session.sim.data
		FriendBonus.set(data, #names)
		onboarding:friends(player, #names)
		local before = shownFriends[player]
		if before and table.concat(before, "\n") == table.concat(names, "\n") then
			continue
		end
		shownFriends[player] = names
		local events = {}
		if before then -- pas de message à sa propre arrivée
			local values = { n = FriendBonus.percent(data) }
			for _, name in names do
				if not contains(before, name) then
					table.insert(events, { type = "notice", key = "friends.arrived", values = { name = name, n = values.n } })
				end
			end
			for _, name in before do
				if not contains(names, name) then
					table.insert(events, { type = "notice", key = "friends.left", values = { name = name, n = values.n } })
				end
			end
		end
		updateRemote:FireClient(player, { friends = names, events = events })
		session:flush() -- vitesses et prix suivent le bonus
	end
end

-- Portes ouvertes et visites encore permises, à revoir quand quelque chose change.
local function reviewVisits()
	local ok, problem = pcall(function()
		hub:review()
	end)
	if not ok then
		warn(`Visites : {problem}`)
	end
end

-- Boutique Robux

local function sessionOf(userId: number): PlayerSession.Session?
	local player = Players:GetPlayerByUserId(userId)
	return if player then sessions[player] else nil
end

-- Pluie dorée (chantier 7) : fin de la pluie en cours, en temps du serveur (0 : aucune). Les
-- clients la lisent dans l'attribut « GoldRainEnds » pour afficher le temps restant.
local rainEnds = 0

local function rainActive(): boolean
	return workspace:GetServerTimeNow() < rainEnds
end

-- Lance pour tout le serveur les pluies dorées achetées par ce joueur et pas encore lancées
-- (achat à l'instant, ou achat d'avant une déconnexion).
local function startRains(session: PlayerSession.Session)
	local data = session.sim.data
	if data.goldRains <= 0 then
		return
	end
	while data.goldRains > 0 do
		data.goldRains -= 1
		rainEnds = Store.extendRain(rainEnds, workspace:GetServerTimeNow())
	end
	ReplicatedStorage:SetAttribute("GoldRainEnds", rainEnds)
	for _, other in sessions do
		other.sim.goldRain = true
		if other ~= session then
			other:notify("store.notice.goldRainFrom", { name = session.player.DisplayName })
		end
	end
end

local receiptHooks: Receipts.Hooks = {
	profile = function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		return if player then profiles[player] else nil
	end,
	present = function(userId: number)
		return Players:GetPlayerByUserId(userId) ~= nil
	end,
	granted = function(userId: number, key: string)
		local session = sessionOf(userId)
		if session then
			session:purchased(key)
			startRains(session)
		end
	end,
}

-- Roblox appelle ceci pour chaque achat de produit, et recommence tant que la réponse n'est
-- pas « donné ». Il ne peut y avoir qu'un traitement, posé avant l'arrivée des joueurs.
MarketplaceService.ProcessReceipt = function(receipt)
	local item = Store.itemById(receipt.ProductId, false)
	if not item then
		warn(`Produit inconnu : {receipt.ProductId} (voir StoreConfig)`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, confirmed =
		pcall(Receipts.process, receipt.PlayerId, tostring(receipt.PurchaseId), item.Key, receiptHooks)
	if not ok then
		warn(`Achat non traité : {confirmed}`)
	end
	return if ok and confirmed
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
	local item = Store.itemById(passId, true)
	if not bought or not item then
		return
	end
	local function present()
		return sessions[player] ~= nil
	end
	local owns = StudioTools.trustsPurchases() or Passes.confirm(player.UserId, passId, Passes.ask, present)
	local session = sessions[player]
	if not session then
		return
	end
	if owns then
		session:addPass(item.Key)
	else
		session:notify("store.notice.passLater", {})
	end
end)

-- Achat simulé de la boutique d'essai (Studio seulement) : un produit passe par le même
-- traitement que les vrais achats.
local function simulate(player: Player, item: StoreConfig.Item)
	local session = sessions[player]
	if not session then
		return
	end
	if item.Pass then
		session:addPass(item.Key)
	else
		task.spawn(Receipts.process, player.UserId, `studio-{HttpService:GenerateGUID(false)}`, item.Key, receiptHooks)
	end
end

local function prompt(player: Player, item: StoreConfig.Item)
	if StudioTools.testStore() then
		simulate(player, item)
		return
	end
	if item.Id <= 0 then
		return -- pas encore créé sur Roblox : la boutique affiche « bientôt »
	end
	local ok, problem = pcall(function()
		if item.Pass then
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
		else
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	end)
	if not ok then
		warn(`Fenêtre d'achat impossible : {problem}`)
	end
end

local function publish(session: PlayerSession.Session)
	local entry = slots[session.slot]
	-- La planète affichée est celle où se trouve le joueur : un autre le voit marcher dessus.
	local planet, surface, tiles = session.sim:shownPlanet()
	entry:SetAttribute("Planet", planet)
	entry:SetAttribute("Coarse", CoarsePlanet.encode(tiles, PlanetCatalog.get(planet).TilesPerEdge))
	-- Son avancement, écrit sous sa planète autour de l'île (100 seulement une fois finie).
	entry:SetAttribute("Percent", math.floor(surface.placedCount / math.max(1, surface.totalCount) * 100))
	session.tilesChanged = false
end

local function release(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		updateStats(player, session) -- ses derniers scores partent à la prochaine mise à jour
		hub:remove(session) -- ses visiteurs rentrent sur l'île
		shower:forget(session)
		travelers:forget(session)
		shownFriends[player] = nil
		onboarding:forget(player)
	end
	for slot, owner in taken do
		if owner == player then
			taken[slot] = nil
			slots[slot]:SetAttribute("Owner", 0)
			slots[slot]:SetAttribute("OwnerName", "")
			slots[slot]:SetAttribute("Planet", 0)
			slots[slot]:SetAttribute("Coarse", "")
			slots[slot]:SetAttribute("Percent", 0)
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
	-- Les pass comptent dès les gains de l'absence : à vérifier avant d'ouvrir la partie.
	local passes = StudioTools.passes() or Passes.check(player.UserId, profile.Data.passes, Passes.ask)
	if profiles[player] ~= profile then
		return
	end
	profile.Data.passes = passes

	local session =
		PlayerSession.new(player, slot, profile, restricted :: boolean, updateRemote, hub, prompt)
	StudioTools.prepare(session.sim)
	sessions[player] = session
	session.sim.goldRain = rainActive()
	startRains(session) -- une pluie achetée juste avant une déconnexion
	addStats(player)
	updateStats(player, session)
	pcall(onboarding.track, onboarding, player, session.sim) -- arrivée
	slots[slot]:SetAttribute("Owner", player.UserId)
	slots[slot]:SetAttribute("OwnerName", player.DisplayName)
	publish(session)
	player:SetAttribute("Slot", slot)
	reviewVisits()
end

local function onPlayerRemoving(player: Player)
	badges:forget(player.UserId)
	local profile = profiles[player]
	profiles[player] = nil
	release(player)
	if profile then
		profile:EndSession()
	end
end

StudioTools.watchTurbo()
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
		elseif name == "TestRebirthPoints" then
			session.sim.data.rebirthPoints += value
			session:resend()
		elseif name == "TestUnique" then
			StudioTools.giveUniqueTrees(session.sim, value)
		elseif name == "TestSeeds" then
			-- Des graines Simples, pour essayer la barre de graines.
			local data = session.sim.data
			data.seeds.simple = (data.seeds.simple or 0) + value
			session:resend()
		elseif name == "TestComets" then
			shower:start(value) -- une fois pour tout le serveur, pas par joueur
			break
		elseif name == "TestTraveler" then
			-- 1 à 5 : ce voyageur passe tout de suite (vaisseau, fusée, soucoupe, satellite, astéroïde).
			travelers:start(session, TravelerConfig.Kinds[value])
		elseif name == "TestRare" then
			-- 1 : une dorée, 2 : une arc-en-ciel, à quelques pas du joueur sur sa planète.
			session:spawnRare(if value >= 2 then "rainbow" else "golden")
		elseif name == "TestBig" then
			-- Une créature normale de cette taille (×3 : trois fois plus grande), près du joueur.
			session:spawnRare("normal", value)
		elseif name == "TestEvent" then
			-- 1 : le boss, 2 : le happening, sur la planète où il se trouve (sinon la Terre).
			StudioTools.startEvent(session.sim, value)
			session:flush()
		elseif name == "TestDays" then
			StudioTools.passDays(session.sim, value)
		end
	end
end)

StudioTools.watchStore(function(key: string)
	local item = Store.item(key)
	if not item then
		warn(`Article inconnu : {key}`)
		return
	end
	for player in sessions do
		simulate(player, item)
	end
end, function(passes)
	for _, session in sessions do
		StudioTools.setPasses(session.sim, passes)
	end
end, function(on: boolean)
	ReplicatedStorage:SetAttribute("StoreTest", on)
end)

actionRemote.OnServerEvent:Connect(function(player: Player, action: any, first: any, second: any)
	local session = sessions[player]
	if not session or type(action) ~= "string" then
		return
	end
	-- La pluie de comètes est commune au serveur : ses demandes passent par elle.
	if action == "joined" then
		-- Le client est prêt : où en est la pluie, et ses amis présents (renvoyés au prochain tour).
		shower:join(session)
		shownFriends[player] = nil
	elseif action == "goIsland" then
		if shower:inviting() then
			session:goIsland()
		end
	elseif action == "catchComet" then
		if type(first) == "number" and first == first and first % 1 == 0 then
			shower:tap(session, first)
		end
	elseif action == "catchTraveler" then
		if type(first) == "number" and first == first and first % 1 == 0 then
			travelers:tap(session, first)
		end
	else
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
	local raining = rainActive()
	for _, session in sessions do
		session.sim.goldRain = raining
		session.sim.skyBusy = shower.phase ~= "idle"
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
		if refreshBoard then
			pcall(updateStats, session.player, session)
			pcall(onboarding.track, onboarding, session.player, session.sim)
			pcall(badges.check, badges, session.player.UserId, session.sim.data)
		end
	end
	local members = {}
	for _, session in sessions do
		table.insert(members, session)
	end
	local ok, problem = pcall(function()
		shower:step(dt, members)
		noteShower()
	end)
	if not ok then
		warn(`Erreur de la pluie de comètes : {problem}`)
	end
	local flown, why = pcall(function()
		travelers:step(dt, members, shower.phase ~= "idle")
	end)
	if not flown then
		warn(`Erreur des voyageurs : {why}`)
	end
	if refreshBoard then
		reviewVisits() -- une amitié peut changer, ou sa réponse arriver
		local ok, problem = pcall(reviewFriends)
		if not ok then
			warn(`Bonus d'amis : {problem}`)
		end
	end
end)

local function showFakeBoard()
	local first = Players:GetPlayers()[1]
	StudioTools.showFakeBoard(if first then first.UserId else 1)
end
if RunService:IsStudio() then
	game:GetService("ServerStorage"):GetAttributeChangedSignal("TestBoard"):Connect(function()
		if StudioTools.fakeBoard() then
			showFakeBoard()
		end
	end)
end

-- Le classement : une première lecture peu après le démarrage, puis toutes les deux minutes.
task.spawn(function()
	task.wait(10)
	while true do
		local ok, problem = pcall(function()
			if StudioTools.fakeBoard() then
				showFakeBoard() -- Studio : un faux classement à la place du vrai (aide de test)
				return
			end
			leaderboards:refresh()
		end)
		if not ok then
			warn(`Classement : {problem}`)
		end
		task.wait(LeaderboardConfig.RefreshSeconds)
	end
end)

-- Les records de la semaine : les plus grosses des joueurs présents, puis une sorte relue dans
-- le magasin de Roblox, toutes les `ReadSeconds` secondes.
local function submitRecords()
	for player, session in sessions do
		local best = session.sim.data.weekBiggest
		sizeRecords:submit(player.UserId, player.Name, best.week, best.sizes)
	end
end
task.spawn(function()
	while true do
		local ok, problem = pcall(function()
			sizeRecords:step(Creatures.week(os.time()))
			submitRecords()
		end)
		if not ok then
			warn(`Records : {problem}`)
		end
		task.wait(CreatureConfig.Records.ReadSeconds)
	end
end)

-- À la fermeture du serveur, les derniers scores partent.
game:BindToClose(function()
	for player, session in sessions do
		pcall(updateStats, player, session)
	end
	pcall(function()
		leaderboards:flush()
	end)
	pcall(function()
		submitRecords()
		sizeRecords:flush()
	end)
end)
