--!strict
-- La zone d'attaque de chaque boss, à plat sur le sol : le serveur s'en sert pour savoir qui est
-- touché, le client pour la dessiner. Une zone a un point de départ (`anchor`) et un sens
-- (`forward`) ; `x` va vers la droite et `z` vers l'avant, en studs.

local SphereMath = require(script.Parent.Parent.Planet.SphereMath)

export type Part =
	{ kind: "band", angle: number, from: number, to: number, width: number, x: number?, z: number? }
	| { kind: "ring", inner: number, outer: number }
	| { kind: "cone", half: number, range: number }
	| { kind: "square", x: number, z: number, size: number }
	| { kind: "disc", x: number, z: number, radius: number }

-- Un morceau à dessiner ; `order` (0 à 1) : quand le remplissage l'atteint.
export type Cell = { x: number, z: number, yaw: number, width: number, depth: number, order: number }

local LINE_WIDTH = 5.5 -- Taupe : sa galerie
local RING_HALF = 3.5 -- Golem : demi-épaisseur de son onde de choc
local RING_MIN = 3
local CROSS_ARM, CROSS_WIDTH = 8, 4 -- Scorpion
local FAN_ANGLE, FAN_WIDTH = math.rad(28), 4 -- Pieuvre : trois tentacules
local CONE_HALF = math.rad(28) -- Dragon : son souffle
local TILE = 4.5 -- Ours gélatine : les cases de son damier
local PUDDLE, PUDDLE_GAP = 3.4, 8 -- Crapaud : ses flaques, et leur écart à celle du milieu
local LANE_WIDTH, LANE_GAP, LANE_LENGTH = 3.2, 6.4, 11 -- Renard de cristal : ses trois files de pointes
local BOLT, BOLT_FROM, BOLT_TO = 3.2, 6.6, 10.5 -- Nuage d'orage : la foudre sur lui, et sa couronne
local PUNCH, BAR = 4.4, 9 -- Robot à clé : sa ligne et la barre qui la croise, et sa demi-longueur
local CELL = 2.5 -- taille visée des morceaux dessinés

local BossShapes = {}

-- Boss dont la zone part du joueur ; les autres partent d'eux-mêmes.
local FROM_PLAYER: { [string]: boolean } =
	{ scorpion = true, gummyking = true, toad = true, crystalfox = true, stormcloud = true }

-- Où commence la zone d'un boss en `boss` qui vise un joueur en `player`, son sens et la distance
-- qui les sépare.
function BossShapes.aim(
	name: string,
	boss: Vector3,
	player: Vector3,
	radius: number
): (Vector3, Vector3, number)
	local reach = math.atan2(boss:Cross(player).Magnitude, boss:Dot(player)) * radius
	if FROM_PLAYER[name] then
		return player, SphereMath.tangentUnit(player - boss, player), reach
	end
	return boss, SphereMath.tangentUnit(player - boss, boss), reach
end

function BossShapes.parts(name: string, reach: number): { Part }
	if name == "mole" then
		return { { kind = "band", angle = 0, from = 2, to = reach + 8, width = LINE_WIDTH } }
	elseif name == "golem" then
		return { { kind = "ring", inner = math.max(RING_MIN, reach - RING_HALF), outer = reach + RING_HALF } }
	elseif name == "scorpion" then
		local parts: { Part } = {}
		for _, side in { -1, 1 } do
			table.insert(parts, {
				kind = "band",
				angle = side * math.pi / 4,
				from = -CROSS_ARM,
				to = CROSS_ARM,
				width = CROSS_WIDTH,
			})
		end
		return parts
	elseif name == "kraken" then
		local parts: { Part } = {}
		for side = -1, 1 do
			table.insert(parts, { kind = "band", angle = side * FAN_ANGLE, from = 2, to = reach + 8, width = FAN_WIDTH })
		end
		return parts
	elseif name == "dragon" then
		return { { kind = "cone", half = CONE_HALF, range = reach + 9 } }
	elseif name == "toad" then
		-- Une flaque sous le joueur et trois autour : il reste la place de se glisser entre elles.
		local parts: { Part } = { { kind = "disc", x = 0, z = 0, radius = PUDDLE } }
		for step = 0, 2 do
			local angle = step / 3 * 2 * math.pi
			table.insert(parts, {
				kind = "disc",
				x = math.sin(angle) * PUDDLE_GAP,
				z = math.cos(angle) * PUDDLE_GAP,
				radius = PUDDLE,
			})
		end
		return parts
	elseif name == "crystalfox" then
		-- Trois files de pointes côte à côte, celle du milieu sous le joueur : il se glisse entre elles.
		local parts: { Part } = {}
		for side = -1, 1 do
			table.insert(parts, {
				kind = "band",
				angle = 0,
				from = -LANE_LENGTH,
				to = LANE_LENGTH,
				width = LANE_WIDTH,
				x = side * LANE_GAP,
			})
		end
		return parts
	elseif name == "robot" then
		-- Le coup de poing à clé : une ligne jusqu'au joueur et au-delà, croisée par une barre qui
		-- passe sous lui. La place sûre est en biais, hors des deux.
		return {
			{ kind = "band", angle = 0, from = 2, to = reach + 8, width = PUNCH },
			{ kind = "band", angle = math.pi / 2, from = -BAR, to = BAR, width = PUNCH, z = reach },
		}
	elseif name == "stormcloud" then
		-- Une cible : la foudre tombe sous le joueur et sur une couronne autour de lui. Entre les
		-- deux, un anneau épargné ; au-delà aussi.
		return {
			{ kind = "disc", x = 0, z = 0, radius = BOLT },
			{ kind = "ring", inner = BOLT_FROM, outer = BOLT_TO },
		}
	end
	-- L'Ours gélatine : la case sous le joueur et les quatre en diagonale.
	local parts: { Part } = {}
	for i = -1, 1 do
		for j = -1, 1 do
			if (i + j) % 2 == 0 then
				table.insert(parts, { kind = "square", x = i * TILE, z = j * TILE, size = TILE })
			end
		end
	end
	return parts
