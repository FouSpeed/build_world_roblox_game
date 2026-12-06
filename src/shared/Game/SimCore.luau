--!strict
-- Ce que partagent les modules de règles : l'état d'un joueur en jeu et les gestes de base
-- sur sa planète (poser une tuile, trouver une feuille, vérifier un emplacement).

local GameConfig = require(script.Parent.Parent.Config.GameConfig)
local MovementConfig = require(script.Parent.Parent.Config.MovementConfig)
local PlanetCatalog = require(script.Parent.Parent.Config.PlanetCatalog)
local CubeSphere = require(script.Parent.Parent.Planet.CubeSphere)
local PlanetSurface = require(script.Parent.Parent.Planet.PlanetSurface)
local PlayerData = require(script.Parent.PlayerData)
local Skills = require(script.Parent.Skills)

-- `value` : feuilles que celle-ci représente (plus de 1 sous un arbre très rapide).
export type Leaf = { id: number, up: Vector3, value: number }
export type Event = { [string]: any }

-- Un animal au travail sur la planète. Il marche de `from` à `to` en `duration` secondes.
export type Worker = {
	key: string,
	role: string,
	up: Vector3,
	from: Vector3,
	to: Vector3,
	duration: number,
	elapsed: number,
	task: string, -- "idle", "leaf", "tile", "deliver" ou "wander"
	target: number?, -- feuille, tuile ou composteur visé
	charge: number, -- actions prêtes
	load: number, -- feuilles portées par un ramasseur, vidées au composteur
	pause: number,
}

-- Une créature qui se promène sur la planète en cours (voir Creatures). Elle va de `from` à
-- `to` en `duration` secondes, puis s'arrête `pause` secondes.
export type Creature = {
	id: number,
	variant: string, -- "normal", "golden" ou "rainbow"
	species: string, -- sa sorte (voir CreatureConfig.Species)
	size: number, -- sa taille (×1 : normale, voir CreatureConfig.Size)
	from: Vector3,
	to: Vector3,
	duration: number,
	elapsed: number,
	pause: number,
	life: number?, -- secondes avant de s'enfuir (rares seulement) ; nil : elle reste
	starter: boolean?, -- la dorée garantie de la première partie
}

-- La planète terminée sur laquelle se trouve le joueur (voir Visit).
export type Visit = {
	past: PlayerData.PastPlanet,
	surface: PlanetSurface.Surface,
	tiles: { number },
	treeTimers: { [number]: number },
}

-- L'événement en cours sur une planète du joueur (voir PlanetEvents).
export type PlanetEvent = {
	id: number,
	kind: string, -- "boss" ou "happening"
	name: string, -- le boss ou le happening (voir EventConfig.Planets)
	planet: number,
	started: boolean, -- le joueur est arrivé sur place
	left: number, -- secondes pour y aller, puis secondes qui restent
	age: number,
	hp: number,
	health: number,
	up: Vector3?, -- où est le boss
	move: number, -- fois où il a déjà changé de place
	strikes: { [string]: number }, -- dernier coup de chacun (`age`)
	animalDamage: number,
	animalTimer: number,
	-- Les objets du happening : feuilles, géodes, trésor (`hidden` : pas encore trouvé),
	-- coquillages ou pépites.
	-- `wagon` : train jouet, le wagon qui porte ce jouet.
	pieces: { [number]: { up: Vector3, age: number, hp: number, hidden: boolean?, wagon: number? } },
	nextPiece: number,
	spawnTimer: number,
	heat: number, -- trésor : de 1 (froid) à 4 (brûlant)
	clue: Vector3?, -- trésor pas encore trouvé : où mène la flèche
	attackWait: number, -- boss, éruption : secondes avant la prochaine attaque
	-- Boss, éruption : la zone rouge en cours. `forward` et `reach` : la forme de celle d'un boss
	-- (voir BossShapes) ; sans eux, le rond d'un rocher.
	slam: { up: Vector3, left: number, forward: Vector3?, reach: number? }?,
	stunnedUntil: number, -- le joueur est assommé jusque-là (`age`)
	high: boolean, -- marée : la mer est haute
	-- Cristaux chantants : "listen" (la mélodie joue) ou "play" (au joueur), les cristaux dans
	-- l'ordre de la mélodie, ceux déjà rejoués, la manche, l'attente avant la prochaine note et
	-- combien en ont été jouées.
	song: { phase: string, sequence: { number }, progress: number, round: number, wait: number, shown: number }?,
	last: Vector3?, -- course d'anneaux : la place du dernier anneau posé
	run: number, -- train jouet : secondes de route depuis le départ
	reload: { [number]: number }, -- train jouet : secondes avant qu'un wagon vidé reçoive un jouet
	caught: number,
	coins: number,
}

