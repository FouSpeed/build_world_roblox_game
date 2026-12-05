--!strict
-- Forme des données sauvegardées. Tout doit pouvoir être enregistré tel quel : nombres,
-- textes, booléens, listes sans trou, tables aux clés textes. Ajouter un champ : le mettre
-- dans `template` (il sera ajouté aux anciennes parties). Changer la forme d'un champ :
-- augmenter VERSION et convertir dans `migrate`. Aucune donnée d'un joueur n'est jetée.

local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)
local PlanetUpgradeConfig = require(script.Parent.Parent.Config.PlanetUpgradeConfig)
local RelicConfig = require(script.Parent.Parent.Config.RelicConfig)
local SkillConfig = require(script.Parent.Parent.Config.SkillConfig)
local Guests = require(script.Parent.Guests)
local RebirthTree = require(script.Parent.RebirthTree)
local Resize = require(script.Parent.Resize)

local VERSION = 14
-- Taille des planètes des parties de la version 1, qui ne l'enregistraient pas.
local V1_TILES_PER_EDGE = { 12, 14 }
-- Machines retirées en version 6 (phase 7) : prix d'achat et de chaque niveau, remboursés.
local V6_REFUNDS = {
	composter = { buy = 220, level = 120 },
	collector = { buy = 100, level = 90 },
	placer = { buy = 320, level = 180 },
}

export type Machine = {
	id: number,
	kind: string,
	level: number,
	tile: number, -- 0 : pas encore placée
}

-- Un arbre planté. Son âge est `clock - birth` (voir `clock`).
export type Tree = { id: number, tile: number, kind: string, birth: number }

-- Un arbre rangé dans l'inventaire : il ne pousse pas.
export type StoredTree = {
	id: number,
	kind: string,
	planet: number, -- planète d'origine, la seule où le replanter (sauf l'arbre unique)
	growth: number, -- secondes de pousse
}

export type PastPlanet = {
	planet: number,
	tilesPerEdge: number,
	trees: { Tree },
}