end

function BossShapes.contains(parts: { Part }, x: number, z: number): boolean
	local distance = math.sqrt(x * x + z * z)
	for _, part in parts do
		if part.kind == "band" then
			local sin, cos = math.sin(part.angle), math.cos(part.angle)
			local px, pz = x - (part.x or 0), z - (part.z or 0)
			local along = px * sin + pz * cos
			if along >= part.from and along <= part.to and math.abs(px * cos - pz * sin) <= part.width / 2 then
				return true
			end
		elseif part.kind == "ring" then
			if distance >= part.inner and distance <= part.outer then
				return true
			end
		elseif part.kind == "cone" then
			if distance <= part.range and math.abs(math.atan2(x, z)) <= part.half then
				return true
			end
		elseif part.kind == "square" then
			if math.abs(x - part.x) <= part.size / 2 and math.abs(z - part.z) <= part.size / 2 then
				return true
			end
		elseif part.kind == "disc" then
			if (x - part.x) ^ 2 + (z - part.z) ^ 2 <= part.radius ^ 2 then
				return true
			end
		end
	end
	return false
end

-- La zone découpée en petits morceaux, pour qu'elle épouse la rondeur de la planète.
function BossShapes.cells(parts: { Part }): { Cell }
	local cells: { Cell } = {}
	local function add(x: number, z: number, yaw: number, width: number, depth: number, order: number)
		table.insert(cells, { x = x, z = z, yaw = yaw, width = width, depth = depth, order = order })
	end
	for _, part in parts do
		if part.kind == "band" then
			local count = math.ceil((part.to - part.from) / CELL)
			local depth = (part.to - part.from) / count
			for index = 1, count do
				local along = part.from + (index - 0.5) * depth
				add(
					(part.x or 0) + math.sin(part.angle) * along,
					(part.z or 0) + math.cos(part.angle) * along,
					part.angle,
					part.width,
					depth,
					index / count
				)
			end
		elseif part.kind == "ring" then
			local depth = (part.outer - part.inner) / 2
			for row = 1, 2 do
				local radius = part.inner + (row - 0.5) * depth
				local count = math.ceil(2 * math.pi * radius / CELL)
				for index = 1, count do
					local angle = index / count * 2 * math.pi
					add(
						math.sin(angle) * radius,
						math.cos(angle) * radius,
						angle,
						2 * math.pi * radius / count,
						depth,
						row / 2
					)
				end
			end
		elseif part.kind == "cone" then
			local rows = math.ceil(part.range / CELL)
			local depth = part.range / rows
			for row = 1, rows do
				local radius = (row - 0.5) * depth
				local count = math.max(1, math.ceil(radius * 2 * part.half / CELL))
				local step = 2 * part.half / count
				for index = 1, count do
					local angle = -part.half + (index - 0.5) * step
					add(math.sin(angle) * radius, math.cos(angle) * radius, angle, radius * step, depth, row / rows)
				end
			end
		elseif part.kind == "square" then
			local half = part.size / 2
			for _, i in { -0.5, 0.5 } do
				for _, j in { -0.5, 0.5 } do
					-- Un liseré entre les cases, pour qu'on lise le damier.
					add(part.x + i * half * 0.92, part.z + j * half * 0.92, 0, half * 0.92, half * 0.92, 1)
				end
			end
		elseif part.kind == "disc" then
			-- Deux couronnes, remplies du milieu vers le bord.
			local depth = part.radius / 2
			for row = 1, 2 do
				local radius = (row - 0.5) * depth
				local count = math.max(3, math.ceil(2 * math.pi * radius / CELL))
				for index = 1, count do
					local angle = index / count * 2 * math.pi
					add(
						part.x + math.sin(angle) * radius,
						part.z + math.cos(angle) * radius,
						angle,
						2 * math.pi * radius / count,
						depth,
						row / 2
					)
				end
			end
		end
	end
	return cells
end

-- La place de `point` par rapport à la zone.
function BossShapes.toLocal(
	radius: number,
	anchor: Vector3,
	forward: Vector3,
	point: Vector3
): (number, number)
	local tangent = SphereMath.tangent(point, anchor)
	if tangent.Magnitude < 1e-6 then
		return 0, 0
	end
	local distance = math.atan2(anchor:Cross(point).Magnitude, anchor:Dot(point)) * radius
	local direction = tangent.Unit
	return direction:Dot(forward:Cross(anchor)) * distance, direction:Dot(forward) * distance
end

-- L'inverse : la direction (depuis le centre de la planète) d'un point de la zone.
function BossShapes.toWorld(radius: number, anchor: Vector3, forward: Vector3, x: number, z: number): Vector3
	local distance = math.sqrt(x * x + z * z)
	if distance < 1e-6 then
		return anchor
	end
	local direction = (forward:Cross(anchor) * x + forward * z) / distance
	local angle = distance / radius
	return (anchor * math.cos(angle) + direction * math.sin(angle)).Unit
end

return BossShapes
