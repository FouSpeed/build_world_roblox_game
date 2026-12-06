--!strict
-- Animation des machines faites par Blender (MachineMeshes). Toujours en mouvement, calmement ; plus vite
-- quand des feuilles attendent d'être transformées (setWorking). Pièces mobiles (une pièce du modèle par
-- rôle, voir assets/models/make_machines.py), lumière qui vacille, fumée et étincelles.
-- Les mouvements sont donnés dans le repère de la machine (sol à y = 0, avant vers +Z) ; la lumière et
-- les particules sont coupées en qualité basse.

local RunService = game:GetService("RunService")

local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)

local MachineAnimator = {}

-- Un mouvement : repère de la pièce au repos et taille au repos -> repère et taille à l'instant t.
type Motion = (t: number, rest: CFrame, size: Vector3) -> (CFrame, Vector3)

local WORK_SPEED = 2.6 -- vitesse du temps de la machine au travail (1 au repos)

local function spin(pivot: Vector3, axis: Vector3, rate: number): Motion
	return function(t, rest, size)
		return CFrame.new(pivot) * CFrame.fromAxisAngle(axis, rate * t) * CFrame.new(-pivot) * rest, size
	end
end

local function swing(pivot: Vector3, axis: Vector3, amplitude: number, frequency: number): Motion
	return function(t, rest, size)
		local angle = amplitude * math.sin(frequency * t)
		return CFrame.new(pivot) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-pivot) * rest, size
	end
end

local function bob(offset: Vector3, frequency: number): Motion
	return function(t, rest, size)
		return CFrame.new(offset * math.sin(frequency * t)) * rest, size
	end
end

-- Grossit et rétrécit autour du centre de la pièce.
local function pulse(amplitude: number, frequency: number, axes: Vector3): Motion
	return function(t, rest, size)
		local s = 1 + amplitude * math.sin(frequency * t)
		return rest, size * Vector3.new(1 + (s - 1) * axes.X, 1 + (s - 1) * axes.Y, 1 + (s - 1) * axes.Z)
	end
end

-- Flammes : s'étirent vers le haut depuis leur base (hauteur `baseY`).
local function flame(baseY: number, amplitude: number): Motion
	return function(t, rest, size)
		local s = 1 + amplitude * (0.6 * math.sin(t * 9) + 0.4 * math.sin(t * 13.7 + 1))
		local center = rest.Position
		local y = baseY + (center.Y - baseY) * s
		return CFrame.new(center.X, y, center.Z) * rest.Rotation, Vector3.new(size.X, size.Y * s, size.Z)
	end
end

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

-- Les pièces mobiles de chaque forme de machine : rôle de la pièce -> mouvements (dans l'ordre).
local MOTIONS: { [string]: { [string]: { Motion } } } = {
	crusher = {
		RollerA = { spin(Vector3.new(0, 2, -0.42), X, 2.2) },
		TeethA = { spin(Vector3.new(0, 2, -0.42), X, 2.2) },
		RollerB = { spin(Vector3.new(0, 2, 0.42), X, -2.2) },
		TeethB = { spin(Vector3.new(0, 2, 0.42), X, -2.2) },
		Flywheel = { spin(Vector3.new(1.8, 2, 0), X, 1.1) },
		FlywheelDark = { spin(Vector3.new(1.8, 2, 0), X, 1.1) },
		Wood = { spin(Vector3.new(1.8, 2, 0), X, 1.1) },
	},
	reactor = {
		Spinner = { spin(Vector3.new(0, 2.8, 0), Y, 0.7) },
		GyroX = { spin(Vector3.new(0, 2.8, 0), Y, 0.5) },
		NodeX = { spin(Vector3.new(0, 2.8, 0), Y, 0.5) },
		GyroZ = { spin(Vector3.new(0, 2.8, 0), Y, -0.8) },
		NodeZ = { spin(Vector3.new(0, 2.8, 0), Y, -0.8) },
		Orb = { pulse(0.06, 2.6, Vector3.one) },
	},
	press = {
		IceCube = { bob(Vector3.new(0, 0.14, 0), 1.4), spin(Vector3.new(0.1, 2.55, -0.1), Y, 0.35) },
	},
	forge = {
		BellowsTop = { swing(Vector3.new(-1.95, 0.5, 0.9), Z, 0.1, 2.4) },
		Leather = { pulse(-0.16, 2.4, Vector3.new(0, 1, 0)) },
		Fire = { flame(0.55, 0.08) },
		FireHot = { flame(0.55, 0.1) },
	},
	kiln = {
		Fire = { flame(0.52, 0.08) },
		FireHot = { flame(0.52, 0.1) },
	},
	-- Machines à thème (planètes 6 à 10)
	sweetpot = { -- la cuillère en sucre d'orge tourne dans le chaudron
		StirRed = { spin(Vector3.zero, Y, 0.9) },
		StirWhite = { spin(Vector3.zero, Y, 0.9) },
		Glow = { pulse(0.1, 2.4, Vector3.one) },
	},
	shroombin = { -- le grand chapeau monte et descend doucement
		Foliage = { bob(Vector3.new(0, 0.1, 0), 1.3) },
		Gill = { bob(Vector3.new(0, 0.1, 0), 1.3) },
		CapSpots = { bob(Vector3.new(0, 0.1, 0), 1.3) },
		Glow = { pulse(0.1, 2.2, Vector3.one) },
	},
	geode = {
		Glow = { pulse(0.04, 2.1, Vector3.one) },
	},
	cloudtub = { -- les petits nuages tournent, la cuve respire
		Wisp = { spin(Vector3.zero, Y, 0.6) },
		Cloud = { pulse(0.012, 1.5, Vector3.new(0, 1, 0)) },
	},
	toybox = { -- manivelle, clé à ressort et engrenages
		Crank = { spin(Vector3.new(2.15, 1.25, 0), X, 1.4) },
		CrankKnob = { spin(Vector3.new(2.15, 1.25, 0), X, 1.4) },
		Key = { spin(Vector3.new(0, 0, -1.3), Y, 0.8) },
		Gear = { spin(Vector3.new(-0.8, 1.25, 1.6), Z, -1.2) },
		GearB = { spin(Vector3.new(0.3, 0.95, 1.6), Z, 1.6) },
	},
}

-- Effets : lumière, fumée, étincelles. `idle` et `work` : particules par seconde au repos et au travail.
type Fx = {
	emitter: ParticleEmitter?,
	light: PointLight?,
	idle: number,
	work: number,
	seed: number,
}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function fade(from: number, to: number, middle: number?): NumberSequence
	if middle then
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, from),
			NumberSequenceKeypoint.new(0.6, middle),
			NumberSequenceKeypoint.new(1, to),
		})
	end
	return NumberSequence.new(from, to)