export type Sim = {
	visit: Visit?, -- nil : le joueur n'est pas sur une planète terminée
	data: PlayerData.Data,
	surface: PlanetSurface.Surface,
	leaves: { [number]: Leaf },
	leafCount: number,
	events: { Event },
	restricted: boolean, -- joueur sans tirage au sort payant (règles Roblox)
	goldRain: boolean, -- pluie dorée en cours sur le serveur (réglé par le serveur à chaque tour)
	workers: { Worker },
	random: Random,
	nextLeafId: number,
	treeTimers: { [number]: number },
	treeTurn: number, -- arbre qui commence la tournée de chute des feuilles (TreeRules.step)
	machineTimers: { [number]: number },
	compostWork: number,
	depositBudget: number,
	buildCooldown: number,
	bagNoticeCooldown: number,
	eggCooldown: number, -- secondes avant de pouvoir ouvrir d'autres œufs (éclosion en cours)
	bookTimer: number, -- secondes avant le prochain relevé du carnet de collection
	reach: { [number]: { number } }, -- tuiles à portée de chaque tuile d'arbre
	creatures: { [number]: Creature },
	creatureCount: number,
	nextCreatureId: number,
	spawnTimer: number,
	catchTimers: { [string]: number }, -- par animal ramasseur : créatures prêtes à attraper
	starterId: number?, -- la dorée garantie, tant qu'elle est là
	starterWait: number, -- secondes avant qu'une dorée garantie partie revienne
	combo: number, -- captures du joueur enchaînées (voir CreatureConfig.Combo)
	comboTimer: number, -- secondes qui restent pour enchaîner la suivante
	-- La créature recherchée : sa sorte, combien sont attrapées sur `goal` ; nil pendant la pause
	-- (`wantedWait` secondes) ou avant la fin du tutoriel.
	wanted: { species: string, count: number, goal: number }?,
	wantedWait: number,
	occupied: { [number]: boolean }?,
	centers: { [number]: Vector3 },
	-- Arbre tiré sans place, plus rare que l'arbre `target` : en attente de la réponse du joueur.
	swapOffer: { kind: string, target: number }?,
	-- Planète pleine : graines plantées une par une (voir TreeRules.stepExtra). `planet` et
	-- `visit` disent où : si le joueur change de planète, ça s'arrête.
	extraRun: { wait: number, planet: number, visit: boolean, done: number }?,
	-- Événements des planètes : celui en cours, sinon les secondes avant le prochain.
	event: PlanetEvent?,
	eventWait: number,
	eventId: number,
	eventKind: string, -- la sorte du dernier
	eventRandom: Random,
	skyBusy: boolean, -- pluie de comètes en cours sur le serveur : les événements attendent
}

local SimCore = {}

function SimCore.emit(sim: Sim, event: Event)
	table.insert(sim.events, event)
end

function SimCore.notice(sim: Sim, key: string, values: { [string]: any }?)
	table.insert(sim.events, { type = "notice", key = key, values = values })
end

