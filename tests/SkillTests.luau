--!strict
-- L'arbre de compétences : points, niveaux maximum, renaissances et effet de chaque branche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local SimCore = require(Shared.Game.SimCore)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Compétences")

-- Le tableau du cahier des charges (PROMPT.md, « Arbre de compétences »).
local EXPECTED: { { any } } = {
	{ "treeSlots", "harvest", 1, 25 },
	{ "greenHands", "harvest", 0.04 },
	{ "bigBag", "harvest", 0.05 },
	{ "fastComposters", "recycle", 0.05 },
	{ "bonusBlocks", "recycle", 0.02 },
	{ "knowledge", "recycle", 0.04 },
	{ "fastPlacers", "build", 0.05 },
	{ "longArms", "build", 0.04 },
	{ "boots", "build", 0.02, 15 },
}

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- L'XP de `points` niveaux de plus.
local function give(sim: PlanetSim.Sim, points: number)
	for _ = 1, points do
		local level, inside = Economy.level(sim.data.xp)
		sim.data.xp += Skills.xpNeeded(level) - inside
	end
end

local function learn(sim: PlanetSim.Sim, key: string, times: number)
	give(sim, times)
	for _ = 1, times do
		check(sim:learn(key), `{key} refusée`)
	end
end

suite:test("les neuf compétences sont celles du cahier des charges", function()
	check(#SkillConfig.Skills == #EXPECTED and #SkillConfig.Branches == 3, "nombre de compétences")
	for index, row in EXPECTED do
		local skill = SkillConfig.Skills[index]
		check(skill.Key == row[1] and skill.Branch == row[2], `compétence {row[1]}`)
		check(skill.PerLevel == row[3] and skill.Cap == row[4], `effet de {row[1]}`)
		for _, language in { Locale.tables.fr, Locale.tables.en } do
			check(language[`skill.{skill.Key}`] and language[`skill.{skill.Key}.desc`], `texte {skill.Key}`)
		end
	end
	return nil
end)

suite:test("un niveau d'XP donne un point, et coûte 300 XP au plus", function()
	local sim = Helpers.newSim()
	check(Skills.points(sim.data) == 0, "point sans niveau")
	check(Skills.xpNeeded(1) == GameConfig.Level.BaseXp, "premier niveau")
	check(Skills.xpNeeded(60) == 300 and Skills.xpNeeded(500) == 300, "coût sans limite")
	give(sim, 3)
	check(Skills.points(sim.data) == 3 and Economy.level(sim.data.xp) == 4, "points par niveau")
	sim.data.xp -= 1
	check(Skills.points(sim.data) == 2, "point avant le niveau")
	local earth = Economy.level(4500) - 1
	local rock = Economy.level(4500 + 5724) - 1
	check(earth >= 24 and earth <= 28, `{earth} points sur la Terre`)
	check(rock - earth >= 17 and rock - earth <= 21, `{rock - earth} points sur la Roche`)
	return `environ {earth} points sur la Terre, {rock - earth} sur la Roche`
end)

suite:test("un point dépensé l'est pour toujours, dans la limite du niveau maximal", function()
	local sim = Helpers.newSim()
	check(not sim:learn("boots"), "sans point")
	give(sim, 12)
	check(not sim:learn("inconnue"), "compétence inconnue")
	for _ = 1, 5 do
		check(sim:learn("greenHands"), "apprentissage")
	end
	check(not sim:learn("greenHands"), "au-delà de 5 sans renaissance")
	check(sim.data.skills.greenHands == 5 and Skills.points(sim.data) == 7, "points débités")
	return nil
end)

suite:test("« Max » et « Tout répartir » dépensent tous les points, sans dépasser les maximums", function()
	local sim = Helpers.newSim()
	check(sim:learnMax("greenHands") == 0 and sim:learnAll() == 0, "sans point")
	give(sim, 3)
	check(sim:learnMax("inconnue") == 0, "compétence inconnue")
	check(sim:learnMax("greenHands") == 3 and sim.data.skills.greenHands == 3, "Max avec 3 points")
	give(sim, 10)
	check(sim:learnMax("greenHands") == 2 and sim.data.skills.greenHands == 5, "Max s'arrête au maximum")
	check(Skills.points(sim.data) == 8, "points restants après Max")
	check(sim:learnAll() == 8 and Skills.points(sim.data) == 0, "Tout répartir dépense tout")
	for _, skill in SkillConfig.Skills do
		local level = Skills.level(sim.data, skill.Key)
		check(level <= Skills.maxLevel(sim.data, skill.Key), `{skill.Key} au-delà du maximum`)
		check(skill.Key == "greenHands" or level == 1, `{skill.Key} : répartition inégale ({level})`)
	end
	-- Plus de points que de place : tout est au maximum, le reste attend.
	give(sim, 100)
	sim:learnAll()
	for _, skill in SkillConfig.Skills do
		check(Skills.level(sim.data, skill.Key) == Skills.maxLevel(sim.data, skill.Key), `{skill.Key} pas au maximum`)
	end
	check(Skills.points(sim.data) > 0, "points gardés quand tout est plein")
	return nil
end)

suite:test("« Composteurs rapides » vide aussi le sac plus vite", function()
	local sim = Helpers.newSim()
	check(close(PlanetSim.depositRate(sim.data), GameConfig.DepositPerSecond), "vitesse de départ")
	learn(sim, "fastComposters", 4)
	check(close(PlanetSim.depositRate(sim.data), GameConfig.DepositPerSecond * 2), "+25 % par niveau")
	return nil
end)

suite:test("chaque renaissance garde les compétences et relève le maximum de 5", function()
	local sim = Helpers.newSim()
	learn(sim, "greenHands", 5)
	Helpers.fill(sim, 0)
	check(sim:rebirth(), "renaissance")
	check(sim.data.skills.greenHands == 5, "compétences perdues")
	check(Skills.maxLevel(sim.data, "greenHands") == 10, "maximum après une renaissance")
	learn(sim, "greenHands", 5)
	check(not sim:learn("greenHands") or sim.data.skills.greenHands <= 10, "maximum dépassé")
	for rebirths = 0, 8 do
		sim.data.rebirths = rebirths
		check(Skills.maxLevel(sim.data, "bigBag") == 5 + 5 * rebirths, `maximum à {rebirths}`)
		check(Skills.maxLevel(sim.data, "boots") == math.min(15, 5 + 5 * rebirths), "arrêt des bottes")
		check(Skills.maxLevel(sim.data, "treeSlots") == math.min(25, 5 + 5 * rebirths), "arrêt des places")
	end
	return nil
end)

suite:test("les places d'arbres vont de 15 à 20, puis 40 après quatre renaissances", function()
	local sim = Helpers.newSim()
	check(Economy.treeLimit(sim.data) == 15, "limite de départ")
	Helpers.fill(sim, 50) -- de la place pour quarante arbres espacés
	sim.data.seeds["1:simple"] = 30
	for _ = 2, 15 do
		check(Helpers.plantSeed(sim, "simple"), "plantation")
	end
	check(not Helpers.plantSeed(sim, "simple"), "seizième sans compétence")
	learn(sim, "treeSlots", 5)
	check(Economy.treeLimit(sim.data) == 20, "cinq places de plus")
	check(Helpers.plantSeed(sim, "simple"), "seizième avec compétence")
	sim.data.rebirths = 4
	learn(sim, "treeSlots", 20)
	check(Economy.treeLimit(sim.data) == 40, `{Economy.treeLimit(sim.data)} places`)
	give(sim, 1)
	check(not sim:learn("treeSlots"), "quarante-et-unième place")
	return nil
end)

suite:test("branche Récolte : plus de pièces et un plus grand sac", function()
	local sim = Helpers.newSim()
	local income, capacity = Economy.coinFactor(sim.data), Economy.bagCapacity(sim.data)
	learn(sim, "greenHands", 5)
	learn(sim, "bigBag", 5)
	check(close(Economy.coinFactor(sim.data), income * 1.2), "pièces")
	check(Economy.bagCapacity(sim.data) == math.floor(capacity * 1.25 + 0.5), "sac")
	sim.data.rebirths, sim.data.bagLevel = 2, 3
	-- Sac de base 50, +20 par niveau : 110 feuilles au niveau 3.
	check(Economy.bagCapacity(sim.data) == math.floor(110 * 1.5 * 1.25 + 0.5), "sac, renaissance et compétence")
	return `{capacity} → {math.floor(capacity * 1.25 + 0.5)} feuilles, +20 % de pièces`
end)

-- Blocs et XP d'un composteur nourri pendant deux minutes.
local function composting(skill: string?, levels: number): (number, number)
	local sim = Helpers.newSim()
	sim.data.trees = {}
	sim.data.rebirths = 10
	if skill then
		learn(sim, skill, levels)
	end
	local xp = sim.data.xp
	sim.data.hopper = 1000
	Helpers.run(sim, 120)
	return sim.data.blocks, sim.data.xp - xp
end

suite:test("branche Recyclage : composteurs rapides, blocs en bonus et XP", function()
	local blocks, xp = composting(nil, 0)
	local faster = composting("fastComposters", 20)
	check(faster >= blocks * 1.8, `{faster} blocs au lieu de {blocks}`)
	local more, sameXp = composting("bonusBlocks", 25)
	check(more > blocks * 1.25 and more < blocks * 1.8, `blocs en bonus : {more} au lieu de {blocks}`)
	check(close(sameXp, xp), "les blocs offerts donnent de l'XP")
	local _, learned = composting("knowledge", 25)
	check(close(learned, xp * 2), `XP : {learned} au lieu de {xp}`)
	-- La chance annoncée, mesurée sur beaucoup de blocs.
	local sim = Helpers.newSim()
	learn(sim, "bonusBlocks", 5)
	local extra, random = 0, Random.new(4)
	for _ = 1, 20000 do
		extra += Skills.bonusBlocks(sim.data, 1, random)
	end
	check(math.abs(extra / 20000 - 0.1) < 0.008, `{extra / 20000} bloc en bonus par bloc`)
	return `en 2 min : {blocks} blocs, {faster} avec composteurs rapides, {more} avec bonus`
end)

suite:test("branche Construction : poseurs plus rapides et pose de plus loin", function()
	local function placed(levels: number): number
		local sim = Helpers.newSim()
		sim.data.rebirths = 10
		sim.data.trees = {}
		if levels > 0 then
			learn(sim, "fastPlacers", levels)
		end
		sim.data.animals["placer_epic:0"] = 1
		sim:equip("placer_epic:0")
		sim.data.blocks = 1000
		local before = sim.surface.placedCount
		Helpers.run(sim, 60)
		return sim.surface.placedCount - before
	end
	local slow, fast = placed(0), placed(20)
	check(fast >= slow * 1.7, `{fast} tuiles au lieu de {slow}`)

	-- Un emplacement juste hors de portée devient accessible.
	local sim = Helpers.newSim()
	sim.data.blocks = 50
	local target: Vector3? = nil
	local reach = GameConfig.Reach.Build
	for tile in sim.surface.frontier do
		local center = sim:tileCenter(tile)
		-- Un point à 1,1 fois la portée de l'emplacement le plus proche.
		local away = center:Cross(Vector3.new(0.2, 0.9, 0.4)).Unit
		local point = (center + away * (reach * 1.1 / sim.surface.radius)).Unit
		local _, distance = SimCore.nearestFrontier(sim :: any, point)
		if distance > reach * 1.02 and distance < reach * 1.18 then
			target = point
			break
		end
	end
	assert(target, "pas de point d'essai")
	local before = sim.surface.placedCount
	sim:step(0.2, target)
	check(sim.surface.placedCount == before, "posé hors de portée")
	learn(sim, "longArms", 5)
	sim:step(0.2, target)
	check(sim.surface.placedCount == before + 1, "la portée n'a pas augmenté")
	learn(sim, "boots", 5)
	check(close(Skills.factor(sim.data, "boots"), 1.1), "vitesse de marche")
	return `en 1 min : {slow} tuiles, {fast} avec poseurs rapides`
end)

suite:test("les compétences comptent aussi hors ligne", function()
	local function away(levels: number): number
		local sim = Helpers.newSim()
		sim.data.rebirths = 10
		if levels > 0 then
			learn(sim, "fastComposters", levels)
		end
		sim.data.hopper = 100000
		return sim:absent(3600).blocks
	end
	local slow, fast = away(0), away(20)
	check(fast >= slow * 1.9, `{fast} blocs au lieu de {slow}`)
	return nil
end)

suite:test("une ancienne partie reçoit ses points, sans rien perdre", function()
	local data = PlayerData.template()
	data.xp = 5000
	data.skills = nil :: any
	local sim = PlanetSim.new(data, 1)
	check(next(sim.data.skills) == nil, "compétences inventées")
	check(sim.data.xp == 5000 and Skills.points(sim.data) == Economy.level(5000) - 1, "points d'une ancienne partie")
	check(Skills.points(sim.data) >= 25, `{Skills.points(sim.data)} points`)
	return `{Skills.points(sim.data)} points pour 5000 XP`
end)

return suite
