--!strict
-- Un joueur connecté : exécute ses règles du jeu, vérifie chacune de ses demandes
-- (lieu, distance, fréquence, solde) et lui envoie ce qui a changé. En visite chez un autre
-- (zone "guest"), il ne peut que regarder, et aider son ami à attraper ses créatures : ses
-- autres demandes liées à un lieu sont refusées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local EventConfig = require(Shared.Config.EventConfig)
local Creatures = require(Shared.Game.Creatures)
local CreatureConfig = require(Shared.Config.CreatureConfig)
local Economy = require(Shared.Game.Economy)
local AnimalRules = require(Shared.Game.AnimalRules)
local Guests = require(Shared.Game.Guests)
local Offline = require(Shared.Game.Offline)
local BuyMax = require(Shared.Game.BuyMax)
local PlanetSim = require(Shared.Game.PlanetSim)
local SimCore = require(Shared.Game.SimCore)
local Store = require(Shared.Game.Store)
local StoreConfig = require(Shared.Config.StoreConfig)

local GuestHub = require(script.Parent.GuestHub)

local ACTIONS_PER_SECOND = 8
local ACTION_BURST = 16
local SNAPSHOT_INTERVAL = 1 -- une image complète au plus par seconde
local PET_INTERVAL = 1 -- secondes entre deux mises à jour de l'animal qui suit le joueur
local MAX_TEXT = 40 -- longueur maximale d'un nom envoyé par le client

-- Ces événements ne font que signaler un changement : le client reçoit la nouvelle liste.
local CHANGES = { machines = true, trees = true, inventory = true, animals = true }
-- Les seuls événements qu'un visiteur reçoit, sur la planète en cours ou sur une planète
-- terminée. Tout le reste (messages, œufs, reliques) ne regarde que le propriétaire.
local GUEST_EVENTS = {
	current = {
		tile = true,
		leaf = true,
		leafGone = true,
		animal = true,
		creature = true,
		creatureGone = true,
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
	},
	visit = {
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
	},
}

export type Session = {
	player: Player,
	slot: number,
	sim: PlanetSim.Sim,
	zone: string,
	tilesChanged: boolean,
	step: (self: Session, dt: number) -> (),
	handle: (self: Session, action: string, first: any, second: any) -> (),
	spawned: (self: Session) -> (),
	absent: (self: Session, seconds: number) -> (),
	resend: (self: Session) -> (),
	-- Studio : une créature rare ("golden", "rainbow") ou normale, de la taille voulue (au
	-- hasard si absente), près du joueur, sur sa planète.
	spawnRare: (self: Session, variant: string, size: number?) -> boolean,
	visit: (self: Session, planet: number) -> (),
	-- Pluie de comètes : directement sur l'île, d'où qu'il soit (planète, observatoire, visite).
	goIsland: (self: Session) -> (),
	-- Position du personnage, s'il en a un.
	position: (self: Session) -> Vector3?,
	-- Visites entre joueurs (voir GuestHub.Member).
	setting: (self: Session) -> string,
	flush: (self: Session) -> (),
	scene: (self: Session) -> string,
	image: (self: Session) -> { [string]: any },
	changes: (self: Session, events: { any }) -> { [string]: any }?,
	arrive: (self: Session, image: { [string]: any }) -> (),
	receive: (self: Session, news: { [string]: any }) -> (),
	depart: (self: Session, notice: { [string]: any }?) -> (),
	notify: (self: Session, key: string, values: { [string]: any }) -> (),
	doors: (self: Session, open: string) -> (),
	-- Boutique Robux
	purchased: (self: Session, product: string) -> (),
	addPass: (self: Session, pass: string) -> boolean,
}

-- Ouvre la fenêtre d'achat de Roblox pour cet article.
export type Prompt = (player: Player, item: StoreConfig.Item) -> ()

local PlayerSession = {}

local function isInteger(value: any): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 1e9
end

-- Les achats que « Max » peut répéter (pas les œufs : un à la fois, ou 3, ou en automatique).
local MAXABLE = {
	upgradeMachine = true,
	upgradeBag = true,
	upgradeCreature = true,
	buySeed = true,
	buyAnimal = true,
	buyUpgrade = true,
}

local function isName(value: any): boolean
	return type(value) == "string" and #value <= MAX_TEXT
end