end

local function smoke(emitter: ParticleEmitter, up: Vector3, tint: Color3, size: number, speed: number)
	emitter.Texture = SMOKE
	emitter.Color = ColorSequence.new(tint)
	emitter.Size = fade(0.6 * size, 2.2 * size)
	emitter.Transparency = fade(0.5, 1, 0.8)
	emitter.Lifetime = NumberRange.new(2.2, 3.2)
	emitter.Speed = NumberRange.new(speed, speed * 1.5)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = up * 0.6
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-30, 30)
	emitter.LightInfluence = 1
end

local function sparks(emitter: ParticleEmitter, up: Vector3)
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 196, 80), Color3.fromRGB(255, 110, 30))
	emitter.Size = fade(0.4, 0)
	emitter.Transparency = fade(0, 1)
	emitter.Lifetime = NumberRange.new(0.7, 1.3)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(28, 28)
	emitter.EmissionDirection = Enum.NormalId.Back
	emitter.Acceleration = -up * 3
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
end

local function frost(emitter: ParticleEmitter)
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(Color3.fromRGB(205, 238, 255))
	emitter.Size = fade(0.34, 0)
	emitter.Transparency = fade(0.15, 1)
	emitter.Lifetime = NumberRange.new(1.2, 2)
	emitter.Speed = NumberRange.new(0.3, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.LightEmission = 0.6
	emitter.LightInfluence = 0
end

type FxSpec = {
	pos: Vector3,
	size: Vector3,
	kind: string, -- "smoke" | "sparks" | "frost" | "steam" | "light"
	idle: number,
	work: number,
}

local FX: { [string]: { FxSpec } } = {
	forge = {
		{ pos = Vector3.new(-0.9, 4.75, -0.9), size = Vector3.new(0.6, 0.2, 0.6), kind = "smoke", idle = 3, work = 9 },
		{ pos = Vector3.new(0, 1.1, 1.75), size = Vector3.new(0.8, 0.8, 0.2), kind = "sparks", idle = 2.5, work = 9 },
		{ pos = Vector3.new(0, 1.2, 2.2), size = Vector3.one * 0.2, kind = "light", idle = 0, work = 0 },
	},
	kiln = {
		{ pos = Vector3.new(-0.5, 3.75, -0.5), size = Vector3.new(0.5, 0.2, 0.5), kind = "smoke", idle = 3, work = 8 },
		{ pos = Vector3.new(0, 0.95, 1.85), size = Vector3.new(0.6, 0.6, 0.2), kind = "sparks", idle = 2, work = 7 },
		{ pos = Vector3.new(0, 1, 2.3), size = Vector3.one * 0.2, kind = "light", idle = 0, work = 0 },
	},
	press = {
		{ pos = Vector3.new(0.1, 2.55, -0.1), size = Vector3.one * 1.9, kind = "frost", idle = 3, work = 9 },
	},
	crate = {
		{ pos = Vector3.new(0, 1.95, 0), size = Vector3.new(2.2, 0.2, 2.2), kind = "steam", idle = 1.5, work = 6 },
	},
	sweetpot = {
		{ pos = Vector3.new(0, 3.0, 0), size = Vector3.new(2.4, 0.4, 2.4), kind = "frost", idle = 3, work = 9 },
	},
	shroombin = {
		{ pos = Vector3.new(0, 2.2, 0), size = Vector3.new(2.2, 0.2, 2.2), kind = "steam", idle = 1.5, work = 6 },
	},
	geode = {
		{ pos = Vector3.new(0, 2.8, 0), size = Vector3.new(2.2, 1, 2.2), kind = "frost", idle = 3, work = 9 },
	},
	cloudtub = {
		{ pos = Vector3.new(0, 2.1, 0), size = Vector3.new(2.2, 0.2, 2.2), kind = "steam", idle = 1.5, work = 6 },
	},
}

local function buildFx(model: Model, base: CFrame, spec: FxSpec, seed: number): Fx
	local part = Instance.new("Part")
	part.Name = "Fx"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = spec.size
	part.CFrame = base * CFrame.new(spec.pos)
	part.Parent = model
	local fx: Fx = { idle = spec.idle, work = spec.work, seed = seed }
	if spec.kind == "light" then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 140, 50)
		light.Range = 16
		light.Brightness = 1.3
		light.Shadows = false
		light.Enabled = false
		light.Parent = part
		fx.light = light
		return fx
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Enabled = false
	if spec.kind == "smoke" then
		smoke(emitter, base.UpVector, Color3.fromRGB(190, 190, 198), 1, 2)
	elseif spec.kind == "steam" then
		smoke(emitter, base.UpVector, Color3.fromRGB(226, 240, 220), 0.9, 1)
		emitter.Shape = Enum.ParticleEmitterShape.Box
	elseif spec.kind == "sparks" then
		sparks(emitter, base.UpVector)
	else
		frost(emitter)
	end
	emitter.Parent = part
	fx.emitter = emitter
	return fx
