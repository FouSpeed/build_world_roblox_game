--!strict
-- Les règles du jeu pour un joueur : arbres, feuilles, sac, composteurs, machines, animaux,
-- tuiles, achats et renaissance. Le serveur l'exécute et décide ; module sans accès au jeu,
-- donc testable seul. La position du joueur est la direction `up` depuis le centre de sa
-- planète (nil s'il n'y est pas).

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local SkillConfig = require(script.Parent.Parent.Config.SkillConfig)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)
local RebirthTree = require(script.Parent.RebirthTree)
local AnimalRules = require(script.Parent.AnimalRules)
local Collection = require(script.Parent.Collection)
local CollectionConfig = require(script.Parent.Parent.Config.CollectionConfig)
local Creatures = require(script.Parent.Creatures)
local PlanetEvents = require(script.Parent.PlanetEvents)
local Daily = require(script.Parent.Daily)
local Economy = require(script.Parent.Economy)
local Guests = require(script.Parent.Guests)
local Offline = require(script.Parent.Offline)
local PlanetUpgrades = require(script.Parent.PlanetUpgrades)
local PlayerData = require(script.Parent.PlayerData)
local Quality = require(script.Parent.Quality)
local Resize = require(script.Parent.Resize)
local Relics = require(script.Parent.Relics)
local SimCore = require(script.Parent.SimCore)
local Skills = require(script.Parent.Skills)
local Store = require(script.Parent.Store)
local TreeRules = require(script.Parent.TreeRules)
local Unlocks = require(script.Parent.Unlocks)
local Visit = require(script.Parent.Visit)

export type Leaf = SimCore.Leaf
export type Event = SimCore.Event

local PlanetSim = {}
PlanetSim.__index = PlanetSim

export type Sim = typeof(setmetatable({} :: SimCore.Sim, PlanetSim))

-- Obstacles au sol : sert au serveur comme au client.
function PlanetSim.obstacles(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine }
): { PlanetSurface.Obstacle }
	local kind = PlanetCatalog.get(planet)
	local n = kind.TilesPerEdge
	-- Le panneau des améliorations, près du portail.
	local list = { { up = CubeSphere.center(CubeSphere.refId(kind.Board, n), n), radius = GameConfig.BoardObstacle } }
	for _, tree in trees do
		table.insert(list, { up = CubeSphere.center(tree.tile, n), radius = GameConfig.Tree.Kinds[tree.kind].Obstacle })
	end
	for _, machine in machines do
		if machine.tile ~= 0 then
			table.insert(
				list,
				{ up = CubeSphere.center(machine.tile, n), radius = GameConfig.Machines[machine.kind].Obstacle }
			)
		end
	end
	return list
end

-- Les zones où le mode Auto n'entre jamais : le portail (il ferait changer de planète). Le
-- joueur, lui, peut y entrer : ce ne sont pas des obstacles.
function PlanetSim.autoForbidden(planet: number): { PlanetSurface.Obstacle }
	local kind = PlanetCatalog.get(planet)
	local n = kind.TilesPerEdge
	return { { up = CubeSphere.center(CubeSphere.refId(kind.Portal, n), n), radius = GameConfig.Reach.Portal } }
end

-- Vrai si rien ne peut être posé sur cette tuile (arbre, machine, départ ou portail).
function PlanetSim.isOccupied(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	tile: number
): boolean
	local kind = PlanetCatalog.get(planet)
	local n = kind.TilesPerEdge
	if
		tile == CubeSphere.refId(kind.Spawn, n)
		or tile == CubeSphere.refId(kind.Portal, n)
		or tile == CubeSphere.refId(kind.Board, n)
	then
		return true
	end
	for _, tree in trees do
		if tree.tile == tile then
			return true
		end
	end
	for _, machine in machines do
		if machine.tile == tile then
			return true
		end
	end
	return false
end

-- Vrai si un arbre ou une machine peut aller sur cette tuile : libre, et à une case au moins
-- des autres objets (la tuile doit en plus être posée).
function PlanetSim.isFree(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	tile: number
): boolean
	return not PlanetSim.isOccupied(planet, trees, machines, tile)
		and not SimCore.crowded(PlanetCatalog.get(planet).TilesPerEdge, trees, machines, tile)
end

-- Prépare la planète en cours : surface, feuilles au sol et animaux.
local function load(self: Sim)
	local data = self.data
	local kind = PlanetCatalog.get(data.planet)
	self.surface = PlanetSurface.new(kind.Radius, kind.TilesPerEdge, data.tiles)
	self.leaves = {}
	self.leafCount = 0
	self.treeTimers = {}
	self.treeTurn = 0
	self.machineTimers = {}
	self.compostWork = 0
	self.depositBudget = 0
	self.buildCooldown = 0
	self.reach = {}
	self.occupied = nil
	self.centers = {}
	self.workers = {}
	self.visit = nil
	self.swapOffer = nil
	if self.extraRun then
		SimCore.emit(self, { type = "extraRun", on = false })
	end
	self.extraRun = nil
	AnimalRules.sync(self)
	TreeRules.ensureTree(self)
	Creatures.reset(self)
