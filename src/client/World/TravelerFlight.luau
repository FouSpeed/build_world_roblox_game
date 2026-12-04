--!strict
-- Le vol d'un voyageur : il arrive de loin, passe tout près en ralentissant et en s'inclinant
-- dans son virage, puis repart en accélérant. Ici aussi les effets de chaque engin : flammes,
-- traînées, feux, rotation. L'engin est un modèle dont le pivot est son origine, nez vers -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TravelerConfig = require(Shared.Config.TravelerConfig)

local TravelerFlight = {}

TravelerFlight.DURATION = TravelerConfig.Duration -- secondes pour la traversée
-- La taille de chaque engin (le vaisseau fait alors 23 studs de long), et sa demi-largeur,
-- pour savoir si un appui le touche.
TravelerFlight.SCALE = { ship = 1.2, rocket = 1.15, saucer = 1.1, satellite = 1, asteroid = 0.85 }
TravelerFlight.REACH = { ship = 12, rocket = 12, saucer = 11, satellite = 13, asteroid = 11 }

-- Points du trajet : à droite, en avant et en haut du joueur (studs), dans son repère au départ.
-- Il vient de loin à gauche, passe devant et au-dessus de lui, et remonte au loin à droite.
-- La caméra regarde vers le sol : au loin, il reste bas, sinon il sortirait du haut de l'écran.
local NEAR = Vector3.new(0, 8, -30) -- le passage au plus près, vu de la caméra
local MIN_HEIGHT = 6
local CLOSEST = Vector3.new(0, 15, 18) -- ce passage dans le trajet ci-dessous
local ROUTE = {
	Vector3.new(-330, 0, 420), -- (avant le départ : donne sa direction au début)
	Vector3.new(-220, -4, 250),
	Vector3.new(-76, 11, 62),
	Vector3.new(0, 15, 18),
	Vector3.new(70, 12, 46),
	Vector3.new(200, -3, 240),
	Vector3.new(320, 4, 430), -- (après l'arrivée)
}
local SLOWDOWN = 0.62 -- 0 : vitesse régulière ; près de 1 : presque à l'arrêt au plus près
local BANK_GAIN, BANK_MAX = 0.75, math.rad(48)

export type Path = { points: { Vector3 }, up: Vector3 }

-- Le trajet est posé devant la caméra à l'instant du départ : au plus près, l'engin passe à
-- `NEAR` d'elle (au tiers de l'écran, sous le panneau du haut), mais jamais à moins de `MIN_HEIGHT` studs
-- au-dessus du joueur (`feet`). La caméra regarde vers le sol : plus haut, on ne le verrait pas.
function TravelerFlight.path(view: CFrame, feet: Vector3, up: Vector3, mirrored: boolean): Path
	local ahead = (view.LookVector - up * view.LookVector:Dot(up)).Unit
	local right = ahead:Cross(up)
	local near = view:PointToWorldSpace(NEAR)
	near += up * math.max(0, MIN_HEIGHT - (near - feet):Dot(up))
	local origin = near - up * CLOSEST.Y - ahead * CLOSEST.Z
	local side = if mirrored then -1 else 1
	local points = {}
	for _, point in ROUTE do
		table.insert(points, origin + right * point.X * side + up * point.Y + ahead * point.Z)
	end
	return { points = points, up = up }
end

-- Courbe lisse passant par tous les points (Catmull-Rom) ; u de 0 à 1.
local function along(points: { Vector3 }, u: number): Vector3
	local spans = #points - 3
	local scaled = math.clamp(u, 0, 1) * spans
	local span = math.min(math.floor(scaled), spans - 1)
	local t = scaled - span
	local a, b, c, d = points[span + 1], points[span + 2], points[span + 3], points[span + 4]
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) / 2
end

-- Le temps (0 à 1) devient une place sur la courbe : vite au loin, lentement au plus près.
local function progress(t: number): number
	return t + SLOWDOWN * math.sin(2 * math.pi * t) / (2 * math.pi)
end

