--!strict
-- Tests des modules purs (grille, bords, déplacement). Dans Studio, barre de commandes :
--   print(require(game.ServerStorage.Tests.PlanetTests).run())
-- Studio garde un module en mémoire après le premier appel : rouvrir le lieu,
-- ou passer par une copie (`:Clone()`), après avoir modifié le code.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetConfig = require(Shared.Config.PlanetConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local SphereMath = require(Shared.Planet.SphereMath)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local N = PlanetConfig.TilesPerEdge

local function check(condition: boolean, message: string)
	if not condition then
		error(message, 2)
	end
end

local function fullDefinition(): PlanetConfig.PlanetDefinition
	local definition = table.clone(PlanetConfig)
	local filled = {}
	for _, face in CubeSphere.Faces do
		table.insert(filled, { Face = face.name, I = { 0, N - 1 }, J = { 0, N - 1 } })
	end
	definition.Layout = { Filled = filled, Holes = {} }
	return definition
end

local function spawnUp(): Vector3
	local spawn = PlanetConfig.Spawn
	return CubeSphere.direction(CubeSphere.faceIndex(spawn.Face), spawn.I + 0.5, spawn.J + 0.5, N)
end

local function randomUnit(random: Random): Vector3
	return random:NextUnitVector()
end

local function walk(
	state: PlanetMotor.State,
	surface: PlanetSurface.Surface,
	move: Vector3,
	seconds: number,
	frame: number,
	jumpHeld: boolean?
)
	for _ = 1, math.round(seconds / frame) do
		PlanetMotor.step(
			state,
			{ move = move, jumpHeld = jumpHeld == true, jumpPressed = false },
			frame,
			surface,
			MovementConfig
		)
		-- Garder la même direction relative en avançant sur la sphère.
		if move.Magnitude > 0 then
			move = SphereMath.tangentUnit(move, state.up) * move.Magnitude
		end
	end
end

local tests: { { name: string, body: () -> string? } } = {}
local function test(name: string, body: () -> string?)
	table.insert(tests, { name = name, body = body })
end

test("chaque direction tombe dans la bonne tuile", function()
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
	return `{6 * N * N} tuiles`
end)

test("les sommets sont partagés entre faces", function()
	local keys: { [string]: Vector3 } = {}
	local count = 0
	for faceIndex = 1, 6 do
		for a = 0, N do
			for b = 0, N do
				local key = CubeSphere.vertexKey(faceIndex, a, b, N)
				local up = CubeSphere.direction(faceIndex, a, b, N)
				local known = keys[key]
				if known then
					check((known - up).Magnitude < 1e-4, `sommet {key} à deux positions`)
				else
					keys[key] = up
					count += 1
				end
			end
		end
	end
	check(count == 6 * N * N + 2, `{count} sommets`)
	return `{count} sommets`
end)

test("une planète complète n'a aucun bord", function()
	local surface = PlanetSurface.new(fullDefinition())
	check(surface.placedCount == 6 * N * N, "tuiles manquantes")
	check(#surface.borderEdges == 0, `{#surface.borderEdges} bords`)
	return `{surface.placedCount} tuiles`
end)

test("le prototype a un départ solide et des bords", function()
	local surface = PlanetSurface.new(PlanetConfig)
	check(surface:isSolid(spawnUp()), "le départ n'est pas sur une tuile")
	check(surface:distanceToEdge(spawnUp()) > MovementConfig.FootRadius, "départ trop près d'un bord")
	check(#surface.borderEdges > 0, "aucun bord")
	return `{surface.placedCount} tuiles, {#surface.borderEdges} bords`
end)

test("le sol suit les facettes, sans marche entre tuiles", function()
	local surface = PlanetSurface.new(fullDefinition())
	local random = Random.new(7)
	local lowest, highest, step = math.huge, -math.huge, 0
	for _ = 1, 3000 do
		local up = randomUnit(random)
		local radius = surface:groundRadius(up)
		lowest, highest = math.min(lowest, radius), math.max(highest, radius)
		local near = (up + randomUnit(random) * 0.0005).Unit
		step = math.max(step, math.abs(surface:groundRadius(near) - radius))
	end
	check(lowest > surface.radius - 0.5 and highest < surface.radius + 0.01, `sol entre {lowest} et {highest}`)
	check(step < 0.05, `marche de {step} studs`)
	return string.format("sol entre %.3f et %.3f studs", lowest, highest)
end)

test("un tour complet dure environ 20 secondes", function()
	local surface = PlanetSurface.new(fullDefinition())
	local state = PlanetMotor.new(Vector3.yAxis, -Vector3.zAxis)
	local move = -Vector3.zAxis
	local elapsed, left, frame = 0, false, 1 / 60
	while elapsed < 40 do
		walk(state, surface, move, frame, frame)
		move = SphereMath.tangentUnit(state.facing, state.up)
		elapsed += frame
		local fromStart = math.acos(math.clamp(state.up:Dot(Vector3.yAxis), -1, 1))
		if fromStart > 2 then
			left = true
		elseif left and fromStart < 0.01 then
			break
		end
	end
	check(elapsed > 18 and elapsed < 22, `{elapsed} secondes`)
	check(math.abs(state.up.X) < 0.01, "la trajectoire a dévié")
	return string.format("%.2f secondes", elapsed)
end)

test("le saut monte à la hauteur réglée et retombe", function()
	local surface = PlanetSurface.new(fullDefinition())
	local results = {}
	for _, frame in { 1 / 30, 1 / 60, 1 / 144 } do
		local state = PlanetMotor.new(Vector3.yAxis, -Vector3.zAxis)
		PlanetMotor.step(state, { move = Vector3.zero, jumpHeld = false, jumpPressed = true }, frame, surface, MovementConfig)
		local top, airtime = 0, frame
		while not state.grounded and airtime < 3 do
			top = math.max(top, state.height)
			walk(state, surface, Vector3.zero, frame, frame)
			airtime += frame
		end
		check(math.abs(top - MovementConfig.JumpHeight) < 0.1, `sommet à {top} studs`)
		check(state.height == 0 and state.grounded, "n'a pas atterri")
		table.insert(results, string.format("%.2f studs en %.2f s", top, airtime))
	end
	return table.concat(results, " | ")
end)

test("on tombe vers le centre sous la planète aussi", function()
	local surface = PlanetSurface.new(fullDefinition())
	for _, up in { -Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis, Vector3.new(1, -1, 1).Unit } do
		local state = PlanetMotor.new(up, Vector3.zAxis)
		walk(state, surface, Vector3.zero, 0.2, 1 / 60, true)
		check(state.height > 0, "pas de saut")
		walk(state, surface, Vector3.zero, 2, 1 / 60)
		check(state.grounded and (state.up - up.Unit).Magnitude < 1e-3, "retombé ailleurs")
	end
	return nil
end)

test("le bord arrête de face et laisse glisser de biais", function()
	local surface = PlanetSurface.new(PlanetConfig)
	local top = CubeSphere.faceIndex("Top")
	-- Le côté gauche de la face du dessus (I = 0) n'a pas de voisin. Ce bord est dans le plan
	-- x = -y : pousser vers (-1, -1, 0), c'est pousser exactement de face.
	local start = CubeSphere.direction(top, 1.5, 3.5, N)
	local state = PlanetMotor.new(start, -Vector3.xAxis)
	for _ = 1, 120 do
		walk(state, surface, SphereMath.tangentUnit(Vector3.new(-1, -1, 0), state.up), 1 / 60, 1 / 60)
	end
	local distance = surface:distanceToEdge(state.up)
	check(math.abs(distance - MovementConfig.FootRadius) < 0.1, `arrêté à {distance} studs du bord`)
	check(state.velocity.Magnitude < 1, `encore à {state.velocity.Magnitude} studs/s`)

	local before = state.up
	local diagonal = SphereMath.tangentUnit(Vector3.new(-1, 0, -1), state.up)
	walk(state, surface, diagonal, 0.5, 1 / 60)
	local travelled = (state.up - before).Magnitude * surface.radius
	check(travelled > 3, `glissement de {travelled} studs seulement`)
	check(surface:isSolid(state.up), "sorti des tuiles")
	return string.format("glissement de %.1f studs en 0,5 s", travelled)
end)

test("marche au hasard : jamais dans un trou, même en sautant", function()
	local surface = PlanetSurface.new(PlanetConfig)
	local random = Random.new(2026)
	local closest, steps = math.huge, 0
	local frames = { 1 / 20, 1 / 30, 1 / 60, 1 / 144, 0.1 }
	for run = 1, 150 do
		local state = PlanetMotor.new(spawnUp(), randomUnit(random))
		local frame = frames[run % #frames + 1]
		for segment = 1, 40 do
			local move = SphereMath.tangentUnit(randomUnit(random), state.up)
			for _ = 1, random:NextInteger(5, 60) do
				PlanetMotor.step(
					state,
					{ move = move, jumpHeld = segment % 3 == 0, jumpPressed = false },
					frame,
					surface,
					MovementConfig
				)
				move = SphereMath.tangentUnit(move, state.up)
				check(surface:isSolid(state.up), `dans le vide (essai {run})`)
				check(math.abs(state.up.Magnitude - 1) < 1e-4, "direction dénormalisée")
				closest = math.min(closest, surface:distanceToEdge(state.up))
				steps += 1
			end
		end
	end
	check(closest > MovementConfig.FootRadius * 0.6, `à {closest} studs d'un bord`)
	return string.format("%d images, bord approché à %.2f studs au plus près", steps, closest)
end)

test("on peut faire le tour sur l'anneau du prototype", function()
	local surface = PlanetSurface.new(PlanetConfig)
	local state = PlanetMotor.new(spawnUp(), PlanetConfig.Spawn.Heading)
	-- Avancer en restant dans la colonne de tuiles I = 4, libre sur tout l'anneau.
	local lane = math.tan(((4.5 / N) * 2 - 1) * math.pi / 4)
	local travelled, previous = 0, state.up
	for _ = 1, 60 * 45 do
		local forward = Vector3.new(0, state.up.Z, -state.up.Y).Unit
		local across = state.up.X / math.max(math.abs(state.up.Y), math.abs(state.up.Z))
		local steer = Vector3.xAxis * (lane - across) * 6
		local move = SphereMath.tangentUnit(forward + steer, state.up)
		walk(state, surface, move, 1 / 60, 1 / 60)
		travelled += math.atan2(previous:Cross(state.up).X * -1, previous.Y * state.up.Y + previous.Z * state.up.Z)
		previous = state.up
		if travelled >= 2 * math.pi then
			return "tour bouclé"
		end
	end
	error(string.format("bloqué à %.0f degrés", math.deg(travelled)))
end)

local PlanetTests = {}

function PlanetTests.run(): string
	local lines, failed = {}, 0
	for _, case in tests do
		local ok, result = pcall(case.body)
		if ok then
			table.insert(lines, `OK    {case.name}{if result then ` : {result}` else ""}`)
		else
			failed += 1
			table.insert(lines, `ÉCHEC {case.name} : {result}`)
		end
		task.wait()
	end
	table.insert(lines, 1, `{#tests - failed}/{#tests} tests réussis`)
	return table.concat(lines, "\n")
end

return PlanetTests