-- `guestHub` : les visites du serveur ; sans lui, personne ne peut venir ni partir.
-- `prompt` : les achats Robux ; sans lui, rien ne peut être acheté.
function PlayerSession.new(
	player: Player,
	slot: number,
	profile: any,
	restricted: boolean,
	update: RemoteEvent,
	guestHub: GuestHub.Hub?,
	prompt: Prompt?
): Session
	local hub: GuestHub.Hub = guestHub or GuestHub.new(function()
		return false
	end)
	local sim = PlanetSim.new(profile.Data)
	sim:setRestricted(restricted)
	local ready = false
	local lastSnapshot = -math.huge
	local tokens = ACTION_BURST
	local lastEconomy = ""
	local petTimer = 0
	local lastPet: string? = nil
	local welcome: Offline.Summary? = nil -- bilan de l'absence, envoyé une fois
	local news: { any } = {} -- reliques reçues, pas encore annoncées au joueur
	local session: Session

	-- Une image complète remplace les événements en attente, sauf les annonces de reliques.
	local function keepNews(events: { any })
		for _, event in events do
			if event.type == "relic" then
				table.insert(news, event)
			end
		end
	end

	local function takeNews(): { any }
		local taken = news
		news = {}
		return taken
	end

	local function leaveTime(seconds: number)
		local summary = sim:absent(seconds)
		if summary.seconds >= GameConfig.Offline.SummaryAfter then
			welcome = summary
		end
	end

	-- Ce qui a été produit depuis la dernière visite.
	local lastSeen = sim.data.lastSeen
	if lastSeen > 0 and os.time() > lastSeen then
		leaveTime(os.time() - lastSeen)
	end
	sim.data.lastSeen = os.time()

	local function rootPosition(): Vector3?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			return root.Position
		end
		return nil
	end

	-- Direction du personnage sur la planète montrée par la partie `world`, à l'emplacement
	-- `worldSlot`, s'il s'y trouve vraiment.
	local function upOn(world: PlanetSim.Sim, worldSlot: number): Vector3?
		local position = rootPosition()
		if not position then
			return nil
		end
		local relative = position - WorldConfig.planetCenter(worldSlot)
		local _, surface = world:shownPlanet()
		local radius = surface.radius
		if relative.Magnitude < radius - 4 or relative.Magnitude > radius + 25 then
			return nil
		end
		return relative.Unit
	end

	-- Direction du joueur sur sa propre planète, s'il y est vraiment.
	local function planetUp(): Vector3?
		if session.zone ~= "planet" then
			return nil
		end
		return upOn(sim, slot)
	end

	-- Vrai si le joueur est dans cette zone, à portée d'un point au sol.
	local function nearPoint(zone: string, point: Vector3, reach: number): boolean
		if session.zone ~= zone then
			return false
		end
		local position = rootPosition()
		if not position then
			return false
		end
		local offset = position - point
		return Vector3.new(offset.X, 0, offset.Z).Magnitude <= reach + GameConfig.Reach.Tolerance
			and math.abs(offset.Y) < 30
	end

	local function nearIslandPoint(point: Vector3, reach: number): boolean
		return nearPoint("island", point, reach)
	end

	local function nearPlanetMerchant(): boolean
		return nearIslandPoint(WorldConfig.Island.PlanetMerchantPosition, GameConfig.Reach.Board)
	end

	-- Devant une structure d'œuf ou de graine de l'île (`tier` : nil pour n'importe laquelle de
	-- ce genre).
	local function nearStand(kind: string, tier: string?): boolean
		for index, stand in WorldConfig.Island.Stands do
			if stand.Kind == kind and (tier == nil or stand.Tier == tier) then
				if nearIslandPoint(WorldConfig.standCFrame(index).Position, GameConfig.Reach.Merchant) then
					return true
				end
			end
		end
		return false
	end

	local function nearAltar(): boolean
		return nearIslandPoint(WorldConfig.Island.AltarPosition, GameConfig.Reach.Board)
	end

	local function economy()
		local data = sim.data
		return {
			coins = math.floor(data.coins),
			blocks = data.blocks,
			leaves = data.leaves,
			hopper = data.hopper,
			xp = math.floor(data.xp),
			bagLevel = data.bagLevel,
			crystals = data.crystals,
			rebirths = data.rebirths,
			tutorial = data.tutorial,
			planet = data.planet,
			placed = sim.surface.placedCount,
			clock = data.clock,
			stardust = math.floor(data.stardust),
			boost = math.ceil(data.boost),
		}
	end

	-- L'horloge des arbres n'y figure pas : le client la fait avancer lui-même.
	local function economySignature(values: any): string
		return `{values.coins}/{values.blocks}/{values.leaves}/{values.hopper}/{values.xp}/{values.bagLevel}/`
			.. `{values.crystals}/{values.tutorial}/{values.planet}/{values.placed}/{values.boost}/{values.stardust}`
	end

	-- La planète terminée visitée, telle que le client doit la dessiner.
	local function visitState()
		local visit = sim.visit
		if not visit then
			return nil
		end
		return { planet = visit.past.planet, trees = visit.past.trees }
	end

	-- Les planètes terminées telles que l'observatoire les montre : leurs arbres.
	local function observatoryState()
		local planets = {}
		for _, past in sim.data.history do
			table.insert(planets, { planet = past.planet, trees = past.trees })
		end
		return planets
	end

	local function inventory()
		local data = sim.data
		-- Du passé, le client n'a besoin que des planètes terminées.
		local finished = {}
		for _, past in data.history do
			table.insert(finished, { planet = past.planet })
		end
		return {
			history = finished,
			upgrades = data.upgrades,
			relics = data.relics,
			pedestals = data.pedestals,
			storedTrees = data.storedTrees,
			seeds = data.seeds,
			animals = data.animals,
			active = data.active,
			eggs = data.eggs,
			eggsTotal = data.eggsTotal,
			skills = data.skills,
			guests = data.guests,
			passes = data.passes,
			voidSeeds = data.voidSeeds,
			coreBest = data.coreBest,
			bestPlanet = data.bestPlanet,
			reborn = data.reborn,
			rebirthPoints = data.rebirthPoints,
			rebirthTree = data.rebirthTree,
			creatureUpgrades = data.creatureUpgrades,
			autoUnlocked = data.autoUnlocked,
			autoSwap = data.autoSwap,
			quality = data.quality,
			muted = data.muted,
			daily = data.daily,
			collected = data.collected,
			collectionClaimed = data.collectionClaimed,
			trophies = data.trophies,
		}
	end

	local function snapshot()
		local leaves = {}
		for _, leaf in sim.leaves do
			table.insert(leaves, { id = leaf.id, up = leaf.up, value = leaf.value })
		end
		local values = economy()
		lastEconomy = economySignature(values)
		local offline = welcome
		welcome = nil
		return {
			slot = slot,
			planet = sim.data.planet,
			tiles = sim.data.tiles,
			trees = sim.data.trees,
			machines = sim.data.machines,
			inventory = inventory(),
			animals = sim:animalsState(),
			creatures = sim:creaturesState(),
			wanted = sim:wantedState(),
			restricted = sim.restricted,
			leaves = leaves,
			economy = values,
			zone = session.zone,
			offline = offline,
			planetEvent = sim:eventState(),
			visit = visitState(),
			observatory = if session.zone == "observatory" then observatoryState() else nil,
		}
	end

	-- Ce qu'un visiteur doit savoir de la partie pour afficher les mêmes textes qu'ici.
	local function publicData()
		local data = sim.data
		local finished = {}
		for _, past in data.history do
			table.insert(finished, { planet = past.planet })
		end
		return {
			planet = data.planet,
			rebirths = data.rebirths,
			crystals = data.crystals,
			skills = data.skills,
			upgrades = data.upgrades,
			relics = data.relics,
			pedestals = data.pedestals,
			history = finished,
			clock = data.clock,
			trophies = data.trophies,
			-- Ils changent les pièces affichées sous les arbres.
			passes = data.passes,
			boost = math.ceil(data.boost),
		}
	end

	local lastShared = "" -- dépôt et tuiles posées, tels que les visiteurs les connaissent

	-- Tout ce qu'un visiteur voit : le lieu où se trouve le joueur et la planète montrée.
	local function image()
		local data = sim.data
		local place = Guests.place(session.zone)
		local leaves = {}
		for _, leaf in sim.leaves do
			table.insert(leaves, { id = leaf.id, up = leaf.up, value = leaf.value })
		end
		return {
			slot = slot,
			owner = player.DisplayName,
			place = place,
			planet = data.planet,
			tiles = data.tiles,
			placed = sim.surface.placedCount,
			trees = data.trees,
			machines = data.machines,
			visit = visitState(),
			leaves = leaves,
			animals = sim:animalsState(),
			creatures = if sim.visit then {} else sim:creaturesState(),
			planetEvent = sim:eventState(),
			hopper = data.hopper,
			data = publicData(),
			observatory = if place == "observatory" then observatoryState() else nil,
		}
	end

	-- Ce qui a changé pour les visiteurs, nil si rien. Ne modifie pas les événements.
	local function changes(events: { any }): { [string]: any }?
		local visit = sim.visit
		local allowed: { [string]: boolean } = if visit then GUEST_EVENTS.visit else GUEST_EVENTS.current
		local changed: { [string]: boolean } = {}
		for _, event in events do
			if CHANGES[event.type] then
				changed[event.type] = true
			end
		end
		local sent = {}
		for _, event in events do
			local kind = event.type
			-- Une graine ne se voit que si elle tombe sur la planète montrée.
			local seen = allowed[kind] or (kind == "seed" and event.visit == (visit ~= nil))
			if not seen then
				continue
			end
			local copy = table.clone(event)
			if not (changed.animals and copy.type == "animal") then
				table.insert(sent, copy)
			end
		end

		local data = sim.data
		local news: { [string]: any } = {}
		if #sent > 0 then
			news.events = sent
		end
		if changed.machines and not visit then
			news.machines = data.machines
		end
		if changed.trees then
			news.trees = if visit then visit.past.trees else data.trees
		end
		if changed.animals then
			news.animals = sim:animalsState()
		end
		if changed.inventory then
			news.data = publicData()
		end
		local signature = `{data.hopper}/{sim.surface.placedCount}`
		if signature ~= lastShared or changed.trees then
			lastShared = signature
			news.hopper = data.hopper
			news.placed = sim.surface.placedCount
		end
		if not next(news) then
			return nil
		end
		news.clock = data.clock
		return news
	end

	local function flush()
		local events = sim:drain()
		-- Une renaissance ramène chez soi, même en visite chez un autre.
		for _, event in events do
			if event.type == "rebirth" then
				hub:forget(session)
				session.zone = "planet"
				player:SetAttribute("Zone", session.zone)
			end
		end
		hub:share(session, events)
		local changed: { [string]: boolean } = {}
		local rebirth, moved = false, false
		for _, event in events do
			if event.type == "tile" or event.type == "rebirth" or event.type == "visit" then
				session.tilesChanged = true
			end
			if CHANGES[event.type] then
				changed[event.type] = true
			elseif event.type == "rebirth" then
				rebirth = true
			elseif event.type == "visit" then
				moved = true
			end
		end
		if not ready then
			keepNews(events)
			return
		end

		local message: { [string]: any } = {}
		if rebirth or moved then
			-- Autre planète : le client repart d'une image complète.
			message.snapshot = snapshot()
			local announced = {}
			for _, event in events do
				local kind = event.type
				if
					kind == "notice"
					or kind == "rebirth" -- le client joue le décollage
					or kind == "relic"
					or kind == "arrival"
					or kind == "coreLevel"
					or kind == "reborn"
					or kind == "extraRun"
					or kind == "done" -- le son de l'action
					or kind == "planetEventEnd"
				then
					table.insert(announced, event)
				end
			end
			message.events = announced
		else
			local visit = sim.visit
			local sent = {}
			for _, event in events do
				local kind = event.type
				if visit then
					-- Ce qui se passe sur la planète en cours n'est pas affiché pendant la visite.
					if
						kind == "tile"
						or kind == "leaf"
						or kind == "leafGone"
						or kind == "animal"
						or kind == "creature"
						or kind == "creatureGone"
					then
						continue
					end
				end
				-- La liste complète des animaux remplace leurs déplacements en attente.
				if not CHANGES[kind] and not (changed.animals and kind == "animal") then
					table.insert(sent, event)
				end
			end
			if #sent > 0 then
				message.events = sent
			end
			if changed.machines then
				message.machines = sim.data.machines
			end
			if changed.trees then
				message.trees = if visit then visit.past.trees else sim.data.trees
			end
			if changed.inventory then
				message.inventory = inventory()
			end
			if changed.animals then
				message.animals = sim:animalsState()
			end
			local values = economy()
			local signature = economySignature(values)
			if signature ~= lastEconomy or changed.trees then
				lastEconomy = signature
				message.economy = values
			end
		end
		if next(message) then
			update:FireClient(player, message)
		end
	end

	local function setZone(zone: string, events: { any }?)
		session.zone = zone
		player:SetAttribute("Zone", zone)
		if ready then
			local observatory = if zone == "observatory" then observatoryState() else nil
			update:FireClient(player, { zone = zone, observatory = observatory, events = events })
		end
	end

	-- Vrai si le personnage, à la direction `up`, touche le portail de la planète montrée.
	local function atPortal(world: PlanetSim.Sim, up: Vector3?): boolean
		if not up then
			return false
		end
		local planet, surface = world:shownPlanet()
		local kind = PlanetCatalog.get(planet)
		local portal = CubeSphere.center(CubeSphere.refId(kind.Portal, kind.TilesPerEdge), kind.TilesPerEdge)
		return surface:distance(up, portal) <= GameConfig.Reach.Portal + GameConfig.Reach.Tolerance
	end

	-- En visite, le portail (de la planète ou de l'observatoire) ramène sur l'île.
	local function leaveHost(target: any, reach: number)
		local owner = hub:ownerOf(session) :: Session?
		if not owner or target ~= "island" then
			return
		end
		local atExit = if Guests.place(owner.zone) == "observatory"
			then nearPoint("guest", WorldConfig.returnPortalCFrame(owner.slot).Position, reach)
			else atPortal(owner.sim, upOn(owner.sim, owner.slot))
		if atExit then
			hub:leave(session)
		end
	end

	local function travel(target: any)
		local reach = GameConfig.Reach.Portal + 3
		if session.zone == "guest" then
			leaveHost(target, reach)
		elseif session.zone == "planet" then
			-- La planète en cours mène à l'île ; une planète terminée ramène à l'observatoire.
			local destination = if sim.visit then "observatory" else "island"
			if target == destination and atPortal(sim, planetUp()) then
				session.zone = destination
				sim:leaveVisit() -- le joueur retrouve les règles de la planète en cours
				setZone(destination)
			end
		elseif target == "planet" then
			if nearIslandPoint(WorldConfig.portalCFrame(slot).Position, reach) then
				setZone("planet")
			end
		elseif target == "observatory" then
			if nearIslandPoint(WorldConfig.observatoryPortalCFrame().Position, reach) then
				setZone("observatory")
			end
		elseif target == "island" then
			if nearPoint("observatory", WorldConfig.returnPortalCFrame(slot).Position, reach) then
				setZone("island")
			end
		end
	end

	-- Vrai si le joueur est sur sa plateforme de l'observatoire.
	local function onPlatform(): boolean
		return nearPoint("observatory", WorldConfig.observatoryCenter(slot), WorldConfig.Observatory.Radius)
	end

	-- « Y aller » : depuis sa plateforme, vers une planète terminée.
	local function goTo(planet: number)
		if onPlatform() and sim:enterVisit(planet) then
			-- Le client change de zone avec l'image complète de la planète, envoyée ensuite.
			session.zone = "planet"
			player:SetAttribute("Zone", session.zone)
		end
	end

	local function onPlanet(): boolean
		return session.zone == "planet"
	end

	-- En visite sur la planète d'un ami, le joueur attrape ses créatures pour lui : celle `id`
	-- sur laquelle il appuie, ou, sans `id`, celles qu'il frôle. L'ami a les pièces ; lui en
	-- reçoit une part, comptée comme chez lui. L'ami est prévenu à la première aide.
	local helped: Session? = nil
	local function help(id: number?)
		local owner = hub:ownerOf(session) :: Session?
		if not owner or Guests.place(owner.zone) ~= "planet" then
			return
		end
		local up = upOn(owner.sim, owner.slot)
		local function reward(variant: string, size: number): number
			local value = Economy.creatureValue(sim.data, variant, size) * CreatureConfig.HelperShare
			return math.max(1, math.floor(value + 0.5))
		end
		local gained = 0
		for _ = 1, if id then 1 else 4 do
			local got = owner.sim:help(up, id, player.UserId, reward)
			if got <= 0 then
				break
			end
			gained += got
		end
		if gained > 0 then
			sim.data.coins += gained
			if helped ~= owner then
				helped = owner
				owner:notify("notice.friendHelps", { name = player.DisplayName })
			end
		end
	end

	-- En visite chez un ami, un coup d'épée sur son boss ou un appui sur un objet de son happening.
	local function helpEvent(piece: number?)
		local owner = hub:ownerOf(session) :: Session?
		if not owner or Guests.place(owner.zone) ~= "planet" then
			return
		end
		local up = upOn(owner.sim, owner.slot)
		local by = `friend{player.UserId}`
		if piece then
			owner.sim:eventTouch(piece, up, by)
		elseif owner.sim:eventHit(up, by) then
			local value = Economy.creatureValue(sim.data) * EventConfig.Boss.HelperShare
			sim.data.coins += math.max(1, math.floor(value + 0.5))
		end
	end

	-- Voyage rapide (bouton) : tout de suite sur l'île, à l'observatoire ou sur sa planète en
	-- cours, d'où qu'il soit. Une visite chez un autre se termine d'abord par l'île.
	local function jump(target: string)
		if target ~= "island" and target ~= "observatory" and target ~= "planet" then
			return
		end
		if session.zone == "guest" then
			hub:leave(session) -- départ habituel : il est alors sur l'île
			if target == "island" then
				return
			end
		end
		local visiting = sim.visit ~= nil
		if session.zone == target and not (target == "planet" and visiting) then
			return
		end
		if visiting then
			-- Il quitte une planète terminée : il retrouve les règles de la planète en cours.
			session.zone = target
			sim:leaveVisit()
		end
		setZone(target)
	end

	-- « Y aller » d'un événement : sur la planète où il a lieu, d'où qu'il soit.
	local function goEvent()
		local event = sim.event
		if not event then
			return
		end
		local planet = event.planet
		if session.zone == "guest" then
			hub:leave(session) -- il est alors sur l'île
		end
		if planet == sim.data.planet then
			jump("planet")
		elseif session.zone ~= "planet" or sim:shownPlanet() ~= planet then
			if sim:enterVisit(planet) then
				session.zone = "planet"
				player:SetAttribute("Zone", session.zone)
			elseif sim.visit then
				setZone("planet")
			end
		end
	end

	-- Les achats renvoient vrai s'ils ont réussi (pour « Max », qui les répète).
	local actions: { [string]: (any, any) -> any }
	actions = {
		goEvent = function()
			goEvent()
		end,
		eventHit = function()
			if onPlanet() then
				sim:eventHit(planetUp())
			elseif session.zone == "guest" then
				helpEvent(nil)
			end
		end,
		eventTouch = function(id)
			if not isInteger(id) then
				return
			end
			if onPlanet() then
				sim:eventTouch(id, planetUp())
			elseif session.zone == "guest" then
				helpEvent(id)
			end
		end,
		travel = function(target)
			travel(target)
		end,
		travelTo = function(target)
			if isName(target) then
				jump(target)
			end
		end,
		visit = function(planet)
			if isInteger(planet) then
				goTo(planet)
			end
		end,
		-- Visite chez un autre : par son portail de l'île, s'il le permet.
		join = function(target)
			if
				isInteger(target)
				and target >= 1
				and target <= WorldConfig.SlotCount
				and nearIslandPoint(WorldConfig.portalCFrame(target).Position, GameConfig.Reach.Portal + 3)
			then
				hub:enter(session, target)
			end
		end,
		-- Qui peut venir chez soi : appliqué tout de suite, visiteurs présents compris.
		setGuests = function(setting)
			if isName(setting) and sim:setGuests(setting) then
				hub:review()
			end
		end,
		-- Reliques : sur sa plateforme de l'observatoire seulement.
		placeRelic = function(planet, key)
			if isInteger(planet) and isName(key) and onPlatform() then
				sim:placeRelic(planet, key)
			end
		end,
		removeRelic = function(planet)
			if isInteger(planet) and onPlatform() then
				sim:removeRelic(planet)
			end
		end,
		-- Achats : chez le marchand de l'île seulement.
		-- Le panneau du ciel : sur sa planète (il n'y a plus de marchand sur l'île).
		buy = function(kind)
			if isName(kind) and onPlanet() then
				sim:buy(kind)
			end
		end,
		upgradeMachine = function(id)
			if isInteger(id) and onPlanet() then
				return sim:upgradeMachine(id)
			end
		end,
		upgradeBag = function()
			if onPlanet() then
				return sim:upgradeBag()
			end
		end,
		upgradeCreature = function(key)
			if isName(key) and onPlanet() then
				return sim:upgradeCreature(key)
			end
		end,
		-- Œufs et graines : devant leur structure, sur l'île (une rareté choisie : devant n'importe
		-- laquelle du même genre).
		-- 1 graine ou `LootConfig.Batch` d'un coup.
		buySeed = function(seed, count)
			if
				isName(seed)
				and (count == nil or isInteger(count))
				and (nearStand("seed", seed) or (sim.restricted and nearStand("seed")))
			then
				return sim:buySeed(seed, count)
			end
		end,
		-- 1 œuf ou `LootConfig.Batch` d'un coup, pas avant que les précédents aient éclos.
		buyEgg = function(tier, count)
			if isName(tier) and (count == nil or isInteger(count)) and nearStand("egg", tier) then
				return sim:openEggs(tier, count)
			end
		end,
		buyAnimal = function(species)
			if isName(species) and nearStand("egg") then
				return sim:buyAnimal(species)
			end
		end,
		-- Améliorations des planètes : chez le marchand des planètes seulement.
		buyUpgrade = function(key)
			if isName(key) and nearPlanetMerchant() then
				return sim:buyUpgrade(key)
			end
		end,
		-- Compétences et animaux : de partout.
		learn = function(key)
			if isName(key) then
				sim:learn(key)
			end
		end,
		learnMax = function(key)
			if isName(key) then
				sim:learnMax(key)
			end
		end,
		learnAll = function()
			sim:learnAll()
		end,
		equip = function(key)
			if isName(key) then
				sim:equip(key)
			end
		end,
		unequip = function(index)
			if isInteger(index) then
				sim:unequip(index)
			end
		end,
		fuse = function(key)
			if isName(key) then
				sim:fuse(key)
			end
		end,
		-- Une créature touchée à l'écran : le serveur vérifie qu'elle est assez près.
		catch = function(id)
			if isInteger(id) and onPlanet() then
				sim:catch(id, planetUp())
			elseif isInteger(id) and session.zone == "guest" then
				help(id)
			end
		end,
		-- L'arbre de rebirth : sur l'île, devant son panneau.
		buyNode = function(key)
			if isName(key) and nearAltar() then
				return sim:buyNode(key)
			end
		end,
		-- « Max » : le même achat, répété tant qu'il réussit (mêmes vérifications à chaque fois).
		buyMax = function(name, arg)
			if type(name) == "string" and MAXABLE[name] and Store.canMax(sim.data, name) then
				BuyMax.run(sim, function()
					return actions[name](arg) == true
				end)
			end
		end,
		-- Le rebirth : de partout (le serveur vérifie que Nexus est assez remplie).
		rebirthRun = function()
			sim:rebirthRun()
		end,
		equipBest = function()
			sim:equipBest()
		end,
		fuseAll = function()
			sim:fuseAll()
		end,
		-- « Planter tout » : sur la planète où il se trouve, sans viser de case.
		plantAll = function()
			if onPlanet() then
				sim:plantAll()
			end
		end,
		-- Pose et retrait : sur sa planète.
		placeMachine = function(id, tile)
			if isInteger(id) and isInteger(tile) and onPlanet() then
				sim:placeMachine(id, tile, planetUp())
			end
		end,
		-- « Poser auto » : le serveur choisit la tuile, près des arbres.
		autoPlaceMachine = function(id)
			if isInteger(id) and onPlanet() then
				sim:autoPlaceMachine(id, planetUp())
			end
		end,
		pickUpMachine = function(id)
			if isInteger(id) and onPlanet() then
				sim:pickUpMachine(id)
			end
		end,
		plantSeed = function(seed, tile)
			if isName(seed) and isInteger(tile) and onPlanet() then
				sim:plantSeed(seed, tile, planetUp())
			end
		end,
		plantTree = function(id, tile)
			if isInteger(id) and isInteger(tile) and onPlanet() then
				sim:plantStored(id, tile, planetUp())
			end
		end,
		removeTree = function(id)
			if isInteger(id) and onPlanet() then
				sim:removeTree(id)
			end
		end,
		-- Plus de place : la graine est tirée, puis échange ou perte (voir TreeRules.plantExtra).
		plantExtra = function(seed)
			if isName(seed) and onPlanet() then
				sim:plantExtra(seed)
			end
		end,
		-- Planète pleine, après « Planter tout » : les graines une par une (voir TreeRules.startExtra).
		plantExtraAll = function()
			if onPlanet() then
				sim:startExtra()
			end
		end,
		answerSwap = function(accept)
			if type(accept) == "boolean" then
				sim:answerSwap(accept)
			end
		end,
		askStats = function()
			sim:askStats()
		end,
		-- Le cadeau du jour : de partout, une fois par jour (le serveur vérifie la date).
		claimDaily = function()
			sim:claimDaily()
		end,
		-- La récompense d'une page complète du carnet (vérifiée par Collection).
		claimPage = function(page)
			if isName(page) then
				sim:claimPage(page)
			end
		end,
		setAutoSwap = function(on)
			if type(on) == "boolean" then
				sim:setAutoSwap(on)
			end
		end,
		setQuality = function(device, level)
			sim:setQuality(device, level) -- vérifie le type d'appareil et le niveau
		end,
		setMuted = function(kind, muted)
			sim:setMuted(kind, muted) -- vérifie la sorte de son et la valeur
		end,
		-- Mode Auto : J'aime et favori acceptés dans la fenêtre du client.
		unlockAuto = function()
			sim:unlockAuto()
		end,
		rebirth = function()
			if session.zone ~= "guest" then
				sim:rebirth()
			end
		end,
		-- Boutique Robux : de partout. Roblox ouvre sa propre fenêtre d'achat ; rien n'est donné
		-- ici.
		buyRobux = function(key)
			if prompt and isName(key) and Store.canBuy(sim.data, sim.restricted, key) then
				prompt(player, Store.item(key) :: StoreConfig.Item)
			end
		end,
	}

	-- Vide les événements avant une image complète, qui contient déjà ces changements ; les
	-- visiteurs, eux, les reçoivent.
	local function drainForSnapshot()
		local events = sim:drain()
		hub:share(session, events)
		keepNews(events)
	end

	local function resend()
		if ready then
			drainForSnapshot()
			session.tilesChanged = true
			update:FireClient(player, { snapshot = snapshot(), events = takeNews() })
		end
	end

	session = {
		player = player,
		slot = slot,
		sim = sim,
		zone = "planet",
		tilesChanged = true,

		step = function(_, dt: number)
			tokens = math.min(ACTION_BURST, tokens + ACTIONS_PER_SECOND * dt)
			sim:step(dt, planetUp())
			if session.zone == "guest" then
				help(nil) -- en visite, il attrape pour son ami celles qu'il frôle
			end
			-- Son meilleur animal, qui le suit sur l'île (vu par tous les joueurs).
			petTimer -= dt
			if petTimer <= 0 then
				petTimer = PET_INTERVAL
				local pet = AnimalRules.best(sim.data) or ""
				if pet ~= lastPet then
					lastPet = pet
					player:SetAttribute("Pet", pet)
				end
			end
			sim.data.lastSeen = os.time()
			flush()
		end,

		handle = function(_, action: string, first: any, second: any)
			if action == "ready" then
				if os.clock() - lastSnapshot >= SNAPSHOT_INTERVAL then
					lastSnapshot = os.clock()
					drainForSnapshot()
					ready = true
					update:FireClient(player, { snapshot = snapshot(), events = takeNews() })
				end
				return
			end
			local run = actions[action]
			if not run or not ready or tokens < 1 then
				return
			end
			tokens -= 1
			local start = #sim.events
			run(first, second)
			-- L'action a changé quelque chose (pas seulement un message) : le client joue son son.
			for index = start + 1, #sim.events do
				if sim.events[index].type ~= "notice" then
					local what = if action == "buyMax" and type(first) == "string" then first else nil
					SimCore.emit(sim, { type = "done", action = action, what = what })
					break
				end
			end
			flush()
		end,

		-- Un personnage qui apparaît commence toujours sur sa planète.
		spawned = function(_)
			hub:forget(session)
			sim:leaveVisit()
			setZone("planet")
		end,

		-- Retour sur une planète terminée sans passer par l'observatoire (aide de test).
		visit = function(_, planet: number)
			if ready and sim:enterVisit(planet) then
				hub:forget(session)
				setZone("planet")
				flush()
			end
		end,

		setting = function(_)
			return sim.data.guests
		end,

		flush = function(_)
			flush()
		end,

		scene = function(_)
			local planet = sim:shownPlanet()
			return `{Guests.place(session.zone)}/{planet}`
		end,

		image = function(_)
			return image()
		end,

		changes = function(_, events: { any })
			return changes(events)
		end,

		arrive = function(_, shown: { [string]: any })
			helped = nil -- l'ami sera prévenu de sa première aide
			session.zone = "guest"
			player:SetAttribute("Zone", session.zone)
			update:FireClient(player, { zone = session.zone, guest = { image = shown } })
		end,

		receive = function(_, news: { [string]: any })
			update:FireClient(player, { guest = news })
		end,

		depart = function(_, notice: { [string]: any }?)
			setZone("island", if notice then { notice } else nil)
		end,

		notify = function(_, key: string, values: { [string]: any })
			if ready then
				update:FireClient(player, { events = { { type = "notice", key = key, values = values } } })
			end
		end,

		-- Les portes ouvertes à ce joueur, que son client lit pour griser les autres.
		doors = function(_, open: string)
			player:SetAttribute("Doors", open)
		end,

		-- Absence simulée (outil de test).
		absent = function(_, seconds: number)
			leaveTime(seconds)
			resend()
		end,

		resend = function(_)
			resend()
		end,

		goIsland = function(_)
			if ready then
				jump("island")
				flush()
			end
		end,

		position = function(_)
			return rootPosition()
		end,

		spawnRare = function(_, variant: string, size: number?): boolean
			local up = planetUp()
			if not up or sim.visit then
				return false
			end
			return Creatures.spawnNear(sim, up, variant, size)
		end,

		-- Un produit vient d'être ajouté à la partie (voir Receipts).
		purchased = function(_, product: string)
			sim:announcePurchase(product)
			flush()
		end,

		addPass = function(_, pass: string)
			local added = sim:addPass(pass)
			flush()
			return added
		end,
	}
	player:SetAttribute("Zone", session.zone)
	hub:add(session)
	return session
end

return PlayerSession