export type Data = {
	version: number,
	planet: number, -- numéro dans PlanetCatalog ; 0 tant que rien n'est commencé
	bestPlanet: number, -- planète la plus loin atteinte, gardée au rebirth (ouvre œufs et graines)
	tilesPerEdge: number, -- taille de la planète quand les tuiles ont été enregistrées
	rebirths: number,
	crystals: number,
	xp: number,
	coins: number,
	leaves: number, -- dans le sac
	hopper: number, -- feuilles déposées, en attente des composteurs
	compost: number, -- feuilles déjà dans le bloc en cours de fabrication
	blocks: number,
	bagLevel: number,
	tiles: { number },
	machines: { Machine },
	nextMachineId: number,
	trees: { Tree },
	nextTreeId: number,
	storedTrees: { StoredTree },
	seeds: { [string]: number }, -- graine → quantité, plantable sur toutes les planètes
	animals: { [string]: number }, -- "espèce:étoiles" → quantité
	active: { string }, -- animaux au travail, mêmes clés que `animals`
	eggs: { [string]: number }, -- type d'œuf → œufs ouverts, pour la garantie
	eggsTotal: number,
	skills: { [string]: number }, -- compétence → niveau
	upgrades: { [string]: number }, -- amélioration de planète → niveau
	clock: number, -- secondes comptées pour la pousse des arbres
	lastSeen: number, -- date (os.time) de la dernière présence ; 0 : jamais
	history: { PastPlanet }, -- planètes terminées et leurs arbres
	-- Poussière d'étoile : la seule ressource, versée par les planètes terminées et par Nexus.
	-- Elle arrive par petits bouts (nombre à virgule) ; on montre la partie entière.
	stardust: number,
	relics: { [string]: number }, -- relique → niveau
	pedestals: { [string]: string }, -- planète (en texte) → relique posée sur son socle
	relicGifts: { [string]: boolean }, -- planète (en texte) → relique garantie déjà donnée
	tutorial: number,
	playTime: number,
	guests: string, -- qui peut venir en visite (voir Guests)
	-- Boutique Robux (voir Store)
	passes: { [string]: boolean }, -- pass possédés, redemandés à Roblox à chaque connexion
	boost: number, -- secondes de boost restantes, en jeu
	voidSeeds: number, -- graines du vide, plantables sur toutes les planètes
	goldRains: number, -- pluies dorées achetées, pas encore lancées sur le serveur (chantier 7)
	receipts: { string }, -- numéros des achats déjà donnés, pour ne jamais les donner deux fois
	coreBest: number, -- planète 11 : plus haut niveau rempli
	-- Rebirth (voir RebirthConfig) : retours à la planète 1, points à dépenser, cases prises
	-- dans l'arbre de rebirth.
	reborn: number,
	rebirthPoints: number,
	rebirthTree: { [string]: boolean },
	creatureUpgrades: { [string]: number }, -- améliorations des créatures, en pièces
	-- Phase 8 : la dorée garantie de la première partie est déjà attrapée (gardée au rebirth).
	-- Le premier œuf au moins Rare se repère avec `eggsTotal == 0`.
	starterGolden: boolean,
	-- Version 14 (chantier 4) : créatures attrapées depuis la dernière dorée ou arc-en-ciel (voir
	-- CreatureConfig.GoldenPity), et captures par sorte (« ladybug ») et par sorte rare
	-- (« ladybug/golden »), pour le futur carnet de collection. Gardées au rebirth.
	creatureLuck: number,
	creatureCatches: { [string]: number },
	-- La plus grosse de chaque sorte attrapée par le joueur lui-même (taille, ×1 : normale) : de
	-- tous les temps, et de la semaine `week` (voir Creatures.week) pour les records de l'île.
	creatureBiggest: { [string]: number },
	weekBiggest: { week: number, sizes: { [string]: number } },
	-- Le mode Auto (pilote automatique), débloqué en aimant le jeu et en le mettant en favori.
	autoUnlocked: boolean,
	autoSwap: boolean, -- réglage : échanger sans demander l'arbre le plus faible contre un plus rare
	-- Réglage : qualité de l'affichage choisie par type d'appareil ("touch", "computer"), voir Quality.
	quality: { [string]: string },
	-- Réglage : sons coupés ("music", "effects" ; absent = joué).
	muted: { [string]: boolean },
	-- Chantier 5 : le cadeau du jour (voir Daily). `day` : jour (UTC) du dernier cadeau pris, 0 :
	-- jamais ; `streak` : cadeaux pris en tout (un jour manqué ne le remet pas à zéro).
	daily: { day: number, streak: number },
	-- Le carnet de collection (voir Collection) : trouvailles (« animals:collector_rare ») et pages
	-- dont la récompense est prise. Gardés au rebirth.
	collected: { [string]: boolean },
	collectionClaimed: { [string]: boolean },
	-- Badges Roblox déjà remis (voir BadgeRules), pour ne pas les redemander à chaque fois.
	badges: { [string]: boolean },
	-- Planètes (en texte) dont le boss a été battu au moins une fois : leur trophée y reste.
	trophies: { [string]: boolean },
}

local PlayerData = {
	VERSION = VERSION,
}