function SimCore.tileCenter(sim: Sim, tile: number): Vector3
	local center = sim.centers[tile]
	if not center then
		center = CubeSphere.center(tile, sim.surface.tilesPerEdge)
		sim.centers[tile] = center
	end
	return center
end

-- Tuiles d'une planète où rien d'autre ne peut être posé : arbres, machines, départ, portail
-- et panneau des améliorations.
function SimCore.builtTiles(
	planet: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine }
): { [number]: boolean }
	local kind = PlanetCatalog.get(planet)
	local n = kind.TilesPerEdge
	local built: { [number]: boolean } = {
		[CubeSphere.refId(kind.Spawn, n)] = true,
		[CubeSphere.refId(kind.Portal, n)] = true,
		[CubeSphere.refId(kind.Board, n)] = true,
	}
	for _, tree in trees do
		built[tree.tile] = true
	end
	for _, machine in machines do
		if machine.tile ~= 0 then
			built[machine.tile] = true
		end
	end
	return built
end

-- Les tuiles occupées de la planète en cours.
function SimCore.occupied(sim: Sim): { [number]: boolean }
	local occupied = sim.occupied
	if occupied then
		return occupied
	end
	local built = SimCore.builtTiles(sim.data.planet, sim.data.trees, sim.data.machines)
	sim.occupied = built
	return built
end

-- Vrai si un arbre ou une machine posée est sur `tile` ou sur une tuile voisine, diagonales
-- comprises : il faut une case libre entre deux objets, pour que les feuilles tombent.
function SimCore.crowded(
	n: number,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	tile: number
): boolean
	local center = CubeSphere.center(tile, n)
	local side = CubeSphere.center(CubeSphere.neighbors(n)[tile][1], n)
	-- Une voisine en diagonale est à environ 1,41 case ; la suivante en ligne, à 2.
	local limit = math.cos(math.acos(math.clamp(center:Dot(side), -1, 1)) * GameConfig.Spacing)
	local function near(other: number): boolean
		return other ~= 0 and CubeSphere.center(other, n):Dot(center) > limit
	end
	for _, tree in trees do
		if near(tree.tile) then
			return true
		end
	end
	for _, machine in machines do
		if near(machine.tile) then
			return true
		end
	end
	return false
end

-- Vrai si le joueur se tient là où irait un objet de rayon `radius` posé sur `tile`.
function SimCore.underFeet(sim: Sim, tile: number, radius: number, playerUp: Vector3?): boolean
	if not playerUp then
		return false
	end
	local surface = if sim.visit then sim.visit.surface else sim.surface
	local center = CubeSphere.center(tile, surface.tilesPerEdge)
	return surface:distance(center, playerUp) < radius + MovementConfig.FootRadius - 0.6
end

-- Vrai si le joueur peut poser sur `tile` un objet de rayon `radius`, sur la planète où il
-- se trouve ; sinon explique pourquoi. `anywhere` : sans regarder où est le joueur (« Planter
-- tout », décidé par le serveur).
function SimCore.canPlaceAt(sim: Sim, tile: number, radius: number, playerUp: Vector3?, anywhere: boolean?): boolean
	local visit = sim.visit
	local surface = if visit then visit.surface else sim.surface
	local occupied = if visit
		then SimCore.builtTiles(visit.past.planet, visit.past.trees, {})
		else SimCore.occupied(sim)
	if not surface.placed[tile] or occupied[tile] then
		SimCore.notice(sim, "notice.tile")
		return false
	end
	local trees = if visit then visit.past.trees else sim.data.trees
	local machines = if visit then {} else sim.data.machines
	if SimCore.crowded(surface.tilesPerEdge, trees, machines, tile) then
		SimCore.notice(sim, "notice.spacing")
		return false
	end
	if anywhere then
		return true
	end
	if SimCore.underFeet(sim, tile, radius, playerUp) then
		SimCore.notice(sim, "notice.tile") -- le joueur se tient dessus
		return false
	end
	local center = CubeSphere.center(tile, surface.tilesPerEdge)
	if not playerUp or surface:distance(center, playerUp) > GameConfig.Reach.Machine + GameConfig.Reach.Tolerance then
		SimCore.notice(sim, "notice.far")
		return false
	end
	return true