-- Où est l'engin et comment il se tient, à l'instant t (0 à 1).
function TravelerFlight.pose(path: Path, t: number): CFrame
	local u = progress(t)
	local step = 0.012
	local position = along(path.points, u)
	local before = position - along(path.points, math.max(0, u - step))
	local after = along(path.points, math.min(1, u + step)) - position
	local heading = before + after

	-- L'inclinaison suit le virage : l'aile intérieure descend.
	local up = path.up
	local a = before - up * before:Dot(up)
	local b = after - up * after:Dot(up)
	local bank = 0
	if a.Magnitude > 1e-3 and b.Magnitude > 1e-3 then
		local turn = math.atan2(a.Unit:Cross(b.Unit):Dot(up), a.Unit:Dot(b.Unit))
		bank = math.clamp(turn / (step * 6) * BANK_GAIN, -BANK_MAX, BANK_MAX)
	end
	-- Un léger flottement, pour qu'il ne glisse pas comme sur un rail.
	local clock = t * TravelerFlight.DURATION
	local roll = bank + math.sin(clock * 1.7) * math.rad(2.5)
	local bob = up * (math.sin(clock * 2.3) * 0.25)
	return CFrame.lookAt(position + bob, position + bob + heading, up) * CFrame.Angles(0, 0, roll)
end

export type Rig = {
	update: (self: Rig, cframe: CFrame, t: number) -> (),
}

local ENGINE = Color3.fromRGB(110, 215, 255)