function PlayerData.template(): Data
	return {
		version = VERSION,
		planet = 0,
		bestPlanet = 0,
		tilesPerEdge = 0,
		rebirths = 0,
		crystals = 0,
		xp = 0,
		coins = 0,
		leaves = 0,
		hopper = 0,
		compost = 0,
		blocks = 0,
		bagLevel = 0,
		tiles = {},
		machines = {},
		nextMachineId = 1,
		trees = {},
		nextTreeId = 1,
		storedTrees = {},
		seeds = {},
		animals = {},
		active = {},
		eggs = {},
		eggsTotal = 0,
		skills = {},
		upgrades = {},
		clock = 0,
		lastSeen = 0,
		history = {},
		stardust = 0,
		relics = {},
		pedestals = {},
		relicGifts = {},
		tutorial = 1,
		playTime = 0,
		guests = Guests.Default,
		passes = {},
		boost = 0,
		voidSeeds = 0,
		goldRains = 0,
		receipts = {},
		coreBest = 0,
		reborn = 0,
		rebirthPoints = 0,
		rebirthTree = {},
		creatureUpgrades = {},
		starterGolden = false,
		creatureLuck = 0,
		creatureCatches = {},
		creatureBiggest = {},
		weekBiggest = { week = 0, sizes = {} },
		autoUnlocked = false,
		autoSwap = false,
		quality = {},
		muted = {},
		daily = { day = 0, streak = 0 },
		collected = {},
		collectionClaimed = {},
		badges = {},
		trophies = {},
	}
end

function PlayerData.animalKey(species: string, stars: number): string
	return `{species}:{stars}`
end

function PlayerData.parseAnimal(key: string): (string, number)
	local species, stars = string.match(key, "^(.-):(%d+)$")
	return species or key, tonumber(stars) or 0
end

-- Version 7 → 8 : les graines ne sont plus liées à une planète. "planète:graine" devient
-- "graine", et les graines d'une même sorte venues de plusieurs planètes s'additionnent.
local function mergeSeeds(data: Data)
	local merged: { [string]: number } = {}
	for key, count in data.seeds do
		local seed = string.match(key, "^%d+:(.+)$") or key
		merged[seed] = (merged[seed] or 0) + count
	end
	data.seeds = merged
end

-- Vrai si un arbre rangé, venu de la planète `origin`, se replante sur la planète `planet`.
function PlayerData.sameHome(origin: number, planet: number): boolean
	return PlanetCatalog.home(origin) == PlanetCatalog.home(planet)
end

-- Donne les composteurs de l'arbre de rebirth qui manquent, dans le sac (à poser), au niveau
-- du meilleur composteur. Renvoie le nombre donné.
function PlayerData.giveComposters(data: Data): number
	local wanted = 1 + RebirthTree.bonus(data, "composters")
	local count, level = 0, 1
	for _, machine in data.machines do
		if machine.kind == "basic" then
			count += 1
			level = math.max(level, machine.level)
		end
	end
	local given = 0
	while count + given < wanted do
		table.insert(data.machines, { id = data.nextMachineId, kind = "basic", level = level, tile = 0 })
		data.nextMachineId += 1
		given += 1
	end
	return given
end

-- Installe le joueur au début de la planète `index` : ce qui repart à zéro au décollage
-- (feuilles et blocs) est remis ici, le reste n'est pas touché. Le composteur suit le joueur
-- avec son niveau ; les pièces et l'amélioration du sac aussi.
function PlayerData.startPlanet(data: Data, index: number)
	local kind = PlanetCatalog.get(index)
	assert(kind, `Planète inconnue : {index}`)
	local n = kind.TilesPerEdge

	data.planet = index
	data.bestPlanet = math.max(data.bestPlanet or 0, index)
	data.tilesPerEdge = n
	data.leaves = 0
	data.hopper = 0
	data.compost = 0
	data.blocks = 0

	data.tiles = Resize.startTiles(index)

	local level = 1
	for _, machine in data.machines do
		if machine.kind == "basic" then
			level = math.max(level, machine.level)
		end
	end
	data.machines = {
		{ id = data.nextMachineId, kind = "basic", level = level, tile = CubeSphere.refId(kind.Composter, n) },
	}
	data.nextMachineId += 1
	PlayerData.giveComposters(data)
	data.trees = {
		{ id = data.nextTreeId, tile = CubeSphere.refId(kind.Tree, n), kind = "basic", birth = data.clock },
	}
	data.nextTreeId += 1
end