end

function PlanetSim.new(data: PlayerData.Data, seed: number?): Sim
	PlayerData.migrate(data)
	local self: Sim = setmetatable({
		data = data,
		events = {},
		restricted = false,
		goldRain = false,
		skyBusy = false,
		random = if seed then Random.new(seed) else Random.new(),
		nextLeafId = 1,
		bagNoticeCooldown = 0,
		eggCooldown = 0,
		bookTimer = 0,
	} :: any, PlanetSim)
	-- Une ancienne partie remplit son carnet avec ce qu'elle a déjà, sans annonce.
	Collection.update(data)
	load(self)
	PlanetEvents.reset(self, seed)
	return self
end

function PlanetSim.kind(self: Sim): PlanetCatalog.PlanetKind
	return PlanetCatalog.get(self.data.planet)
end

function PlanetSim.isComplete(self: Sim): boolean
	return SimCore.isComplete(self)
end

function PlanetSim.tileCenter(self: Sim, tile: number): Vector3
	return SimCore.tileCenter(self, tile)
end

-- La planète où se trouve le joueur (numéro, surface et tuiles posées) : la planète terminée
-- qu'il visite, sinon celle en cours.
function PlanetSim.shownPlanet(self: Sim): (number, PlanetSurface.Surface, { number })
	local visit = self.visit
	if visit then
		return visit.past.planet, visit.surface, visit.tiles
	end
	return self.data.planet, self.surface, self.data.tiles
end

-- Retour sur une planète terminée (voir Visit).
function PlanetSim.enterVisit(self: Sim, planet: number): boolean
	return Visit.enter(self, planet)
end

function PlanetSim.leaveVisit(self: Sim): boolean
	return Visit.leave(self)
end

function PlanetSim.machine(self: Sim, id: number): PlayerData.Machine?
	for _, machine in self.data.machines do
		if machine.id == id then
			return machine
		end
	end
	return nil
end

function PlanetSim.drain(self: Sim): { Event }
	local events = self.events
	self.events = {}
	return events
end

local function notice(self: Sim, key: string, values: { [string]: any }?)
	SimCore.notice(self, key, values)
end

local function machinesChanged(self: Sim)
	self.occupied = nil
	SimCore.emit(self, { type = "machines" })
end

local function advanceTutorial(self: Sim, step: number)
	if self.data.tutorial == step then
		self.data.tutorial = step + 1
	end
end

-- Pour un achat ou une pose : les étapes précédentes sont forcément comprises.
local function skipTutorialTo(self: Sim, step: number)
	self.data.tutorial = math.max(self.data.tutorial, step)
end

local function setMachineTile(self: Sim, machine: PlayerData.Machine, tile: number)
	machine.tile = tile
	machinesChanged(self)
	if machine.kind ~= "basic" then
		skipTutorialTo(self, 6)
	end
end

-- Feuilles versées au composteur par seconde : plus vite avec « Composteurs rapides » et avec
-- les arbres de la planète.
function PlanetSim.depositRate(data: PlayerData.Data): number
	return GameConfig.DepositPerSecond * (1 + GameConfig.DepositPerSkillLevel * Skills.level(data, "fastComposters"))
		* (1 + Economy.treeDepositBonus(data.trees))
		* (1 + data.reborn * RebirthConfig.DepositBonus)
end

local function nearComposter(self: Sim, up: Vector3): boolean
	for _, machine in self.data.machines do
		if
			machine.tile ~= 0
			and SimCore.isComposter(machine.kind)
			and self.surface:distance(SimCore.tileCenter(self, machine.tile), up) <= GameConfig.Reach.Composter
		then
			return true
		end
	end
	return false
end

