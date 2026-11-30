--!strict
-- Grille, bords, obstacles et déplacement sur la planète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared.Config.MovementConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local CoarsePlanet = require(Shared.Planet.CoarsePlanet)
local SphereMath = require(Shared.Planet.SphereMath)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local N = 12
local RADIUS = 50
local suite = Harness.suite("Planète et déplacement")

local function rect(list: { number }, face: PlanetCatalog.FaceName, i0: number, i1: number, j0: number, j1: number)
	for j = j0, j1 do
		for i = i0, i1 do
			table.insert(list, CubeSphere.tileId(CubeSphere.faceIndex(face), i, j, N))
		end
	end
end

-- Forme d'essai avec des trous, un anneau, un passage étroit et un bord en escalier.
local function prototypeTiles(): { number }
	local filled = {}
	rect(filled, "Top", 0, 11, 0, 11)
	rect(filled, "Front", 4, 7, 0, 11)
	rect(filled, "Bottom", 4, 7, 0, 11)
	rect(filled, "Back", 4, 7, 0, 11)
	for step = 0, 5 do
		rect(filled, "Right", step, 11 - step, 11 - step, 11 - step)
	end
	local holes = {}
	rect(holes, "Top", 2, 3, 7, 8)
	rect(holes, "Top", 8, 8, 4, 4)
	rect(holes, "Bottom", 5, 6, 5, 6)
	rect(holes, "Back", 6, 7, 4, 7)
	local removed = {}
	for _, tile in holes do
		removed[tile] = true
	end
	local result = {}
	for _, tile in filled do
		if not removed[tile] then
			table.insert(result, tile)
		end
	end
	return result
end

local function fullTiles(n: number): { number }
	local tiles = {}
	for tile = 1, CubeSphere.tileCount(n) do
		table.insert(tiles, tile)
	end
	return tiles
end

local function prototype(): PlanetSurface.Surface
	return PlanetSurface.new(RADIUS, N, prototypeTiles())
end

local function full(): PlanetSurface.Surface
	return PlanetSurface.new(RADIUS, N, fullTiles(N))
end

local spawnUp = CubeSphere.direction(CubeSphere.faceIndex("Top"), 5.5, 3.5, N)

local function step(state: PlanetMotor.State, surface: PlanetSurface.Surface, move: Vector3, frame: number, jump: boolean?)
	PlanetMotor.step(state, { move = move, jumpHeld = jump == true, jumpPressed = false }, frame, surface, MovementConfig)
end

local function walk(
	state: PlanetMotor.State,
	surface: PlanetSurface.Surface,
	move: Vector3,
	seconds: number,
	frame: number,
	jump: boolean?
)
	for _ = 1, math.round(seconds / frame) do
		step(state, surface, move, frame, jump)
		if move.Magnitude > 0 then
			move = SphereMath.tangentUnit(move, state.up) * move.Magnitude
		end
	end
end

suite:test("chaque direction tombe dans la bonne tuile", function()
	for faceIndex = 1, 6 do
		for i = 0, N - 1 do
			for j = 0, N - 1 do
				for _, offset in { { 0.5, 0.5 }, { 0.02, 0.02 }, { 0.98, 0.98 } } do
					local up = CubeSphere.direction(faceIndex, i + offset[1], j + offset[2], N)
					local f, a, b = CubeSphere.locate(up, N)
					check(f == faceIndex and a == i and b == j, `tuile {faceIndex}/{i}/{j} -> {f}/{a}/{b}`)
				end
			end
		end
	end
	return nil
end)

