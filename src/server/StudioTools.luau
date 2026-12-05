--!strict
-- Aides pour tester, actives dans Studio seulement (jamais dans le jeu publié). Ce sont des
-- attributs de ServerStorage, à poser depuis la barre de commandes, par exemple :
--   game.ServerStorage:SetAttribute("TestMock", true)        partie neuve en mémoire (avant de lancer)
--   game.ServerStorage:SetAttribute("TestCoins", 1000000)    pièces données
--   game.ServerStorage:SetAttribute("TestXp", 5000)          XP donnée (donc des points)
--   game.ServerStorage:SetAttribute("TestRestricted", true)  joueur sans tirage au sort
--   game.ServerStorage:SetAttribute("TestAbsence", 3600)     absence simulée, en secondes
--   game.ServerStorage:SetAttribute("TestTrees", 40)         arbres plantés d'un coup
--   game.ServerStorage:SetAttribute("TestFill", 1)           planète remplie (0,5 : à moitié)
--   game.ServerStorage:SetAttribute("TestVisit", 1)          retour sur la planète terminée 1
--   game.ServerStorage:SetAttribute("TestResource", 50000)   Poussière d'étoile donnée
--   game.ServerStorage:SetAttribute("TestRelics", 3)         reliques données au hasard
--   game.ServerStorage:SetAttribute("TestPlanet", 12)        renaissances jusqu'à la planète 12
--   game.ServerStorage:SetAttribute("TestRebirthPoints", 10) points de l'arbre de rebirth donnés
--   game.ServerStorage:SetAttribute("TestFriends", true)     tous les joueurs sont amis
--   game.ServerStorage:SetAttribute("TestStore", true)       boutique d'essai, sans Robux
--   game.ServerStorage:SetAttribute("TestPasses", "all")     pass possédés ("coins,offline")
--   game.ServerStorage:SetAttribute("TestBuy", "voidSeed")   achat simulé (nom de l'article)
--   game.ServerStorage:SetAttribute("TestUnique", 1)         arbres uniques dans le sac
--   game.ServerStorage:SetAttribute("TestRare", 1)           dorée près du joueur (2 : arc-en-ciel)
--   game.ServerStorage:SetAttribute("TestBig", 3)            créature de taille ×3 près du joueur
--   game.ServerStorage:SetAttribute("TestComets", 5)         pluie de comètes dans 5 secondes
--   game.ServerStorage:SetAttribute("TestTraveler", 1)       un voyageur passe (1 à 5)
--   game.ServerStorage:SetAttribute("TestBoard", true)       faux classement sur le panneau de l'île
--   game.ServerStorage:SetAttribute("TestTurbo", 10)         tout va 10 fois plus vite (voir Turbo)
--   game.ServerStorage:SetAttribute("TestEvent", 1)          boss (2 : happening) sur la planète
--   game.ServerStorage:SetAttribute("TestDays", 1)           un jour passe : cadeau du jour prêt

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local StoreConfig = require(Shared.Config.StoreConfig)
local AnimalRules = require(Shared.Game.AnimalRules)
local EventConfig = require(Shared.Config.EventConfig)
local PlanetEvents = require(Shared.Game.PlanetEvents)
local PlanetSim = require(Shared.Game.PlanetSim)
local SimCore = require(Shared.Game.SimCore)
local Turbo = require(Shared.Game.Turbo)

local StudioTools = {}

-- Le mode turbo : réglé tout de suite puis à chaque changement de l'attribut, et recopié dans
-- ReplicatedStorage pour que le client marche plus vite et affiche les mêmes vitesses.
function StudioTools.watchTurbo()
	if not RunService:IsStudio() then
		return
	end
	local function apply()
		Turbo.set(ServerStorage:GetAttribute("TestTurbo"))
		ReplicatedStorage:SetAttribute("TestTurbo", if Turbo.value > 1 then Turbo.value else nil)
	end
	ServerStorage:GetAttributeChangedSignal("TestTurbo"):Connect(apply)
	apply()
end

local function number(name: string): number
	local value = ServerStorage:GetAttribute(name)
	return if RunService:IsStudio() and type(value) == "number" then value else 0
end

-- Vrai ou faux quand l'attribut impose la réponse, nil sinon.
function StudioTools.restricted(): boolean?
	local value = ServerStorage:GetAttribute("TestRestricted")
	if RunService:IsStudio() and type(value) == "boolean" then
		return value
	end
	return nil
end

-- Vrai ou faux quand l'attribut décide si les joueurs sont amis (les joueurs simulés de
-- Studio ne le sont jamais), nil sinon.
function StudioTools.friends(): boolean?
	local value = ServerStorage:GetAttribute("TestFriends")
	if RunService:IsStudio() and type(value) == "boolean" then
		return value
	end
	return nil