local function stepPlayer(self: Sim, dt: number, up: Vector3)
	local data = self.data

	-- Ramassage des feuilles
	local capacity = Economy.bagCapacity(data)
	self.bagNoticeCooldown = math.max(0, self.bagNoticeCooldown - dt)
	local reach = Store.pickupReach(data) -- plus grand avec le ramassage automatique
	while true do
		local leaf = SimCore.nearestLeaf(self, up, reach)
		if not leaf then
			break
		end
		local room = math.floor(capacity - data.leaves)
		if room <= 0 then
			if self.bagNoticeCooldown == 0 then
				self.bagNoticeCooldown = 8
				notice(self, "notice.bagFull")
			end
			break
		end
		-- Une feuille qui en vaut plusieurs reste au sol si le sac déborde.
		data.leaves += SimCore.takeLeaf(self, leaf, room, "player")
	end
	if data.leaves >= 3 then
		advanceTutorial(self, 1)
	end

	-- Dépôt au composteur
	if data.leaves > 0 and nearComposter(self, up) then
		self.depositBudget += PlanetSim.depositRate(data) * dt
		local moved = math.min(data.leaves, math.floor(self.depositBudget))
		if moved > 0 then
			self.depositBudget -= moved
			data.leaves -= moved
			data.hopper += moved
			advanceTutorial(self, 1)
			advanceTutorial(self, 2)
		end
	else
		self.depositBudget = 0
	end

	-- Remplissage des emplacements fantômes
	self.buildCooldown = math.max(0, self.buildCooldown - dt)
	if data.blocks >= 1 and self.buildCooldown <= 1e-6 then
		local tile, distance = SimCore.nearestFrontier(self, up)
		if tile and distance <= Economy.buildReach(data) then
			SimCore.placeTile(self, tile, "player")
			-- Arbre de rebirth : d'autres blocs d'un coup, sur les emplacements les plus proches.
			for _ = 1, RebirthTree.bonus(data, "buildCount") do
				local extra, away = SimCore.nearestFrontier(self, up)
				if data.blocks < 1 or not extra or away > Economy.buildReach(data) then
					break
				end
				SimCore.placeTile(self, extra, "player")
			end
			self.buildCooldown = Economy.buildInterval(data)
			advanceTutorial(self, 3)
		end
	end
end

-- Prévient le joueur de la relique qu'il vient de recevoir (rien si `gift` est nil).
local function announce(self: Sim, gift: Relics.Gift?)
	if gift then
		SimCore.emit(self, { type = "relic", key = gift.key, level = gift.level, planet = gift.planet })
		SimCore.emit(self, { type = "inventory" })
	end
end

-- La relique garantie de chaque planète à 100 % qui ne l'a pas encore donnée : celle en
-- cours et, pour les anciennes parties, celles déjà terminées.
local function rewardPlanets(self: Sim)
	local data = self.data
	for _, past in data.history do
		announce(self, Relics.reward(data, past.planet, self.random))
	end
	if SimCore.isComplete(self) then
		announce(self, Relics.reward(data, data.planet, self.random))
	end
end

local function stepMachines(self: Sim, dt: number)
	local data = self.data
	local speed = Economy.speed(data)
	local compostRate = 0

	for _, machine in data.machines do
		if machine.tile == 0 then
			continue
		end
		if SimCore.isComposter(machine.kind) then
			compostRate += Economy.machineRate(machine.kind, machine.level)
		end
	end

	if data.hopper > 0 and compostRate > 0 then
		self.compostWork += dt * speed * compostRate * Economy.recycleFactor(data)
		local units = math.min(math.floor(self.compostWork), data.hopper)
		self.compostWork -= units
		data.hopper -= units
		data.compost += units
		-- En jeu seulement : une relique peut tomber à chaque bloc recyclé.
		for _, gift in Relics.roll(data, SimCore.makeBlocks(self), self.random) do
			announce(self, gift)
		end
	else
		self.compostWork = math.min(self.compostWork, 1)
	end
end