end

function SimCore.isComplete(sim: Sim): boolean
	return sim.surface.placedCount >= sim.surface.totalCount
end

-- Pose un bloc sur un emplacement : tuile enregistrée et XP.
function SimCore.placeTile(sim: Sim, tile: number, by: string)
	local data = sim.data
	if not sim.surface:addTile(tile) then
		return
	end
	table.insert(data.tiles, tile)
	data.blocks -= 1
	Skills.addXp(data, GameConfig.Rewards.XpPerTile)
	SimCore.emit(sim, { type = "tile", tile = tile, by = by })
	if SimCore.isComplete(sim) then
		SimCore.notice(sim, "notice.planetDone")
	end
end

-- L'emplacement vide, voisin d'une tuile posée, le plus proche de `up`.
function SimCore.nearestFrontier(sim: Sim, up: Vector3, skip: { [number]: boolean }?): (number?, number)
	local best, bestDot = nil :: number?, -2
	for tile in sim.surface.frontier do
		local dot = SimCore.tileCenter(sim, tile):Dot(up)
		if (dot > bestDot or (dot == bestDot and best and tile < best)) and not (skip and skip[tile]) then
			best, bestDot = tile, dot
		end
	end
	if not best then
		return nil, math.huge
	end
	return best, sim.surface:distance(SimCore.tileCenter(sim, best), up)
end

function SimCore.nearestLeaf(sim: Sim, up: Vector3, radius: number, skip: { [number]: boolean }?): Leaf?
	-- Compare des cosinus : plus le cosinus est grand, plus la feuille est proche.
	local best: Leaf? = nil
	local bestDot = math.cos(math.min(radius / sim.surface.radius, math.pi)) - 1e-9
	for _, leaf in sim.leaves do
		local dot = leaf.up:Dot(up)
		if dot >= bestDot and not (skip and skip[leaf.id]) then
			best, bestDot = leaf, dot
		end
	end
	return best
end

-- `by` : "player" quand c'est le joueur qui la ramasse.
function SimCore.removeLeaf(sim: Sim, leaf: Leaf, by: string?)
	sim.leaves[leaf.id] = nil
	sim.leafCount -= leaf.value
	SimCore.emit(sim, { type = "leafGone", id = leaf.id, by = by })
end

-- Prend au plus `amount` des feuilles que représente `leaf` ; elle disparaît quand il n'en
-- reste plus. Renvoie le nombre pris.
function SimCore.takeLeaf(sim: Sim, leaf: Leaf, amount: number, by: string?): number
	if amount >= leaf.value then
		SimCore.removeLeaf(sim, leaf, by)
		return leaf.value
	end
	leaf.value -= amount
	sim.leafCount -= amount
	return amount
end

-- Une machine qui transforme les feuilles.
function SimCore.isComposter(kind: string): boolean
	return kind == "basic"
end

-- Transforme les feuilles déjà dans le bloc en cours ; renvoie les blocs obtenus.
function SimCore.makeBlocks(sim: Sim): number
	local data = sim.data
	local cost = PlanetCatalog.get(data.planet).LeavesPerBlock
	local blocks = data.compost // cost
	if blocks > 0 then
		data.compost -= blocks * cost
		Skills.addXp(data, blocks * GameConfig.Rewards.XpPerBlockRecycled)
		-- Chaque décollage donne une chance d'un bloc de plus par bloc (au-delà de 100 %, un de
		-- plus à coup sûr) : les grandes planètes restent rapides.
		local expected = blocks * data.crystals * GameConfig.Rebirth.BlockBonusPerCrystal
		local extra = if expected > 0 then math.floor(expected + sim.random:NextNumber()) else 0
		data.blocks += blocks + extra
	end
	return blocks
end

return SimCore