suite:test("chaque tuile a quatre voisines, réciproques", function()
	for _, planet in PlanetCatalog.Planets do
		local neighbors = CubeSphere.neighbors(planet.TilesPerEdge)
		for tile, list in neighbors do
			check(#list == 4, `tuile {tile} : {#list} voisines`)
			for _, other in list do
				check(table.find(neighbors[other], tile), `{tile} et {other} non réciproques`)
				local gap = (CubeSphere.center(tile, planet.TilesPerEdge) - CubeSphere.center(other, planet.TilesPerEdge)).Magnitude
				check(gap * planet.Radius < 10, `voisines {tile}/{other} trop loin`)
			end
		end
	end
	return nil
end)

suite:test("une planète complète n'a ni bord ni emplacement fantôme", function()
	local surface = full()
	check(surface.placedCount == surface.totalCount, "tuiles manquantes")
	check(next(surface.borderEdges) == nil, "il reste des bords")
	check(next(surface.frontier) == nil, "il reste des emplacements")
	return nil
end)

suite:test("poser tuile par tuile donne le même résultat que tout d'un coup", function()
	local tiles = prototypeTiles()
	local reference = PlanetSurface.new(RADIUS, N, tiles)
	local random = Random.new(5)
	local surface = PlanetSurface.new(RADIUS, N)
	local shuffled = table.clone(tiles)
	random:Shuffle(shuffled)
	for _, tile in shuffled do
		surface:addTile(tile)
		surface:distanceToEdge(spawnUp) -- force des lectures intermédiaires
	end
	check(surface.placedCount == reference.placedCount, "nombre différent")
	local edges = 0
	for key in reference.borderEdges do
		check(surface.borderEdges[key], `bord manquant {key}`)
		edges += 1
	end
	for key in surface.borderEdges do
		check(reference.borderEdges[key], `bord en trop {key}`)
	end
	for tile in reference.frontier do
		check(surface.frontier[tile], `emplacement manquant {tile}`)
	end
	for tile in surface.frontier do
		check(reference.frontier[tile] and not surface.placed[tile], `emplacement en trop {tile}`)
	end
	return `{reference.placedCount} tuiles, {edges} bords`
end)

suite:test("le sol suit les facettes, sans marche entre tuiles", function()
	local surface = full()
	local random = Random.new(7)
	local lowest, highest, jump = math.huge, -math.huge, 0
	for _ = 1, 3000 do
		local up = random:NextUnitVector()
		local radius = surface:groundRadius(up)
		lowest, highest = math.min(lowest, radius), math.max(highest, radius)
		jump = math.max(jump, math.abs(surface:groundRadius((up + random:NextUnitVector() * 0.0005).Unit) - radius))
	end
	check(lowest > RADIUS - 0.5 and highest < RADIUS + 0.01, `sol entre {lowest} et {highest}`)
	check(jump < 0.05, `marche de {jump} studs`)
	return nil
end)

suite:test("un tour de la première planète dure environ 15 secondes", function()
	-- La Terre a été agrandie en phase 2 pour garder 45 à 60 minutes de jeu.
	local earth = PlanetCatalog.Planets[1]
	local surface = PlanetSurface.new(earth.Radius, earth.TilesPerEdge, fullTiles(earth.TilesPerEdge))
	local state = PlanetMotor.new(Vector3.yAxis, -Vector3.zAxis)
	local move = -Vector3.zAxis
	local elapsed, left, frame = 0, false, 1 / 60
	while elapsed < 40 do
		step(state, surface, move, frame)
		move = SphereMath.tangentUnit(state.facing, state.up)
		elapsed += frame
		local fromStart = math.acos(math.clamp(state.up:Dot(Vector3.yAxis), -1, 1))
		if fromStart > 2 then
			left = true
		elseif left and fromStart < 0.01 then
			break
		end
	end
	check(elapsed > 12 and elapsed < 18, `{elapsed} secondes`)
	return string.format("%.2f secondes, %d tuiles", elapsed, surface.totalCount)
end)

suite:test("le saut monte à la hauteur réglée et retombe", function()
	local surface = full()
	for _, frame in { 1 / 30, 1 / 60, 1 / 144 } do
		local state = PlanetMotor.new(Vector3.yAxis, -Vector3.zAxis)
		PlanetMotor.step(state, { move = Vector3.zero, jumpHeld = false, jumpPressed = true }, frame, surface, MovementConfig)
		local top, airtime = 0, frame
		while not state.grounded and airtime < 3 do
			top = math.max(top, state.height)
			step(state, surface, Vector3.zero, frame)
			airtime += frame
		end
		check(math.abs(top - MovementConfig.JumpHeight) < 0.1, `sommet à {top} studs`)
		check(state.height == 0 and state.grounded, "n'a pas atterri")
	end
	return nil
end)

suite:test("on retombe vers le centre partout autour de la planète", function()
	local surface = full()
	for _, up in { -Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis, Vector3.new(1, -1, 1).Unit } do
		local state = PlanetMotor.new(up, Vector3.zAxis)
		walk(state, surface, Vector3.zero, 0.2, 1 / 60, true)
		check(state.height > 0, "pas de saut")
		walk(state, surface, Vector3.zero, 2, 1 / 60)
		check(state.grounded and (state.up - up.Unit).Magnitude < 1e-3, "retombé ailleurs")
	end
	return nil
end)

suite:test("le bord arrête de face et laisse glisser de biais", function()
	local surface = prototype()
	-- Le côté gauche de la face du dessus n'a pas de voisin ; il est dans le plan x = -y.
	local start = CubeSphere.direction(CubeSphere.faceIndex("Top"), 1.5, 3.5, N)
	local state = PlanetMotor.new(start, -Vector3.xAxis)
	for _ = 1, 120 do
		step(state, surface, SphereMath.tangentUnit(Vector3.new(-1, -1, 0), state.up), 1 / 60)
	end
	local distance = surface:distanceToEdge(state.up)
	check(math.abs(distance - MovementConfig.FootRadius) < 0.1, `arrêté à {distance} studs du bord`)
	check(state.velocity.Magnitude < 1, `encore à {state.velocity.Magnitude} studs/s`)
	local before = state.up
	walk(state, surface, SphereMath.tangentUnit(Vector3.new(-1, 0, -1), state.up), 0.5, 1 / 60)
	local travelled = (state.up - before).Magnitude * RADIUS
	check(travelled > 3, `glissement de {travelled} studs seulement`)
	return nil
end)

suite:test("on contourne un obstacle sans le traverser", function()
	local surface = full()
	local obstacle = { up = CubeSphere.direction(CubeSphere.faceIndex("Top"), 6, 8, N), radius = 1.8 }
	surface.obstacles = { obstacle }
	local minimum = obstacle.radius + MovementConfig.FootRadius
	local closest = math.huge
	for _, offset in { 0, 0.01, -0.03 } do
		local start = (CubeSphere.direction(CubeSphere.faceIndex("Top"), 6, 5, N) + Vector3.xAxis * offset).Unit
		local state = PlanetMotor.new(start, -Vector3.zAxis)
		for _ = 1, 120 do
			step(state, surface, SphereMath.tangentUnit(obstacle.up - state.up, state.up), 1 / 60)
			closest = math.min(closest, surface:distance(state.up, obstacle.up))
		end
	end
	check(closest > minimum - 0.35, `traversé : {closest} studs du centre`)
	return string.format("approche minimale %.2f studs (limite %.2f)", closest, minimum)
end)

suite:test("marche au hasard : jamais dans un trou, même en sautant", function()
	local surface = prototype()
	local random = Random.new(2026)
	local closest, steps = math.huge, 0
	local frames = { 1 / 20, 1 / 30, 1 / 60, 1 / 144, 0.1 }
	for run = 1, 100 do
		local state = PlanetMotor.new(spawnUp, random:NextUnitVector())
		local frame = frames[run % #frames + 1]
		for segment = 1, 40 do
			local move = SphereMath.tangentUnit(random:NextUnitVector(), state.up)
			for _ = 1, random:NextInteger(5, 60) do
				step(state, surface, move, frame, segment % 3 == 0)
				move = SphereMath.tangentUnit(move, state.up)
				check(surface:isSolid(state.up), `dans le vide (essai {run})`)
				closest = math.min(closest, surface:distanceToEdge(state.up))
				steps += 1
			end
		end
		if run % 20 == 0 then
			task.wait()
		end
	end
	check(closest > MovementConfig.FootRadius * 0.6, `à {closest} studs d'un bord`)
	return string.format("%d images, bord approché à %.2f studs au plus près", steps, closest)
end)

suite:test("la planète grandit sous les pieds sans jamais faire tomber", function()
	local random = Random.new(11)
	local surface = PlanetSurface.new(RADIUS, N)
	surface:addTile(surface:tileAt(spawnUp))
	local state = PlanetMotor.new(spawnUp, -Vector3.zAxis)
	local move = SphereMath.tangentUnit(-Vector3.zAxis, state.up)
	for frame = 1, 6000 do
		if frame % 8 == 0 then
			local frontier = {}
			for tile in surface.frontier do
				table.insert(frontier, tile)
			end
			table.sort(frontier)
			if #frontier > 0 then
				surface:addTile(frontier[random:NextInteger(1, #frontier)])
			end
		end
		if frame % 90 == 0 then
			move = random:NextUnitVector()
		end
		move = SphereMath.tangentUnit(move, state.up)
		step(state, surface, move, 1 / 30, frame % 200 < 40)
		check(surface:isSolid(state.up), `dans le vide à l'image {frame}`)
	end
	return `{surface.placedCount} tuiles posées en marchant`
end)

suite:test("la vue de loin résume les tuiles posées", function()
	local all = CoarsePlanet.encode(fullTiles(N), N)
	check(#all == 96 and not string.find(all, "0"), "planète complète mal résumée")
	local none = CoarsePlanet.encode({}, N)
	check(not string.find(none, "1"), "planète vide mal résumée")
	local start = {}
	rect(start, "Top", 3, 8, 3, 8)
	local _, count = string.gsub(CoarsePlanet.encode(start, N), "1", "")
	check(count == 4, `{count} grandes tuiles pour la zone de départ`)
	return nil
end)

return suite