-- Le carnet de collection : relevé de temps en temps ; une trouvaille est annoncée (une seule
-- annonce pour plusieurs à la fois), une fois le carnet ouvert au joueur.
local function stepBook(self: Sim, dt: number)
	self.bookTimer -= dt
	if self.bookTimer > 0 then
		return
	end
	self.bookTimer = CollectionConfig.CheckSeconds
	local news = Collection.update(self.data)
	if #news == 0 then
		return
	end
	SimCore.emit(self, { type = "inventory" })
	if Unlocks.announcements(self.data) then
		local first = news[1]
		SimCore.emit(self, { type = "collected", page = first.page, name = first.name, count = #news })
	end
end

function PlanetSim.step(self: Sim, dt: number, playerUp: Vector3?)
	local data = self.data
	data.playTime += dt
	-- Les arbres de toutes ses planètes grandissent (les pièces viennent des créatures).
	data.clock += dt * Economy.growthSpeed(data)
	Visit.produce(data, dt)
	TreeRules.step(self, dt)
	TreeRules.stepExtra(self, dt)
	-- `playerUp` est sa place sur la planète en cours (rien à ramasser sur une planète terminée).
	if self.visit then
		Visit.step(self, dt)
	elseif playerUp then
		stepPlayer(self, dt, playerUp)
	end
	AnimalRules.step(self, dt)
	Creatures.step(self, dt, if self.visit then nil else playerUp)
	stepMachines(self, dt)
	PlanetEvents.step(self, dt, playerUp)
	rewardPlanets(self)
	stepBook(self, dt)
	-- Le temps du boost ne s'écoule qu'en jeu.
	if data.boost > 0 then
		data.boost = math.max(0, data.boost - dt)
		if data.boost == 0 then
			SimCore.emit(self, { type = "inventory" })
		end
	end
end

-- Boutique Robux (voir Store)

-- Joueur concerné ou non par les règles Roblox sur l'aléatoire.
function PlanetSim.setRestricted(self: Sim, restricted: boolean)
	self.restricted = restricted
	TreeRules.ensureTree(self) -- ses graines du vide ne comptent plus s'il l'est
end

-- Prévient le joueur de ce qu'un produit, déjà ajouté à la partie, vient d'apporter.
function PlanetSim.announcePurchase(self: Sim, key: string)
	SimCore.emit(self, { type = "inventory" })
	notice(self, `store.notice.{key}`)
end

-- Un pass vient d'être acheté.
function PlanetSim.addPass(self: Sim, key: string): boolean
	local item = Store.item(key)
	if not item or not item.Pass or Store.owns(self.data, key) then
		return false
	end
	self.data.passes[key] = true
	AnimalRules.sync(self) -- le pass des animaux change le nombre de places
	SimCore.emit(self, { type = "inventory" })
	notice(self, "store.notice.pass", { pass = key })
	return true
end

-- Gains d'une absence de `seconds` secondes.
function PlanetSim.absent(self: Sim, seconds: number): Offline.Summary
	return Offline.apply(self, seconds)
end

-- Achats : le serveur vérifie avant que le joueur est bien chez le marchand.

function PlanetSim.buy(self: Sim, kind: string): boolean
	if not table.find(GameConfig.ShopOrder, kind) then
		return false
	end
	local data = self.data
	local price = Economy.machinePrice(data, kind)
	if not price then
		notice(self, "notice.maxOwned")
		return false
	end
	if data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	data.coins -= price
	table.insert(data.machines, { id = data.nextMachineId, kind = kind, level = 1, tile = 0 })
	data.nextMachineId += 1
	machinesChanged(self)
	notice(self, "notice.bought", { machine = kind })
	skipTutorialTo(self, 5)
	return true
end

function PlanetSim.upgradeMachine(self: Sim, id: number): boolean
	local machine = PlanetSim.machine(self, id)
	if not machine then
		return false
	end
	local price = Economy.upgradePrice(machine.kind, machine.level)
	if not price then
		return false
	end
	if self.data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	self.data.coins -= price
	machine.level += 1
	machinesChanged(self)
	notice(self, "notice.upgraded")
	skipTutorialTo(self, 6) -- la première amélioration du composteur termine le tutoriel
	return true
end

-- Amélioration des créatures, payée en pièces.
function PlanetSim.upgradeCreature(self: Sim, key: string): boolean
	local data = self.data
	local price = Economy.creatureUpgradePrice(data, key)
	if not price then
		return false
	end
	if data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	data.coins -= price
	data.creatureUpgrades[key] = Economy.creatureLevel(data, key) + 1
	SimCore.emit(self, { type = "inventory" })
	notice(self, "notice.upgraded")
	return true
end

function PlanetSim.upgradeBag(self: Sim): boolean
	local price = Economy.bagPrice(self.data)
	if not price then
		return false
	end
	if self.data.coins < price then
		notice(self, "notice.coins")
		return false
	end
	self.data.coins -= price
	self.data.bagLevel += 1
	notice(self, "notice.upgraded")
	return true
end

function PlanetSim.placeMachine(self: Sim, id: number, tile: number, playerUp: Vector3?): boolean
	local machine = PlanetSim.machine(self, id)
	if self.visit or not machine or machine.tile ~= 0 then
		return false
	end
	if not SimCore.canPlaceAt(self, tile, GameConfig.Machines[machine.kind].Obstacle, playerUp) then
		return false
	end
	setMachineTile(self, machine, tile)
	return true
end

-- Les tuiles libres de la planète, les plus proches d'un arbre d'abord (à égalité : du milieu
-- des arbres). Sans arbre : les plus proches du départ.
function PlanetSim.tilesNearTrees(self: Sim): { number }
	local n = self.surface.tilesPerEdge
	local occupied = SimCore.occupied(self)
	local spots: { Vector3 } = {}
	local middle = Vector3.zero
	for _, tree in self.data.trees do
		local center = CubeSphere.center(tree.tile, n)
		table.insert(spots, center)
		middle += center
	end
	if #spots == 0 then
		local start = CubeSphere.center(CubeSphere.refId(PlanetCatalog.get(self.data.planet).Spawn, n), n)
		table.insert(spots, start)
		middle = start
	end
	local list, nearest, central = {}, {}, {}
	for tile in self.surface.placed do
		if not occupied[tile] then
			local center = CubeSphere.center(tile, n)
			local best = -2
			for _, spot in spots do
				best = math.max(best, center:Dot(spot))
			end
			table.insert(list, tile)
			nearest[tile] = best
			central[tile] = center:Dot(middle)
		end
	end
	table.sort(list, function(a, b)
		if nearest[a] ~= nearest[b] then
			return nearest[a] > nearest[b]
		end
		return if central[a] ~= central[b] then central[a] > central[b] else a < b
	end)
	return list
end

-- « Poser auto » : pose une machine du sac sur la tuile libre la plus proche des arbres, avec
-- la case libre obligatoire autour, jamais sous les pieds du joueur. Renvoie la tuile choisie.
function PlanetSim.autoPlaceMachine(self: Sim, id: number, playerUp: Vector3?): number?
	local machine = PlanetSim.machine(self, id)
	if self.visit or not machine or machine.tile ~= 0 then
		return nil
	end
	local radius = GameConfig.Machines[machine.kind].Obstacle
	local n = self.surface.tilesPerEdge
	for _, tile in PlanetSim.tilesNearTrees(self) do
		if
			not SimCore.crowded(n, self.data.trees, self.data.machines, tile)
			and not SimCore.underFeet(self, tile, radius, playerUp)
		then
			setMachineTile(self, machine, tile)
			return tile
		end
	end
	notice(self, "notice.noRoom")
	return nil
end

-- Reprendre une machine pour la déplacer : possible depuis n'importe où sur sa planète.
function PlanetSim.pickUpMachine(self: Sim, id: number): boolean
	local machine = PlanetSim.machine(self, id)
	if self.visit or not machine or machine.tile == 0 then
		return false
	end
	machine.tile = 0
	self.machineTimers[id] = nil
	machinesChanged(self)
	return true
end

-- Compétences : dépense un point, pour toujours. Possible de partout.
function PlanetSim.learn(self: Sim, key: string): boolean
	local data = self.data
	if not Skills.get(key) or Skills.points(data) < 1 or Skills.level(data, key) >= Skills.maxLevel(data, key) then
		return false
	end
	if not Skills.unlocked(data, key) then
		return false
	end
	data.skills[key] = Skills.level(data, key) + 1
	SimCore.emit(self, { type = "inventory" })
	return true
end

-- « Max » : tous les points disponibles dans une compétence, jusqu'à son maximum.
function PlanetSim.learnMax(self: Sim, key: string): number
	local data = self.data
	if not Skills.get(key) or not Skills.unlocked(data, key) then
		return 0
	end
	local room = Skills.maxLevel(data, key) - Skills.level(data, key)
	local spent = math.max(0, math.min(Skills.points(data), room))
	if spent > 0 then
		data.skills[key] = Skills.level(data, key) + spent
		SimCore.emit(self, { type = "inventory" })
	end
	return spent
end

-- « Tout répartir » : un point à tour de rôle dans chaque compétence ouverte et pas au maximum,
-- jusqu'à ce qu'il n'y ait plus de points (ou plus de place).
function PlanetSim.learnAll(self: Sim): number
	local data = self.data
	local spent = 0
	while Skills.points(data) > 0 do
		local placed = false
		for _, skill in SkillConfig.Skills do
			if Skills.points(data) < 1 then
				break
			end
			if Skills.unlocked(data, skill.Key) and Skills.level(data, skill.Key) < Skills.maxLevel(data, skill.Key) then
				data.skills[skill.Key] = Skills.level(data, skill.Key) + 1
				spent += 1
				placed = true
			end
		end
		if not placed then
			break
		end
	end
	if spent > 0 then
		SimCore.emit(self, { type = "inventory" })
	end
	return spent
end

-- Amélioration de planète, payée en Poussière d'étoile. Le serveur vérifie avant que le joueur
-- est chez le marchand des planètes.
function PlanetSim.buyUpgrade(self: Sim, key: string): boolean
	local data = self.data
	local upgrade = PlanetUpgrades.get(key)
	if not upgrade or not PlanetUpgrades.unlocked(data, upgrade.Family) then
		return false
	end
	local price = PlanetUpgrades.price(data, key)
	if not price then
		return false
	end
	if data.stardust < price then
		notice(self, "notice.stardust")
		return false
	end
	data.stardust -= price
	data.upgrades[key] = PlanetUpgrades.level(data, key) + 1
	SimCore.emit(self, { type = "inventory" })
	notice(self, "notice.upgraded")
	return true
end

-- Reliques (voir Relics) : le serveur vérifie avant que le joueur est sur sa plateforme.

function PlanetSim.placeRelic(self: Sim, planet: number, key: string): boolean
	if not Relics.place(self.data, planet, key) then
		return false
	end
	SimCore.emit(self, { type = "inventory" })
	return true
end

function PlanetSim.removeRelic(self: Sim, planet: number): boolean
	if not Relics.remove(self.data, planet) then
		return false
	end
	SimCore.emit(self, { type = "inventory" })
	return true
end

-- Une relique donnée d'un coup (aide de test).
-- Choisit qui peut venir en visite (voir Guests). Faux si rien n'a changé.
-- Débloque le mode Auto (une seule fois ; gardé au rebirth). Le client a vérifié le favori
-- avec Roblox : le serveur, lui, ne peut pas le savoir.
function PlanetSim.unlockAuto(self: Sim): boolean
	if self.data.autoUnlocked then
		return false
	end
	self.data.autoUnlocked = true
	SimCore.emit(self, { type = "inventory" })
	return true
end

function PlanetSim.setGuests(self: Sim, setting: string): boolean
	if not Guests.isSetting(setting) or self.data.guests == setting then
		return false
	end
	self.data.guests = setting
	SimCore.emit(self, { type = "inventory" })
	return true
end

function PlanetSim.giveRelic(self: Sim)
	announce(self, Relics.give(self.data, self.random))
end

-- Arbres et graines (voir TreeRules)

function PlanetSim.buySeed(self: Sim, seed: string, count: number?): boolean
	return TreeRules.buy(self, seed, count)
end

function PlanetSim.plantSeed(self: Sim, seed: string, tile: number, playerUp: Vector3?): boolean
	return TreeRules.plantSeed(self, seed, tile, playerUp)
end

function PlanetSim.plantStored(self: Sim, id: number, tile: number, playerUp: Vector3?): boolean
	return TreeRules.plantStored(self, id, tile, playerUp)
end

-- « Planter tout » : renvoie le nombre d'arbres plantés.
function PlanetSim.plantAll(self: Sim): number
	return TreeRules.plantAll(self)
end

-- Planète pleine : tirer les graines une par une (voir TreeRules.startExtra).
function PlanetSim.startExtra(self: Sim): boolean
	return TreeRules.startExtra(self)
end

-- Planter sans place : voir TreeRules.plantExtra.
function PlanetSim.plantExtra(self: Sim, seed: string): boolean
	return TreeRules.plantExtra(self, seed)
end

function PlanetSim.answerSwap(self: Sim, accept: boolean): boolean
	return TreeRules.answerSwap(self, accept)
end

-- Réglage : échanger sans demander l'arbre le plus faible contre un plus rare.
function PlanetSim.setAutoSwap(self: Sim, on: boolean)
	self.data.autoSwap = on
	SimCore.emit(self, { type = "inventory" })
end

-- Les statistiques demandées par le menu 📊 : ce que le client ne reçoit pas d'habitude.
function PlanetSim.askStats(self: Sim)
	local data = self.data
	SimCore.emit(self, {
		type = "stats",
		playTime = math.floor(data.playTime),
		catches = data.creatureCatches,
		biggest = data.creatureBiggest,
	})
end

-- Le cadeau du jour (voir Daily). `now` : la date (os.time par défaut). Faux s'il est déjà pris.
function PlanetSim.claimDaily(self: Sim, now: number?): boolean
	local given = Daily.claim(self.data, now or os.time())
	if not given then
		return false
	end
	SimCore.emit(self, { type = "inventory" })
	SimCore.emit(self, { type = "dailyClaimed", streak = given.streak, coins = given.coins, boost = given.boost })
	return true
end

-- Prend la récompense d'une page complète du carnet (voir Collection). Faux sinon.
function PlanetSim.claimPage(self: Sim, page: string): boolean
	if not Collection.claim(self.data, page) then
		return false
	end
	SimCore.emit(self, { type = "inventory" })
	SimCore.emit(self, { type = "pageClaimed", page = page })
	return true
end

-- Réglage : qualité de l'affichage pour un type d'appareil (voir Quality).
function PlanetSim.setQuality(self: Sim, device: any, level: any): boolean
	if not Quality.choose(self.data.quality, device, level) then
		return false
	end
	SimCore.emit(self, { type = "inventory" })
	return true
end

-- Réglage : couper ou remettre la musique ("music") ou les bruitages ("effects").
local SOUND_KINDS = { music = true, effects = true }
function PlanetSim.setMuted(self: Sim, kind: any, muted: any): boolean
	if type(kind) ~= "string" or not SOUND_KINDS[kind] or type(muted) ~= "boolean" then
		return false
	end
	self.data.muted[kind] = if muted then true else nil
	SimCore.emit(self, { type = "inventory" })
	return true
end

function PlanetSim.removeTree(self: Sim, id: number): boolean
	return TreeRules.remove(self, id)
end

-- Animaux (voir AnimalRules)

function PlanetSim.buyEgg(self: Sim, tier: string, count: number?): boolean
	return AnimalRules.buyEgg(self, tier, count)
end

function PlanetSim.openEggs(self: Sim, tier: string, count: number?): boolean
	return AnimalRules.openEggs(self, tier, count)
end

function PlanetSim.buyAnimal(self: Sim, species: string): boolean
	return AnimalRules.buyDirect(self, species)
end

function PlanetSim.equip(self: Sim, key: string): boolean
	return AnimalRules.equip(self, key)
end

function PlanetSim.unequip(self: Sim, index: number): boolean
	return AnimalRules.unequip(self, index)
end

function PlanetSim.fuse(self: Sim, key: string): boolean
	return AnimalRules.fuse(self, key)
end

-- « Équiper les meilleurs ». Faux si rien n'a changé.
function PlanetSim.equipBest(self: Sim): boolean
	return AnimalRules.equipBest(self)
end

-- « Tout fusionner » : renvoie le nombre de fusions.
function PlanetSim.fuseAll(self: Sim): number
	return AnimalRules.fuseAll(self)
end

-- Créatures (voir Creatures)

-- Le joueur appuie sur une créature.
function PlanetSim.catch(self: Sim, id: number, playerUp: Vector3?): boolean
	return Creatures.catch(self, id, playerUp)
end

-- Un visiteur aide le propriétaire de cette partie (voir Creatures.help).
function PlanetSim.help(
	self: Sim,
	helperUp: Vector3?,
	id: number?,
	helperId: number,
	reward: (variant: string, size: number) -> number
): number
	return Creatures.help(self, helperUp, id, helperId, reward)
end

function PlanetSim.creaturesState(self: Sim): { { [string]: any } }
	return Creatures.state(self)
end

-- Événements des planètes (voir PlanetEvents) : un coup sur le boss, un appui sur un objet du
-- happening.
function PlanetSim.eventHit(self: Sim, playerUp: Vector3?, by: string?): boolean
	return PlanetEvents.hit(self, playerUp, by)
end

function PlanetSim.eventTouch(self: Sim, id: number, playerUp: Vector3?, by: string?): boolean
	return PlanetEvents.touch(self, id, playerUp, by)
end

function PlanetSim.eventState(self: Sim): { [string]: any }?
	return PlanetEvents.state(self)
end

-- La créature recherchée en ce moment, nil s'il n'y en a pas.
function PlanetSim.wantedState(self: Sim): { species: string, count: number, goal: number }?
	return Creatures.wanted(self)
end

function PlanetSim.animalsState(self: Sim): { { [string]: any } }
	return AnimalRules.state(self)
end

-- Planète 11 : le niveau monte. Elle grandit et repart presque vide : seuls restent le départ
-- et les cases sous les arbres et le composteur, posés sur la case la plus proche. Le niveau
-- rempli rapporte de la Poussière d'étoile.
local function levelUp(self: Sim): boolean
	local data = self.data
	local level = PlanetCatalog.coreLevel(data.planet) :: number
	rewardPlanets(self)
	local shards = Economy.shardsFor(level)
	data.stardust += shards
	data.coreBest = math.max(data.coreBest, level)

	local oldN = data.tilesPerEdge
	data.planet += 1
	local kind = PlanetCatalog.get(data.planet)
	local n = kind.TilesPerEdge
	local tiles = Resize.startTiles(data.planet)
	local placed: { [number]: boolean } = {}
	for _, tile in tiles do
		placed[tile] = true
	end
	local taken: { [number]: boolean } = {
		[CubeSphere.refId(kind.Spawn, n)] = true,
		[CubeSphere.refId(kind.Portal, n)] = true,
		[CubeSphere.refId(kind.Board, n)] = true,
	}
	local neighbors = CubeSphere.neighbors(n)
	-- La case libre la plus proche de l'ancienne place d'un objet.
	local function move(oldTile: number): number
		local face, i, j = CubeSphere.locate(CubeSphere.center(oldTile, oldN), n)
		local queue = { CubeSphere.tileId(face, i, j, n) }
		local seen: { [number]: boolean } = { [queue[1]] = true }
		local index = 1
		while taken[queue[index]] do
			for _, other in neighbors[queue[index]] do
				if not seen[other] then
					seen[other] = true
					table.insert(queue, other)
				end
			end
			index += 1
		end
		local tile = queue[index]
		taken[tile] = true
		if not placed[tile] then
			placed[tile] = true
			table.insert(tiles, tile)
		end
		return tile
	end
	for _, machine in data.machines do
		if machine.tile ~= 0 then
			machine.tile = move(machine.tile)
		end
	end
	for _, tree in data.trees do
		tree.tile = move(tree.tile)
	end
	data.tiles = tiles
	data.tilesPerEdge = n
	load(self)
	SimCore.emit(self, { type = "rebirth" })
	SimCore.emit(self, { type = "coreLevel", level = level + 1, shards = shards })
	notice(self, "notice.coreLevel", { level = level + 1, n = shards })
	return true
end

-- Rebirth (voir RebirthConfig)

-- Niveaux de Nexus remplis dans cette partie (depuis la planète 1).
function PlanetSim.filledLevels(self: Sim): number
	local level = PlanetCatalog.coreLevel(self.data.planet)
	return if level then level - 1 else 0
end

-- Vrai si le prochain rebirth est possible ; renvoie aussi le niveau de Nexus qu'il demande.
function PlanetSim.canRebirthRun(self: Sim): (boolean, number)
	local required = RebirthTree.requirement(self.data.reborn + 1)
	return not self.visit and PlanetSim.filledLevels(self) >= required, required
end

-- Le rebirth : retour à la planète 1. Les planètes 1 à 10 sont à refaire et Nexus repart du
-- niveau 1 ; pièces, composteur, sac et cristaux repartent à zéro. Les arbres posés issus de
-- graines vont dans l'inventaire avec leur niveau. Le joueur garde le reste et gagne un point
-- pour l'arbre de rebirth.
function PlanetSim.rebirthRun(self: Sim): boolean
	if not PlanetSim.canRebirthRun(self) then
		return false
	end
	local data = self.data
	local points = RebirthConfig.PointsPerRebirth
	local function store(trees: { PlayerData.Tree }, planet: number)
		for _, tree in trees do
			if tree.kind ~= "basic" then
				table.insert(data.storedTrees, {
					id = tree.id,
					kind = tree.kind,
					planet = PlanetCatalog.home(planet),
					growth = data.clock - tree.birth,
				})
			end
		end
	end
	store(data.trees, data.planet)
	for _, past in data.history do
		store(past.trees, past.planet)
	end
	data.history = {}
	data.relicGifts = {} -- chaque planète refaite redonne sa relique
	data.trees = {}
	data.machines = {} -- un composteur neuf, au niveau 1
	data.coins = 0
	data.bagLevel = 0
	data.crystals = 0
	data.creatureUpgrades = {}
	data.reborn += 1
	data.rebirthPoints += points
	PlayerData.startPlanet(data, 1)
	load(self)
	SimCore.emit(self, { type = "rebirth" })
	SimCore.emit(self, { type = "reborn", count = data.reborn, points = points })
	notice(self, "notice.reborn", { n = points })
	return true
end

-- Achat d'une case de l'arbre de rebirth, payée en points. Le serveur vérifie avant que le
-- joueur est devant le panneau.
function PlanetSim.buyNode(self: Sim, key: string): boolean
	local data = self.data
	if RebirthTree.state(data, key) ~= "open" then
		return false
	end
	if data.rebirthPoints < RebirthConfig.NodePrice then
		notice(self, "notice.points")
		return false
	end
	data.rebirthPoints -= RebirthConfig.NodePrice
	data.rebirthTree[key] = true
	AnimalRules.sync(self) -- une place d'animal de plus
	if PlayerData.giveComposters(data) > 0 then
		machinesChanged(self)
		notice(self, "notice.composterGiven")
	else
		notice(self, "notice.upgraded")
	end
	SimCore.emit(self, { type = "inventory" })
	return true
end

-- Le décollage : départ vers la planète suivante, la planète en cours terminée. Sur la planète
-- 11, c'est son niveau qui monte.
function PlanetSim.rebirth(self: Sim): boolean
	if self.visit or not PlanetSim.isComplete(self) then
		return false
	end
	if PlanetCatalog.coreLevel(self.data.planet) then
		return levelUp(self)
	end
	rewardPlanets(self) -- avant de la quitter, si elle vient tout juste d'être finie
	local data = self.data
	local trees = {}
	for _, tree in data.trees do
		table.insert(trees, table.clone(tree))
	end
	table.insert(data.history, {
		planet = data.planet,
		tilesPerEdge = data.tilesPerEdge,
		trees = trees,
	})
	data.rebirths += 1
	data.crystals += GameConfig.Rebirth.Crystals
	PlayerData.startPlanet(data, data.planet + 1)
	load(self)
	SimCore.emit(self, { type = "rebirth" })
	if PlanetSim.kind(self).Perk then
		SimCore.emit(self, { type = "arrival", planet = data.planet }) -- annonce son atout
	end
	notice(self, "notice.rebirth")
	return true
end

return PlanetSim
