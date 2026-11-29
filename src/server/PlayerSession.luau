--!strict
-- Un joueur connecté : exécute ses règles du jeu, vérifie chacune de ses demandes
-- (lieu, distance, fréquence, solde) et lui envoie ce qui a changé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Offline = require(Shared.Game.Offline)
local PlanetSim = require(Shared.Game.PlanetSim)

local ACTIONS_PER_SECOND = 8
local ACTION_BURST = 16
local SNAPSHOT_INTERVAL = 1 -- une image complète au plus par seconde
local MAX_TEXT = 40 -- longueur maximale d'un nom envoyé par le client

-- Ces événements ne font que signaler un changement : le client reçoit la nouvelle liste.
local CHANGES = { machines = true, trees = true, inventory = true, animals = true }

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
	visit: (self: Session, planet: number) -> (),
}

local PlayerSession = {}

local function isInteger(value: any): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 1e9
end

local function isName(value: any): boolean
	return type(value) == "string" and #value <= MAX_TEXT
end

function PlayerSession.new(player: Player, slot: number, profile: any, restricted: boolean, update: RemoteEvent): Session
	local sim = PlanetSim.new(profile.Data)
	sim.restricted = restricted
	local ready = false
	local lastSnapshot = -math.huge
	local tokens = ACTION_BURST
	local lastEconomy = ""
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

	-- Direction du joueur sur sa planète, s'il y est vraiment.
	local function planetUp(): Vector3?
		if session.zone ~= "planet" then
			return nil
		end
		local position = rootPosition()
		if not position then
			return nil
		end
		local relative = position - WorldConfig.planetCenter(slot)
		local _, surface = sim:shownPlanet()
		local radius = surface.radius
		if relative.Magnitude < radius - 4 or relative.Magnitude > radius + 25 then
			return nil
		end
		return relative.Unit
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

	local function nearMerchant(): boolean
		return nearIslandPoint(WorldConfig.Island.MerchantPosition, GameConfig.Reach.Merchant)
	end

	local function nearPlanetMerchant(): boolean
		return nearIslandPoint(WorldConfig.Island.PlanetMerchantPosition, GameConfig.Reach.Merchant)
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
			resources = data.resources,
		}
	end

	-- L'horloge des arbres n'y figure pas : le client la fait avancer lui-même.
	local function economySignature(values: any): string
		local resources = ""
		for _, resource in PlanetCatalog.Resources do
			resources ..= `/{values.resources[resource] or 0}`
		end
		return `{values.coins}/{values.blocks}/{values.leaves}/{values.hopper}/{values.xp}/{values.bagLevel}/`
			.. `{values.crystals}/{values.tutorial}/{values.planet}/{values.placed}{resources}`
	end

	-- La planète terminée visitée, telle que le client doit la dessiner.
	local function visitState()
		local visit = sim.visit
		if not visit then
			return nil
		end
		local piles = {}
		for _, pile in visit.piles do
			table.insert(piles, { id = pile.id, up = pile.up, amount = pile.amount })
		end
		return { planet = visit.past.planet, trees = visit.past.trees, piles = piles }
	end

	-- Les planètes terminées telles que l'observatoire les montre : arbres et ressource au sol.
	local function observatoryState()
		local planets = {}
		for _, past in sim.data.history do
			table.insert(planets, { planet = past.planet, trees = past.trees, waiting = past.waiting })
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
		}
	end

	local function snapshot()
		local leaves = {}
		for _, leaf in sim.leaves do
			table.insert(leaves, { id = leaf.id, up = leaf.up })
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
			restricted = sim.restricted,
			leaves = leaves,
			economy = values,
			zone = session.zone,
			offline = offline,
			visit = visitState(),
			observatory = if session.zone == "observatory" then observatoryState() else nil,
		}
	end

	local function flush()
		local events = sim:drain()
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
			if rebirth then
				session.zone = "planet"
				player:SetAttribute("Zone", session.zone)
			end
			message.snapshot = snapshot()
			local announced = {}
			for _, event in events do
				if event.type == "notice" or event.type == "relic" or event.type == "arrival" then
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
					if kind == "tile" or kind == "leaf" or kind == "leafGone" or kind == "animal" then
						continue
					elseif kind == "visitAnimal" then
						kind = "animal"
						event.type = kind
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

	local function setZone(zone: string)
		session.zone = zone
		player:SetAttribute("Zone", zone)
		if ready then
			local observatory = if zone == "observatory" then observatoryState() else nil
			update:FireClient(player, { zone = zone, observatory = observatory })
		end
	end

	local function nearPlanetPortal(): boolean
		local up = planetUp()
		if not up then
			return false
		end
		local planet, surface = sim:shownPlanet()
		local kind = PlanetCatalog.get(planet)
		local portal = CubeSphere.center(CubeSphere.refId(kind.Portal, kind.TilesPerEdge), kind.TilesPerEdge)
		return surface:distance(up, portal) <= GameConfig.Reach.Portal + GameConfig.Reach.Tolerance
	end

	local function travel(target: any)
		local reach = GameConfig.Reach.Portal + 3
		if session.zone == "planet" then
			-- La planète en cours mène à l'île ; une planète terminée ramène à l'observatoire.
			local destination = if sim.visit then "observatory" else "island"
			if target == destination and nearPlanetPortal() then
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

	local actions: { [string]: (any, any) -> () } = {
		travel = function(target)
			travel(target)
		end,
		visit = function(planet)
			if isInteger(planet) then
				goTo(planet)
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
		buy = function(kind)
			if isName(kind) and nearMerchant() then
				sim:buy(kind)
			end
		end,
		upgradeMachine = function(id)
			if isInteger(id) and nearMerchant() then
				sim:upgradeMachine(id)
			end
		end,
		upgradeBag = function()
			if nearMerchant() then
				sim:upgradeBag()
			end
		end,
		buySeed = function(seed)
			if isName(seed) and nearMerchant() then
				sim:buySeed(seed)
			end
		end,
		buyEgg = function(tier)
			if isName(tier) and nearMerchant() then
				sim:buyEgg(tier)
			end
		end,
		buyAnimal = function(species)
			if isName(species) and nearMerchant() then
				sim:buyAnimal(species)
			end
		end,
		-- Améliorations des planètes : chez le marchand des planètes seulement.
		buyUpgrade = function(key)
			if isName(key) and nearPlanetMerchant() then
				sim:buyUpgrade(key)
			end
		end,
		-- Compétences et animaux : de partout.
		learn = function(key)
			if isName(key) then
				sim:learn(key)
			end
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
		-- Pose et retrait : sur sa planète.
		placeMachine = function(id, tile)
			if isInteger(id) and isInteger(tile) and onPlanet() then
				sim:placeMachine(id, tile, planetUp())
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
		rebirth = function()
			sim:rebirth()
		end,
	}

	local function resend()
		if ready then
			keepNews(sim:drain()) -- l'image complète contient déjà les autres changements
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
			sim.data.lastSeen = os.time()
			flush()
		end,

		handle = function(_, action: string, first: any, second: any)
			if action == "ready" then
				if os.clock() - lastSnapshot >= SNAPSHOT_INTERVAL then
					lastSnapshot = os.clock()
					keepNews(sim:drain()) -- l'image complète contient déjà les autres changements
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
			run(first, second)
			flush()
		end,

		-- Un personnage qui apparaît commence toujours sur sa planète.
		spawned = function(_)
			sim:leaveVisit()
			setZone("planet")
		end,

		-- Retour sur une planète terminée sans passer par l'observatoire (aide de test).
		visit = function(_, planet: number)
			if ready and sim:enterVisit(planet) then
				setZone("planet")
				flush()
			end
		end,

		-- Absence simulée (outil de test).
		absent = function(_, seconds: number)
			leaveTime(seconds)
			resend()
		end,

		resend = function(_)
			resend()
		end,
	}
	player:SetAttribute("Zone", session.zone)
	return session
end

return PlayerSession