end

-- Vrai quand le panneau du classement montre un faux top 10 (Studio sans accès aux données).
function StudioTools.fakeBoard(): boolean
	return RunService:IsStudio() and ServerStorage:GetAttribute("TestBoard") == true
end

-- Le faux top 10 : des noms inventés, l'avatar du joueur de Studio.
function StudioTools.showFakeBoard(userId: number)
	local function column(top: number): { any }
		local list = {}
		for rank = 1, 10 do
			table.insert(list, { id = userId, name = `Joueur{rank}`, score = math.max(1, top - (rank - 1) * (top // 12)) })
		end
		return list
	end
	local board = { ok = true, rebirths = column(48), nexus = column(36) }
	ReplicatedStorage:SetAttribute("Leaderboard", game:GetService("HttpService"):JSONEncode(board))
end

-- Vrai quand la boutique doit simuler les achats au lieu d'ouvrir ceux de Roblox.
function StudioTools.testStore(): boolean
	return RunService:IsStudio() and ServerStorage:GetAttribute("TestStore") == true
end

-- Dans Studio, Roblox n'enregistre pas les pass achetés en essai : l'achat annoncé suffit.
function StudioTools.trustsPurchases(): boolean
	return RunService:IsStudio()
end

-- Les pass imposés par l'attribut ("all", ou des noms séparés par des virgules), nil sinon.
function StudioTools.passes(): { [string]: boolean }?
	local value = ServerStorage:GetAttribute("TestPasses")
	if not RunService:IsStudio() or type(value) ~= "string" then
		return nil
	end
	local passes: { [string]: boolean } = {}
	for _, item in StoreConfig.Items do
		if item.Pass and (value == "all" or table.find(string.split(value, ","), item.Key)) then
			passes[item.Key] = true
		end
	end
	return passes
end

-- Remplace les pass d'un joueur en pleine partie.
function StudioTools.setPasses(sim: PlanetSim.Sim, passes: { [string]: boolean })
	sim.data.passes = table.clone(passes)
	AnimalRules.sync(sim)
	SimCore.emit(sim, { type = "inventory" })
end

function StudioTools.giveUniqueTrees(sim: PlanetSim.Sim, count: number)
	local data = sim.data
	for _ = 1, count do
		table.insert(data.storedTrees, { id = data.nextTreeId, kind = "unique", planet = data.planet, growth = 0 })
		data.nextTreeId += 1
	end
	if count > 0 then
		SimCore.emit(sim, { type = "inventory" })
	end
end

-- Pose des tuiles jusqu'à la part voulue de la planète (1 : terminée).
function StudioTools.fill(sim: PlanetSim.Sim, share: number)
	local goal = math.floor(math.min(share, 1) * sim.surface.totalCount)
	local start = sim:tileCenter(sim.data.tiles[1])
	while sim.surface.placedCount < goal do
		local tile = SimCore.nearestFrontier(sim, start)
		if not tile then
			return
		end
		sim.data.blocks += 1
		SimCore.placeTile(sim, tile, "test")
	end
end

-- Plante des arbres au hasard jusqu'à en avoir `count`, sans tenir compte de la limite, en
-- agrandissant le sol s'il le faut.
function StudioTools.plantTrees(sim: PlanetSim.Sim, count: number)
	local data = sim.data
	local random = Random.new(5)
	local kinds = LootConfig.Rarities
	StudioTools.fill(sim, math.min(count * 6, sim.surface.totalCount - 20) / sim.surface.totalCount)
	for _, tile in data.tiles do
		if #data.trees >= count then
			break
		end
		if tile % 3 == 0 and not SimCore.occupied(sim)[tile] then
			local level = random:NextInteger(1, 120)
			table.insert(data.trees, {
				id = data.nextTreeId,
				tile = tile,
				kind = kinds[random:NextInteger(1, #kinds)],
				birth = data.clock - 60 * (level - 1) ^ 1.5,
			})
			data.nextTreeId += 1
			sim.occupied = nil
		end
	end
	SimCore.emit(sim, { type = "trees" })
end

-- Donne `amount` de Poussière d'étoile.
function StudioTools.giveResources(sim: PlanetSim.Sim, amount: number)
	if amount > 0 then
		sim.data.stardust += amount
	end
end

-- Termine les planètes et renaît jusqu'à la planète `target`.
function StudioTools.advance(sim: PlanetSim.Sim, target: number)
	if sim.visit or sim.data.planet >= target then
		return
	end
	local arrival = nil
	while sim.data.planet < target do
		StudioTools.fill(sim, 1)
		if not sim:rebirth() then
			break
		end
		-- Sans les annonces de chaque étape : seule la dernière arrivée est montrée.
		arrival = nil
		for _, event in sim:drain() do
			if event.type == "arrival" then
				arrival = event
			end
		end
	end
	SimCore.emit(sim, { type = "rebirth" })
	if arrival then
		SimCore.emit(sim, arrival)
	end
end

-- Fait comme si `days` jours étaient passés depuis le dernier cadeau du jour pris.
function StudioTools.passDays(sim: PlanetSim.Sim, days: number)
	local daily = sim.data.daily
	if daily.day > 0 then
		sim.data.daily = { day = daily.day - math.floor(days), streak = daily.streak }
		SimCore.emit(sim, { type = "inventory" })
	end
end

function StudioTools.giveRelics(sim: PlanetSim.Sim, count: number)
	for _ = 1, count do
		sim:giveRelic()
	end
end

-- À l'arrivée d'un joueur.
function StudioTools.prepare(sim: PlanetSim.Sim)
	sim.data.coins += number("TestCoins")
	sim.data.xp += number("TestXp")
	StudioTools.giveResources(sim, number("TestResource"))
	StudioTools.giveRelics(sim, number("TestRelics"))
	local planet = number("TestPlanet")
	if planet > 0 then
		StudioTools.advance(sim, planet)
	end
	local share = number("TestFill")
	if share > 0 then
		StudioTools.fill(sim, share)
	end
	local trees = number("TestTrees")
	if trees > 0 then
		StudioTools.plantTrees(sim, trees)
	end
	StudioTools.giveUniqueTrees(sim, number("TestUnique"))
end

-- Réagit aux attributs de la boutique d'essai, changés pendant la partie. `buy` reçoit le nom
-- de l'article à acheter, `passes` les pass imposés ; `store` annonce l'état de la boutique
-- d'essai, dès maintenant puis à chaque changement.
function StudioTools.watchStore(
	buy: (key: string) -> (),
	passes: (owned: { [string]: boolean }) -> (),
	store: (on: boolean) -> ()
)
	if not RunService:IsStudio() then
		return
	end
	ServerStorage:GetAttributeChangedSignal("TestStore"):Connect(function()
		store(StudioTools.testStore())
	end)
	store(StudioTools.testStore())
	ServerStorage:GetAttributeChangedSignal("TestPasses"):Connect(function()
		local owned = StudioTools.passes()
		if owned then
			passes(owned)
		end
	end)
	ServerStorage:GetAttributeChangedSignal("TestBuy"):Connect(function()
		local value = ServerStorage:GetAttribute("TestBuy")
		if type(value) == "string" then
			buy(value)
			ServerStorage:SetAttribute("TestBuy", nil) -- pour pouvoir racheter
		end
	end)
end

-- Un événement tout de suite : 1 le boss, 2 le happening, sur la planète où se trouve le joueur
-- si elle en a, sinon sur la Terre.
function StudioTools.startEvent(sim: PlanetSim.Sim, which: number)
	local planet = sim:shownPlanet()
	if not EventConfig.Planets[planet] then
		planet = 1
	end
	sim.event = nil
	if not PlanetEvents.start(sim, if which == 2 then "happening" else "boss", planet) then
		warn("TestEvent : aucune planète à événement n'est accessible")
	end
end

-- Réagit aux attributs changés pendant la partie. `apply` reçoit chaque joueur connecté.
function StudioTools.watch(apply: (name: string, value: number) -> ())
	if not RunService:IsStudio() then
		return
	end
	local names = {
		"TestCoins",
		"TestXp",
		"TestAbsence",
		"TestTrees",
		"TestFill",
		"TestVisit",
		"TestResource",
		"TestRelics",
		"TestPlanet",
		"TestRebirthPoints",
		"TestUnique",
		"TestSeeds",
		"TestRare",
		"TestBig",
		"TestComets",
		"TestTraveler",
		"TestEvent",
		"TestDays",
	}
	for _, name in names do
		ServerStorage:GetAttributeChangedSignal(name):Connect(function()
			local value = number(name)
			if value > 0 then
				apply(name, value)
				-- Un voyage ou un cadeau est un geste : l'attribut est retiré pour pouvoir le
				-- redemander.
				if
					name == "TestVisit"
					or name == "TestRelics"
					or name == "TestPlanet"
					or name == "TestRebirthPoints"
					or name == "TestUnique"
					or name == "TestSeeds"
					or name == "TestRare"
					or name == "TestBig"
					or name == "TestComets"
					or name == "TestTraveler"
					or name == "TestEvent"
					or name == "TestDays"
				then
					ServerStorage:SetAttribute(name, nil)
				end
			end
		end)
	end
end

return StudioTools