-- Version 1 → 2 : les arbres reçoivent un numéro et un âge, les planètes leur taille.
local function fromVersion1(data: Data)
	local function upgrade(trees: { Tree })
		for _, tree in trees do
			if tree.id == nil then
				tree.id = data.nextTreeId
				data.nextTreeId += 1
			end
			if tree.birth == nil then
				tree.birth = data.clock
			end
		end
	end
	if data.planet > 0 then
		data.tilesPerEdge = V1_TILES_PER_EDGE[data.planet] or PlanetCatalog.get(data.planet).TilesPerEdge
	end
	upgrade(data.trees)
	for _, past in data.history do
		past.tilesPerEdge = V1_TILES_PER_EDGE[past.planet] or PlanetCatalog.get(past.planet).TilesPerEdge
		upgrade(past.trees)
	end
end

-- Version 9 → 10 : les animaux recycleurs n'existent plus ; chacun devient un ramasseur de
-- même rareté et avec autant d'étoiles, y compris parmi les animaux au travail.
local function recyclersToCollectors(data: Data)
	local function convert(key: string): string
		local converted = string.gsub(key, "^recycler_", "collector_")
		return converted
	end
	local animals = {}
	for key, count in data.animals do
		local new = convert(key)
		animals[new] = (animals[new] or 0) + count
	end
	data.animals = animals
	for index, key in data.active do
		data.active[index] = convert(key)
	end
end