end

type Tracked = {
	part: BasePart,
	rest: CFrame, -- repère de la pièce dans celui de la machine
	size: Vector3,
	motions: { Motion },
}

type Entry = {
	base: CFrame,
	tracked: { Tracked },
	fx: { Fx },
	t: number,
	work: number, -- 0 au repos, 1 au travail (progressif)
	dead: boolean,
}

local entries: { Entry } = {}
local working = false
local connection: RBXScriptConnection? = nil

local function step(dt: number)
	local low = GraphicsQuality.low()
	local target = if working then 1 else 0
	local alive = 0
	for _, entry in entries do
		if entry.dead then
			continue
		end
		alive += 1
		entry.work += (target - entry.work) * math.min(1, dt * 2)
		entry.t += dt * (1 + (WORK_SPEED - 1) * entry.work)
		for _, item in entry.tracked do
			local cf, size = item.rest, item.size
			for _, motion in item.motions do
				cf, size = motion(entry.t, cf, size)
			end
			item.part.CFrame = entry.base * cf
			if size ~= item.size then
				item.part.Size = size
			end
		end
		for _, fx in entry.fx do
			if fx.emitter then
				fx.emitter.Enabled = not low
				fx.emitter.Rate = fx.idle + (fx.work - fx.idle) * entry.work
			end
			if fx.light then
				fx.light.Enabled = not low
				local flicker = 0.85 + 0.15 * math.sin(entry.t * 11 + fx.seed) * math.sin(entry.t * 7.3)
				fx.light.Brightness = 1.3 * flicker * (1 + 0.5 * entry.work)
			end
		end
	end
	if alive == 0 then
		table.clear(entries)
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
end

-- Anime `model` (posé sur `base`) s'il vient de MachineMeshes ; rien pour les machines en blocs.
function MachineAnimator.attach(model: Model, base: CFrame)
	local shape = model:GetAttribute("Shape")
	if typeof(shape) ~= "string" then
		return
	end
	local motions = MOTIONS[shape]
	local specs = FX[shape]
	if not motions and not specs then
		return
	end
	local tracked: { Tracked } = {}
	if motions then
		for _, child in model:GetChildren() do
			local list = if child:IsA("BasePart") then motions[child.Name] else nil
			if list and child:IsA("BasePart") then
				table.insert(tracked, { part = child, rest = base:ToObjectSpace(child.CFrame), size = child.Size, motions = list })
			end
		end
	end
	local fx: { Fx } = {}
	for index, spec in specs or {} do
		table.insert(fx, buildFx(model, base, spec, index * 1.7))
	end
	local entry: Entry = { base = base, tracked = tracked, fx = fx, t = 0, work = if working then 1 else 0, dead = false }
	table.insert(entries, entry)
	model.Destroying:Connect(function()
		entry.dead = true
	end)
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

-- Des feuilles attendent d'être transformées : les machines s'activent.
function MachineAnimator.setWorking(isWorking: boolean)
	working = isWorking
end

return MachineAnimator