local function attach(root: BasePart, position: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Position = position
	attachment.Parent = root
	return attachment
end

local function trail(root: BasePart, at: Vector3, width: number, color: Color3, life: number, opacity: number)
	local line = Instance.new("Trail")
	line.Attachment0 = attach(root, at + Vector3.new(0, width / 2, 0))
	line.Attachment1 = attach(root, at - Vector3.new(0, width / 2, 0))
	line.Color = ColorSequence.new(color)
	line.Transparency = NumberSequence.new(1 - opacity, 1)
	line.WidthScale = NumberSequence.new(1, 0.15)
	line.Lifetime = life
	line.LightEmission, line.LightInfluence = 1, 0
	line.FaceCamera = true
	line.MinLength = 0.1
	line.Parent = root
end

local function flame(root: BasePart, at: Vector3, width: number, color: Color3): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = attach(root, at)
	beam.Attachment1 = attach(root, at + Vector3.new(0, 0, 1))
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Width0, beam.Width1 = width, width * 0.1
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.FaceCamera = true
	beam.Parent = root
	return beam
end

type Flame = { beam: Beam, base: Vector3, direction: Vector3, length: number, phase: number }

local RED = { "RedLight", "GreenLight" }

local function particles(root: BasePart, at: Vector3, texture: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.LightInfluence = 0
	emitter.Parent = attach(root, at)
	return emitter
end

local function glow(root: BasePart, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, range, 0.6
	light.Parent = root
end

-- Pose les effets de l'engin `kind` sur `model` (PrimaryPart à son origine) ; `scale` : sa taille.
function TravelerFlight.rig(model: Model, kind: string, scale: number): Rig
	local root = model.PrimaryPart :: BasePart
	local flames: { Flame } = {}

	-- Un réacteur : flamme vers `direction`, et au besoin une traînée.
	local function engine(at: Vector3, width: number, length: number, direction: Vector3?, line: boolean?)
		local base = at * scale
		local way = direction or Vector3.zAxis
		table.insert(flames, {
			beam = flame(root, base, width * scale, ENGINE),
			base = base,
			direction = way,
			length = length * scale,
			phase = #flames * 2.1,
		})
		if line then
			trail(root, base, width * 0.6 * scale, ENGINE, 0.9, 0.55)
		end
	end

	local function wingtips(x: number, y: number, z: number, width: number)
		for _, side in { 1, -1 } do
			trail(root, Vector3.new(x * side, y, z) * scale, width * scale, Color3.fromRGB(225, 235, 255), 1.4, 0.4)
		end
	end

	-- Ce qui tourne en plus de la direction du vol.
	local spin: (clock: number) -> CFrame = function(_)
		return CFrame.identity
	end

	if kind == "ship" then
		engine(Vector3.new(2.9, 0.15, 8.85), 1.45, 4.2, nil, true)
		engine(Vector3.new(-2.9, 0.15, 8.85), 1.45, 4.2, nil, true)
		engine(Vector3.new(0, 0.05, 8.05), 1.2, 4.2, nil, true)
		wingtips(8.5, -0.7, 5.4, 0.22)
	elseif kind == "rocket" then
		engine(Vector3.new(0, 0, 8.5), 2.4, 8, nil, true)
		engine(Vector3.new(2.5, 0, 8.1), 1.3, 4.5, nil, true)
		engine(Vector3.new(-2.5, 0, 8.1), 1.3, 4.5, nil, true)
		-- La fumée reste derrière elle, là où elle est passée.
		local smoke = particles(root, Vector3.new(0, 0, 11 * scale), "rbxasset://textures/particles/smoke_main.dds")
		smoke.Rate, smoke.Lifetime, smoke.Speed = 26, NumberRange.new(1.6, 2.4), NumberRange.new(0.5, 2)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.RotSpeed, smoke.Rotation = NumberRange.new(-40, 40), NumberRange.new(0, 360)
		smoke.Size = NumberSequence.new(1.8 * scale, 5.5 * scale)
		smoke.Transparency = NumberSequence.new(0.55, 1)
		smoke.Color = ColorSequence.new(Color3.fromRGB(190, 196, 214))
		glow(root, Color3.fromRGB(140, 220, 255), 18)
	elseif kind == "saucer" then
		-- Pas de flamme : un faisceau sous le ventre, et elle tourne sur elle-même.
		engine(Vector3.new(0, -2, 0), 5, 7, -Vector3.yAxis)
		glow(root, Color3.fromRGB(110, 255, 220), 16)
		spin = function(clock: number): CFrame
			return CFrame.Angles(math.sin(clock * 2.1) * 0.12, 0, math.sin(clock * 1.6) * 0.14)
				* CFrame.Angles(0, clock * 2.2, 0)
		end
	elseif kind == "satellite" then
		-- Il dérive en tournant lentement, ses panneaux montrés sous plusieurs angles.
		spin = function(clock: number): CFrame
			return CFrame.Angles(0.35 + math.sin(clock * 0.45) * 0.3, clock * 0.28, math.sin(clock * 0.33) * 0.25)
		end
		wingtips(12.6, 0, 0, 0.12)
	else -- astéroïde : il roule, avec un nuage de poussière derrière lui
		spin = function(clock: number): CFrame
			return CFrame.Angles(clock * 0.42, clock * 0.63, clock * 0.23)
		end
		local dust = particles(root, Vector3.zero, "rbxasset://textures/particles/smoke_main.dds")
		dust.Rate, dust.Lifetime, dust.Speed = 22, NumberRange.new(1.2, 2.2), NumberRange.new(2, 6)
		dust.SpreadAngle = Vector2.new(180, 180)
		dust.Size = NumberSequence.new(3 * scale, 7 * scale)
		dust.Transparency = NumberSequence.new(0.82, 1)
		dust.Color = ColorSequence.new(Color3.fromRGB(158, 138, 122))
		dust.ZOffset = -6 * scale
	end

	local lights: { BasePart } = {}
	for _, name in RED do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(lights, part)
		end
	end
	-- La pièce racine reste droite : les effets suivent le vol, pas la rotation de l'engin.
	local parts: { { part: BasePart, offset: CFrame } } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root then
			table.insert(parts, { part = part, offset = root.CFrame:ToObjectSpace(part.CFrame) })
		end
	end

	return {
		update = function(_, cframe: CFrame, t: number)
			local clock = t * TravelerFlight.DURATION
			root.CFrame = cframe
			local turned = cframe * spin(clock)
			for _, piece in parts do
				piece.part.CFrame = turned * piece.offset
			end
			-- Plein gaz au départ : les flammes s'allongent.
			local boost = 1 + math.max(0, t - 0.6) * 2.5
			for _, part in flames do
				local length = part.length * boost * (1 + math.sin(clock * 37 + part.phase) * 0.11)
				local tip = part.beam.Attachment1 :: Attachment
				tip.Position = part.base + part.direction * length
			end
			-- Les feux de position clignotent.
			local lit = clock % 1 < 0.18
			for _, light in lights do
				light.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end,
	}
end

return TravelerFlight