-- Version 12 → 13 : moins de bonus, mais plus forts. Rien n'est perdu : les points des
-- compétences retirées reviennent (ils sont recomptés d'après le niveau), la Poussière d'étoile
-- des améliorations retirées est rendue, et les niveaux des reliques retirées passent à la
-- relique de pièces.
local function simplifyBonuses(data: Data)
	for _, key in SkillConfig.Removed do
		data.skills[key] = nil
	end
	for _, upgrade in PlanetUpgradeConfig.Removed do
		local level = data.upgrades[upgrade.Key] or 0
		local growth = if upgrade.Endless then PlanetUpgradeConfig.EndlessPriceGrowth else PlanetUpgradeConfig.PriceGrowth
		for index = 0, level - 1 do
			data.stardust += math.floor(PlanetUpgradeConfig.Price * growth ^ index + 0.5)
		end
		data.upgrades[upgrade.Key] = nil
	end
	for _, key in RelicConfig.Removed do
		local level = data.relics[key] or 0
		if level > 0 then
			data.relics.coins = math.min(RelicConfig.MaxLevel, (data.relics.coins or 0) + level)
		end
		data.relics[key] = nil
	end
	-- Les socles en trop (un par relique) et ceux qui portaient une relique retirée se vident.
	for planet, key in data.pedestals do
		if (tonumber(planet) or 0) > RelicConfig.Pedestals or data.relics[key] == nil then
			data.pedestals[planet] = nil
		end
	end
end

-- Met une partie chargée au format actuel, adapte ses planètes à leur taille actuelle et
-- démarre la première planète si besoin.
function PlayerData.migrate(data: Data)
	local loaded = data.version
	if data.version < 2 then
		fromVersion1(data)
	end
	data.version = math.max(data.version, VERSION)
	data.skills = data.skills or {}
	data.upgrades = data.upgrades or {}
	-- Version 10 → 11 : une seule ressource. Les anciennes (Humus, Quartz… Éclats de noyau) et
	-- celle qui attendait au sol des planètes terminées deviennent de la Poussière d'étoile.
	local old = data :: any
	if loaded < 11 then
		local total = 0
		for _, amount in old.resources or {} do
			total += amount
		end
		for _, past in old.history do
			total += math.floor(past.waiting or 0)
		end
		data.stardust = total
	end
	data.stardust = data.stardust or 0
	old.resources = nil
	for _, past in old.history do
		past.waiting = nil
	end
	-- Version 3 → 4 : les reliques. Les planètes déjà terminées donneront la leur à
	-- l'ouverture de la partie (voir PlanetSim).
	data.relics = data.relics or {}
	data.pedestals = data.pedestals or {}
	data.relicGifts = data.relicGifts or {}
	data.guests = data.guests or Guests.Default -- visites entre joueurs (phase 5)
	-- Version 4 → 5 : boutique Robux et arbre unique.
	data.passes = data.passes or {}
	data.boost = data.boost or 0
	data.voidSeeds = data.voidSeeds or 0
	data.receipts = data.receipts or {}
	-- Version 5 → 6 : le composteur est la seule machine ; les autres sont remboursées.
	local kept = {}
	for _, machine in data.machines do
		local refund = V6_REFUNDS[machine.kind]
		if refund then
			data.coins += refund.buy + refund.level * (machine.level - 1)
		else
			table.insert(kept, machine)
		end
	end
	data.machines = kept
	-- Version 6 : au-delà de la planète 10, la planète 11 à niveaux remplace les planètes
	-- générées. Une partie sur la planète 14 est sur la planète 11 au niveau 4 ; les planètes
	-- générées 11 et plus déjà terminées disparaissent, leurs arbres vont dans l'inventaire.
	data.coreBest = data.coreBest or math.max(0, data.planet - PlanetCatalog.Count - 1)
	data.reborn = data.reborn or 0
	data.rebirthPoints = data.rebirthPoints or 0
	-- Version 11 → 12 : l'arbre de rebirth remplace l'autel. Ses achats sont rendus sous forme
	-- de points : un par rebirth déjà fait.
	if loaded < 12 then
		data.rebirthTree = {}
		data.rebirthPoints = data.reborn * RebirthConfig.PointsPerRebirth
	end
	old.altar = nil
	data.rebirthTree = data.rebirthTree or {}
	data.creatureUpgrades = data.creatureUpgrades or {}
	-- Version 6 → 7 : la dorée garantie est pour les toutes nouvelles parties seulement.
	if loaded < 7 then
		data.starterGolden = data.playTime > 60
	end
	data.creatureLuck = data.creatureLuck or 0 -- version 13 → 14
	data.creatureCatches = data.creatureCatches or {}
	data.creatureBiggest = data.creatureBiggest or {}
	data.weekBiggest = data.weekBiggest or { week = 0, sizes = {} }
	data.autoUnlocked = data.autoUnlocked or false
	data.autoSwap = data.autoSwap or false
	data.quality = data.quality or {}
	data.muted = data.muted or {}
	data.daily = data.daily or { day = 0, streak = 0 }
	data.collected = data.collected or {}
	data.collectionClaimed = data.collectionClaimed or {}
	data.badges = data.badges or {}
	data.trophies = data.trophies or {}
	data.goldRains = data.goldRains or 0 -- chantier 7
	mergeSeeds(data) -- sans effet sur une partie déjà convertie
	local history = {}
	for _, past in data.history do
		if past.planet <= PlanetCatalog.Count then
			table.insert(history, past)
		else
			for _, tree in past.trees do
				if tree.kind ~= "basic" then
					table.insert(data.storedTrees, {
						id = tree.id,
						kind = tree.kind,
						planet = PlanetCatalog.Count,
						growth = data.clock - tree.birth,
					})
				end
			end
		end
	end
	data.history = history
	-- Version 8 → 9 : œufs et graines ouverts planète après planète. Une partie garde ceux
	-- qu'elle a déjà pu atteindre (planète en cours, terminées, œufs déjà ouverts).
	if loaded < 9 then
		local best = math.max(data.planet, data.bestPlanet or 0)
		for _, past in data.history do
			best = math.max(best, past.planet)
		end
		for _, tier in LootConfig.Tiers do
			if (data.eggs[tier.Key] or 0) > 0 then
				best = math.max(best, tier.Planet)
			end
		end
		data.bestPlanet = best
	end
	recyclersToCollectors(data) -- sans effet sur une partie déjà convertie
	if loaded < 13 then
		simplifyBonuses(data)
	end
	if data.planet == 0 then
		PlayerData.startPlanet(data, 1)
	end
	Resize.apply(data)
end

return PlayerData
