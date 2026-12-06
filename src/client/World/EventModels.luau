--!strict
-- Les objets des événements de planète, en pièces simples : les boss (et leurs statues de trophée),
-- les objets des happenings et les outils du joueur. Tout est posé à l'origine, tourné vers -Z.

local Shapes = require(script.Parent.Shapes)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD = rgb(255, 205, 50)

-- De quoi peindre un objet : en or pour la statue d'un boss.
local function kit(parent: Instance, name: string, gold: boolean)
	local model = Instance.new("Model")
	model.Name = name
	local function paint(color: Color3): Color3
		return if gold then GOLD:Lerp(color, 0.15) else color
	end
	local function oval(size: Vector3, position: Vector3, color: Color3, angles: CFrame?): Part
		return Shapes.ellipsoid(model, size, CFrame.new(position) * (angles or CFrame.identity), paint(color))
	end
	local function block(size: Vector3, position: Vector3, color: Color3, angles: CFrame?): Part
		return Shapes.block(model, size, CFrame.new(position) * (angles or CFrame.identity), paint(color))
	end
	local function done(): Model
		model.WorldPivot = CFrame.identity
		model.Parent = parent
		return model
	end
	return model, oval, block, done, paint
end

-- Des paillettes qui montent d'un objet à attraper.
local function sparkle(part: BasePart, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Rate = 8
	emitter.Lifetime = NumberRange.new(0.5, 0.8)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.5, 0)
	emitter.Parent = part
end

local EventModels = {}

EventModels.Gold = GOLD

-- L'animation d'un boss : replace ses morceaux mobiles. `clock` : le temps ; `wind` : l'avancée de
-- son attaque, de 0 à 1 (nil : il n'attaque pas).
export type Pose = (clock: number, wind: number?) -> ()

-- Il lève ses membres pendant presque toute l'attaque, puis les abat.
local function raised(wind: number?): number
	if not wind then
		return 0
	end
	return if wind < 0.8 then math.sin(wind / 0.8 * math.pi / 2) else math.max(0, 1 - (wind - 0.8) / 0.2)
end

-- Tourne autour d'un point du modèle.
local function around(point: Vector3, angles: CFrame): CFrame
	return CFrame.new(point) * angles * CFrame.new(-point)
end

-- Un groupe de pièces qui bougent ensemble : chacune garde sa place de départ.
type Limb = { { part: BasePart, at: CFrame } }

local function limbAdd(limb: Limb, part: BasePart): BasePart
	table.insert(limb, { part = part, at = part.CFrame })
	return part
end

-- Replace un groupe, tourné autour d'un point du modèle.
local function limbPose(limb: Limb, origin: CFrame, turn: CFrame)
	for _, entry in limb do
		entry.part.CFrame = origin * turn * entry.at
	end
end

-- La Taupe géante : elle creuse des deux pattes, et les lève au-dessus de sa tête avant de les abattre.
local function mole(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Mole", gold)
	local paws: { [number]: Limb } = { [-1] = {}, [1] = {} }
	local helmet: Limb = {}
	local fur, belly, pink = rgb(104, 74, 62), rgb(176, 138, 112), rgb(246, 150, 162)
	-- La butte de terre retournée.
	if not gold then
		for step = 1, 9 do
			local angle = step / 9 * 2 * math.pi
			local size = 2 + (step % 3) * 0.6
			oval(
				Vector3.new(size, size * 0.6, size),
				Vector3.new(math.cos(angle) * 3.1, 0.35, math.sin(angle) * 3.1),
				rgb(122, 82, 50):Lerp(rgb(150, 104, 62), (step % 2))
			)
		end
	end
	oval(Vector3.new(5.4, 6.8, 4.8), Vector3.new(0, 2.9, 0), fur)
	oval(Vector3.new(3.6, 3.8, 1.4), Vector3.new(0, 1.9, -2), belly)
	oval(Vector3.new(2.4, 1.6, 2), Vector3.new(0, 3.9, -2.3), belly)
	oval(Vector3.new(1.1, 0.9, 0.9), Vector3.new(0, 4.35, -3.3), pink)
	for _, side in { -1, 1 } do
		oval(Vector3.new(0.7, 0.8, 0.4), Vector3.new(side * 0.95, 5, -2.1), rgb(255, 255, 255))
		oval(Vector3.new(0.36, 0.46, 0.2), Vector3.new(side * 0.9, 4.95, -2.32), rgb(30, 22, 30))
		block(Vector3.new(1.1, 0.24, 0.3), Vector3.new(side * 0.95, 5.55, -2.1), rgb(54, 36, 32), CFrame.Angles(0, 0, side * 0.35))
		block(Vector3.new(0.4, 0.55, 0.2), Vector3.new(side * 0.24, 3.05, -2.95), rgb(255, 252, 240))
		limbAdd(paws[side], oval(Vector3.new(2.1, 1.3, 1.7), Vector3.new(side * 2.8, 2.1, -1.5), pink, CFrame.Angles(0, side * -0.4, side * 0.5)))
		for claw = -1, 1 do
			limbAdd(
				paws[side],
				block(
					Vector3.new(0.26, 0.26, 0.85),
					Vector3.new(side * 2.9 + claw * 0.5, 1.75 - claw * side * 0.25, -2.4),
					rgb(250, 240, 225),
					CFrame.Angles(-0.25, 0, 0)
				)
			)
		end
	end
	-- Son casque de mineur et sa lampe.
	limbAdd(helmet, oval(Vector3.new(3.9, 1.9, 3.9), Vector3.new(0, 6.15, -0.1), rgb(255, 196, 40)))
	limbAdd(helmet, block(Vector3.new(4.2, 0.3, 4.2), Vector3.new(0, 5.85, -0.1), rgb(235, 160, 25)))
	local lamp = limbAdd(helmet, oval(Vector3.new(1, 1, 0.6), Vector3.new(0, 6.35, -2), rgb(255, 250, 200)))
	if not gold then
		lamp.Material = Enum.Material.Neon
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		for side, limb in paws do
			-- Au repos, il gratte la terre : une patte, puis l'autre. À l'attaque, les deux se lèvent.
			local dig = math.max(0, math.sin(clock * 5 + (if side == 1 then math.pi else 0))) * 0.7
			local angle = if wind then 0.2 + lift * 2.7 else 0.1 + dig
			limbPose(limb, origin, around(Vector3.new(side * 2.2, 3, -1), CFrame.Angles(angle, 0, side * -lift * 0.3)))
		end
		-- Le casque dodeline, plus fort quand il s'abat.
		local nod = math.sin(clock * 2.5) * 0.04 + lift * 0.2
		limbPose(helmet, origin, around(Vector3.new(0, 5.6, 0), CFrame.Angles(nod, 0, math.sin(clock * 1.7) * 0.03)))
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Golem de pierre : de gros rochers, de la mousse et des cristaux sur les épaules.
local function golem(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done, paint = kit(parent, "Golem", gold)
	local stone, dark, moss = rgb(92, 98, 116), rgb(62, 66, 84), rgb(104, 160, 84)
	local function glow(part: BasePart): BasePart
		if not gold then
			part.Material = Enum.Material.Neon
		end
		return part
	end
	local arms: { [number]: Limb } = { [-1] = {}, [1] = {} }
	local head: Limb = {}
	local heart: BasePart
	-- Les gravats autour de lui.
	if not gold then
		for step = 1, 9 do
			local angle = step / 9 * 2 * math.pi
			local size = 1.2 + (step % 3) * 0.5
			block(
				Vector3.new(size, size * 0.7, size),
				Vector3.new(math.cos(angle) * 3.4, 0.35, math.sin(angle) * 3.4),
				if step % 2 == 0 then dark else rgb(130, 128, 136),
				CFrame.Angles(angle, angle * 2, 0.3)
			)
		end
	end
	block(Vector3.new(2.6, 2, 2.4), Vector3.new(0, 1, 0), dark)
	block(Vector3.new(4.8, 3.4, 3.4), Vector3.new(0, 3.5, 0), stone, CFrame.Angles(0, 0, 0.04))
	oval(Vector3.new(4.4, 2, 3.2), Vector3.new(0, 5.1, 0.1), stone)
	limbAdd(head, block(Vector3.new(2.8, 2.1, 2.4), Vector3.new(0, 6.2, -0.4), stone, CFrame.Angles(0.06, 0, 0)))
	limbAdd(head, block(Vector3.new(3.1, 0.55, 0.7), Vector3.new(0, 6.85, -1.5), dark, CFrame.Angles(-0.15, 0, 0)))
	limbAdd(head, oval(Vector3.new(2, 0.7, 1.8), Vector3.new(0.3, 7.35, -0.2), moss))
	-- Son cœur de lave et sa bouche.
	heart = block(Vector3.new(1.1, 1.1, 0.3), Vector3.new(0, 3.7, -1.72), rgb(255, 150, 40), CFrame.Angles(0, 0, math.pi / 4))
	glow(heart)
	limbAdd(head, block(Vector3.new(1.4, 0.28, 0.2), Vector3.new(0, 5.5, -1.62), dark))
	for _, side in { -1, 1 } do
		local arm = arms[side]
		limbAdd(head, glow(block(Vector3.new(0.6, 0.45, 0.2), Vector3.new(side * 0.65, 6.3, -1.62), rgb(255, 190, 60), CFrame.Angles(0, 0, side * 0.25))))
		limbAdd(arm, block(Vector3.new(1.9, 1.7, 2), Vector3.new(side * 3, 4.8, 0), dark, CFrame.Angles(0, 0, side * -0.25)))
		limbAdd(arm, block(Vector3.new(1.2, 2.4, 1.3), Vector3.new(side * 3.45, 3.1, -0.4), stone, CFrame.Angles(-0.25, 0, side * 0.1)))
		limbAdd(arm, block(Vector3.new(2, 1.8, 2.1), Vector3.new(side * 3.55, 1.45, -1), dark, CFrame.Angles(0, side * 0.3, 0)))
		limbAdd(arm, oval(Vector3.new(1.5, 0.6, 1.5), Vector3.new(side * 3, 5.75, 0), moss))
		for index = -1, 1 do
			local color = paint(rgb(150, 110, 255):Lerp(rgb(110, 210, 255), (index + 1) / 2))
			local foot = CFrame.new(side * (2.8 + index * 0.45), 5.5, 0.7 - math.abs(index) * 0.3)
				* CFrame.Angles(0.25, 0, side * -0.3 - index * 0.3)
			local first, second = Shapes.crystal(model, foot, 0.5, 1.5 - math.abs(index) * 0.5, color)
			glow(first)
			glow(second)
			limbAdd(arm, first)
			limbAdd(arm, second)
		end
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		for side, arm in arms do
			-- Au repos, les poings se balancent ; à l'attaque, il les dresse au-dessus de lui.
			local swing = math.sin(clock * 1.6 + (if side == 1 then math.pi else 0)) * 0.12
			local angle = if wind then 0.1 + lift * 2.7 else swing
			limbPose(arm, origin, around(Vector3.new(side * 3, 5.3, 0), CFrame.Angles(angle, 0, side * -lift * 0.35)))
		end
		-- La tête se penche en avant quand il frappe.
		local nod = math.sin(clock * 1.2) * 0.03 + lift * 0.25
		limbPose(head, origin, around(Vector3.new(0, 5.6, 0), CFrame.Angles(nod, 0, 0)))
		-- Son cœur bat, plus vite quand il attaque.
		local beat = 0.5 + 0.5 * math.sin(clock * (if wind then 9 else 3))
		if not gold then
			heart.Color = rgb(255, 120, 30):Lerp(rgb(255, 215, 90), beat)
			heart.Size = Vector3.new(1.1, 1.1, 0.3) * (0.92 + beat * 0.2)
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Scorpion géant : grosses pinces, pattes et dard recourbé au-dessus du dos. Les pinces claquent,
-- les pattes trottinent ; à l'attaque la queue se cambre en arrière, puis le dard fouette vers l'avant.
local function scorpion(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Scorpion", gold)
	local tailLimb: Limb = {}
	local arms: { [number]: Limb } = { [-1] = {}, [1] = {} }
	local jaws: { { limb: Limb, side: number, jaw: number } } = {}
	local legs: { { limb: Limb, phase: number } } = {}
	local shell, dark, claw = rgb(150, 48, 40), rgb(96, 30, 34), rgb(190, 70, 44)
	-- Le sable soulevé autour de lui.
	if not gold then
		for step = 1, 10 do
			local angle = step / 10 * 2 * math.pi
			local size = 1.8 + (step % 3) * 0.6
			oval(
				Vector3.new(size, size * 0.45, size),
				Vector3.new(math.cos(angle) * 3.4, 0.2, math.sin(angle) * 3.4),
				rgb(226, 180, 104):Lerp(rgb(246, 208, 134), step % 2)
			)
		end
	end
	oval(Vector3.new(4.2, 2.4, 4.4), Vector3.new(0, 1.9, 0.4), shell)
	oval(Vector3.new(3.2, 2.2, 2.6), Vector3.new(0, 2.2, -1.5), shell)
	for step = 1, 3 do
		block(Vector3.new(3.4 - step * 0.3, 0.25, 0.4), Vector3.new(0, 3.05 - step * 0.08, -0.6 + step * 0.75), dark)
	end
	-- La queue, en boules qui rétrécissent, et le dard.
	local tail = {
		Vector3.new(0, 2.6, 2.7),
		Vector3.new(0, 3.9, 3.5),
		Vector3.new(0, 5.4, 3.5),
		Vector3.new(0, 6.6, 2.7),
		Vector3.new(0, 7.2, 1.4),
	}
	for index, at in tail do
		local size = 2 - index * 0.16
		limbAdd(tailLimb, oval(Vector3.new(size, size, size), at, if index % 2 == 0 then dark else shell))
	end
	limbAdd(tailLimb, oval(Vector3.new(1.3, 1.3, 1.5), Vector3.new(0, 7, 0.2), claw))
	local sting = limbAdd(tailLimb, block(Vector3.new(0.35, 1.5, 0.35), Vector3.new(0, 6.2, -0.45), rgb(255, 220, 90), CFrame.Angles(0.6, 0, 0)))
	if not gold then
		sting.Material = Enum.Material.Neon
	end
	for _, side in { -1, 1 } do
		oval(Vector3.new(0.8, 0.9, 0.5), Vector3.new(side * 0.6, 3, -2.6), rgb(255, 255, 255))
		oval(Vector3.new(0.4, 0.5, 0.25), Vector3.new(side * 0.55, 2.95, -2.87), rgb(30, 20, 30))
		block(Vector3.new(0.95, 0.24, 0.3), Vector3.new(side * 0.6, 3.55, -2.65), dark, CFrame.Angles(0, 0, side * 0.35))
		-- Le bras et sa pince ouverte.
		limbAdd(arms[side], block(Vector3.new(0.8, 0.8, 2.4), Vector3.new(side * 2.2, 1.9, -2), dark, CFrame.Angles(0, side * -0.75, 0)))
		limbAdd(arms[side], oval(Vector3.new(2.2, 1.5, 2.2), Vector3.new(side * 3, 2.2, -3), claw))
		for _, jaw in { -1, 1 } do
			local limb: Limb = {}
			limbAdd(
				limb,
				oval(
					Vector3.new(0.7, 0.8, 2),
					Vector3.new(side * 3 + jaw * 0.6, 2.2, -4.3),
					if jaw == 1 then shell else claw,
					CFrame.Angles(0, jaw * 0.28, 0)
				)
			)
			table.insert(jaws, { limb = limb, side = side, jaw = jaw })
		end
		for leg = 0, 2 do
			local z = -0.6 + leg * 1.2
			local limb: Limb = {}
			limbAdd(limb, block(Vector3.new(1.8, 0.42, 0.42), Vector3.new(side * 2.5, 2, z), dark, CFrame.Angles(0, 0, side * 0.35)))
			limbAdd(limb, block(Vector3.new(0.42, 2.1, 0.42), Vector3.new(side * 3.45, 1.25, z), shell, CFrame.Angles(0, 0, side * 0.3)))
			-- Les pattes d'un côté et de l'autre, une sur deux, bougent en alternance.
			table.insert(legs, { limb = limb, phase = (leg + (if side == 1 then 1 else 0)) % 2 * math.pi })
		end
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		-- La queue se cambre en arrière pendant l'attaque, puis fouette vers l'avant.
		local strike = if wind and wind > 0.8 then math.sin((wind - 0.8) / 0.2 * math.pi) * 0.4 else 0
		local arch = lift * 0.75 - strike + math.sin(clock * 2) * 0.05
		limbPose(tailLimb, origin, around(Vector3.new(0, 2.6, 2.7), CFrame.Angles(arch, math.sin(clock * 1.3) * 0.06 * (1 - lift), 0)))
		-- Les bras s'écartent un peu à l'attaque ; les pinces claquent, grandes ouvertes avant le coup.
		for side, limb in arms do
			limbPose(limb, origin, around(Vector3.new(side * 1.5, 2, -1), CFrame.Angles(lift * 0.5, 0, 0)))
		end
		for _, entry in jaws do
			local close = if wind
				then (1 - lift) * 0.45 - lift * 0.15
				else (0.5 + 0.5 * math.sin(clock * 3 + entry.side)) * 0.45
			local turn = around(Vector3.new(entry.side * 3, 2.2, -3.3), CFrame.Angles(0, entry.jaw * close, 0))
			-- Les mâchoires suivent aussi le bras.
			local armTurn = around(Vector3.new(entry.side * 1.5, 2, -1), CFrame.Angles(lift * 0.5, 0, 0))
			limbPose(entry.limb, origin, armTurn * turn)
		end
		for _, entry in legs do
			local step = math.max(0, math.sin(clock * 7 + entry.phase)) * (if wind then 0.04 else 0.18)
			limbPose(entry.limb, origin, CFrame.new(0, step, 0))
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- La Pieuvre géante : coiffée d'un chapeau de pirate, ses six tentacules ondulent ; ceux de devant
-- se dressent puis frappent quand elle attaque.
local function kraken(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Kraken", gold)
	local skin, dark, pink = rgb(168, 76, 188), rgb(122, 50, 150), rgb(255, 164, 204)
	-- La glace brisée autour d'elle.
	if not gold then
		for step = 1, 10 do
			local angle = step / 10 * 2 * math.pi
			local size = 1.4 + (step % 3) * 0.6
			block(
				Vector3.new(size, size * 0.4, size),
				Vector3.new(math.cos(angle) * 4.4, 0.2, math.sin(angle) * 4.4),
				if step % 2 == 0 then rgb(226, 246, 255) else rgb(150, 210, 240),
				CFrame.Angles(0.25, angle, 0.2)
			)
		end
	end
	oval(Vector3.new(4.6, 3, 4.2), Vector3.new(0, 2.3, 0), skin)
	oval(Vector3.new(5, 5.6, 4.6), Vector3.new(0, 4.9, 0.5), skin)
	for _, spotAt in { Vector3.new(1.6, 6.6, -0.9), Vector3.new(-1.2, 7, -0.4), Vector3.new(2.1, 5.2, 0.2) } do
		oval(Vector3.new(0.8, 0.8, 0.5), spotAt, dark)
	end
	for _, side in { -1, 1 } do
		oval(Vector3.new(1.35, 1.55, 0.8), Vector3.new(side * 0.95, 4.1, -1.8), rgb(255, 255, 255))
		oval(Vector3.new(0.62, 0.8, 0.3), Vector3.new(side * 0.85, 4, -2.18), rgb(30, 20, 40))
		block(Vector3.new(1.4, 0.3, 0.4), Vector3.new(side * 0.95, 5, -1.95), dark, CFrame.Angles(0, 0, side * 0.35))
		oval(Vector3.new(0.8, 0.5, 0.3), Vector3.new(side * 1.65, 3.15, -1.75), pink)
	end
	oval(Vector3.new(1, 0.7, 0.5), Vector3.new(0, 2.9, -2.05), rgb(60, 24, 70))
	-- Le chapeau de pirate.
	oval(Vector3.new(4.4, 0.55, 3), Vector3.new(0, 7.45, 0.4), rgb(38, 34, 52))
	oval(Vector3.new(2.7, 2, 2.3), Vector3.new(0, 8, 0.5), rgb(38, 34, 52))
	oval(Vector3.new(0.75, 0.75, 0.3), Vector3.new(0, 8.15, -0.68), rgb(250, 248, 240))
	block(Vector3.new(2.8, 0.25, 0.2), Vector3.new(0, 7.75, -0.72), GOLD)

	local arms: { { angle: number, front: boolean, parts: { Part }, tips: { Part } } } = {}
	for index, degrees in { 32, -32, 90, -90, 148, -148 } do
		local arm = { angle = math.rad(degrees), front = math.abs(degrees) < 45, parts = {}, tips = {} }
		for step = 1, 7 do
			local size = 1.75 - step * 0.17
			table.insert(arm.parts, oval(Vector3.new(size, size, size), Vector3.zero, if index % 2 == 0 then skin else skin:Lerp(dark, 0.25)))
			table.insert(arm.tips, oval(Vector3.one * (size * 0.4), Vector3.zero, pink))
		end
		table.insert(arms, arm)
	end
	local heights = { 1.6, 1.05, 0.65, 0.5, 0.6, 0.95, 1.55 }
	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		for index, arm in arms do
			local out = Vector3.new(math.sin(arm.angle), 0, -math.cos(arm.angle))
			local side = Vector3.new(-out.Z, 0, out.X)
			local up = if arm.front then lift else 0
			for step, part in arm.parts do
				local reach = 1.4 + step * 0.72 * (1 - up * 0.45)
				local wave = math.sin(clock * 3 + step * 0.85 + index * 1.9)
				local at = out * reach
					+ side * (math.sin(clock * 2 + step * 0.7 + index) * 0.11 * step)
					+ Vector3.yAxis * (heights[step] + wave * 0.1 * step + up * step * 0.95)
				part.CFrame = origin * CFrame.new(at)
				arm.tips[step].CFrame = origin * CFrame.new(at + Vector3.yAxis * (part.Size.Y * 0.45))
			end
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Dragon de lave : il bat des ailes, remue la queue, et se cabre gueule ouverte avant de cracher.
local function dragon(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Dragon", gold)
	local scale, dark, belly, horn = rgb(206, 54, 36), rgb(112, 28, 34), rgb(255, 176, 52), rgb(255, 232, 170)
	local function glow(part: BasePart)
		if not gold then
			part.Material = Enum.Material.Neon
		end
	end
	if not gold then
		for step = 1, 10 do
			local angle = step / 10 * 2 * math.pi
			local size = 1.2 + (step % 3) * 0.5
			local rock = block(
				Vector3.new(size, size * 0.55, size),
				Vector3.new(math.cos(angle) * 3.9, 0.25, math.sin(angle) * 3.9),
				if step % 2 == 0 then rgb(46, 38, 46) else rgb(255, 120, 24),
				CFrame.Angles(angle, angle * 2, 0.3)
			)
			if step % 2 == 1 then
				glow(rock)
			end
		end
	end
	oval(Vector3.new(4, 3.9, 4.8), Vector3.new(0, 2.9, 0.6), scale)
	oval(Vector3.new(2.7, 3, 1.3), Vector3.new(0, 2.6, -1.4), belly)
	for _, side in { -1, 1 } do
		for _, z in { -0.5, 1.9 } do
			block(Vector3.new(1.1, 1.8, 1.2), Vector3.new(side * 1.55, 1.3, z), dark, CFrame.Angles(0, 0, side * 0.15))
			oval(Vector3.new(1.5, 0.8, 1.9), Vector3.new(side * 1.7, 0.4, z - 0.35), scale)
			block(Vector3.new(0.25, 0.25, 0.55), Vector3.new(side * 1.7, 0.3, z - 1.35), horn)
		end
	end
	for step = 0, 2 do
		block(Vector3.new(0.3, 0.9, 0.9), Vector3.new(0, 4.85 - step * 0.2, 0.2 + step * 0.95), dark, CFrame.Angles(math.pi / 4, 0, 0))
	end

	-- La queue.
	local tail: { Part } = {}
	for step = 1, 6 do
		local size = 2 - step * 0.22
		table.insert(tail, oval(Vector3.new(size, size, size * 1.35), Vector3.zero, if step % 2 == 0 then dark else scale))
	end
	local flame = block(Vector3.new(1.1, 1.1, 1.1), Vector3.zero, rgb(255, 140, 30))
	glow(flame)

	-- Le cou et la tête, puis la mâchoire, qui s'ouvre.
	local head: { BasePart } = {
		oval(Vector3.new(2.2, 2.4, 2.2), Vector3.new(0, 4.4, -1.4), scale),
		oval(Vector3.new(1.9, 2, 1.9), Vector3.new(0, 5.5, -1.9), scale),
		oval(Vector3.new(2.8, 2.2, 2.6), Vector3.new(0, 6.5, -2.4), scale),
		oval(Vector3.new(1.9, 1.1, 2.1), Vector3.new(0, 6.2, -3.8), scale),
	}
	local jaw: { BasePart } = { oval(Vector3.new(1.7, 0.6, 2), Vector3.new(0, 5.4, -3.5), belly) }
	for _, side in { -1, 1 } do
		table.insert(head, oval(Vector3.new(0.75, 0.8, 0.45), Vector3.new(side * 0.8, 7, -3.4), rgb(255, 236, 90)))
		table.insert(head, oval(Vector3.new(0.2, 0.6, 0.2), Vector3.new(side * 0.76, 6.98, -3.62), rgb(30, 14, 14)))
		table.insert(head, block(Vector3.new(1.1, 0.28, 0.45), Vector3.new(side * 0.82, 7.5, -3.35), dark, CFrame.Angles(0, 0, side * 0.4)))
		table.insert(head, block(Vector3.new(0.45, 1.9, 0.45), Vector3.new(side * 0.95, 7.9, -1.7), horn, CFrame.Angles(0.55, 0, side * -0.3)))
		table.insert(head, oval(Vector3.new(0.35, 0.3, 0.35), Vector3.new(side * 0.45, 6.55, -4.7), dark))
		table.insert(head, block(Vector3.new(0.2, 0.45, 0.2), Vector3.new(side * 0.55, 5.8, -4.5), rgb(255, 252, 240)))
	end

	-- Les ailes.
	local wings: { { side: number, parts: { { part: BasePart, at: CFrame } } } } = {}
	for _, side in { -1, 1 } do
		local wing = { side = side, parts = {} }
		local function add(part: BasePart)
			table.insert(wing.parts, { part = part, at = part.CFrame })
		end
		add(block(Vector3.new(4.2, 0.4, 0.4), Vector3.new(side * 3.4, 5.4, 0.5), dark, CFrame.Angles(0, 0, side * 0.3)))
		for step = 0, 2 do
			local length = 3 - step * 0.65
			add(block(
				Vector3.new(1.45, 0.14, length),
				Vector3.new(side * (2.15 + step * 1.35), 4.95 + step * 0.4, 0.6 + length / 2),
				rgb(255, 122, 36):Lerp(rgb(255, 186, 60), step / 2),
				CFrame.Angles(0, 0, side * 0.3)
			))
		end
		table.insert(wings, wing)
	end

	-- La tête et la mâchoire tournent à partir de leur place de départ.
	local headAt: { CFrame } = {}
	for index, part in head do
		headAt[index] = part.CFrame
	end
	local jawAt = jaw[1].CFrame

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		for _, wing in wings do
			local flap = math.sin(clock * (if wind then 11 else 4)) * (0.3 + lift * 0.15) + lift * 0.35
			local turn = around(Vector3.new(wing.side * 1.4, 4.4, 0.8), CFrame.Angles(0, 0, wing.side * flap))
			for _, entry in wing.parts do
				entry.part.CFrame = origin * turn * entry.at
			end
		end
		for step, part in tail do
			local sway = math.sin(clock * 2.4 - step * 0.7) * 0.22 * step
			part.CFrame = origin * CFrame.new(sway, 2.7 - step * 0.35 + math.max(0, step - 4) * 0.6, 2.4 + step * 0.9)
		end
		local last = tail[#tail].CFrame
		flame.CFrame = last * CFrame.new(0, 0.2, 1) * CFrame.Angles(clock * 3, clock * 4, 0)
		local nod = around(Vector3.new(0, 4, -1), CFrame.Angles(lift * 0.55 + math.sin(clock * 1.8) * 0.06, math.sin(clock * 1.3) * 0.1 * (1 - lift), 0))
		for index, part in head do
			part.CFrame = origin * nod * headAt[index]
		end
		local open = if wind then lift * 0.7 else math.max(0, math.sin(clock * 2.2)) * 0.15
		jaw[1].CFrame = origin * nod * around(Vector3.new(0, 5.8, -2.6), CFrame.Angles(-open, 0, 0)) * jawAt
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

local CANDY = { rgb(255, 82, 140), rgb(70, 200, 255), rgb(255, 205, 50), rgb(110, 220, 110), rgb(180, 110, 255) }

-- L'Ours gélatine géant, couronné : il tremblote, dodeline de la tête, et lève les pattes avant
-- de les abattre.
local function gummyking(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "GummyKing", gold)
	local jelly, deep, light = rgb(236, 50, 96), rgb(188, 24, 76), rgb(255, 138, 170)
	local function gel(part: Part): Part
		if not gold then
			part.Transparency = 0.18
			part.Material = Enum.Material.Glass
			part.Reflectance = 0.05
		end
		return part
	end
	-- Les dragées tombées autour de lui.
	if not gold then
		for step = 1, 10 do
			local angle = step / 10 * 2 * math.pi
			local size = 1 + (step % 3) * 0.45
			oval(
				Vector3.new(size, size, size),
				Vector3.new(math.cos(angle) * 4, size * 0.25, math.sin(angle) * 4),
				CANDY[step % #CANDY + 1]
			)
		end
	end
	gel(oval(Vector3.new(4.6, 4.8, 3.8), Vector3.new(0, 3, 0), jelly))
	oval(Vector3.new(2.7, 2.9, 0.9), Vector3.new(0, 2.8, -1.65), light)
	for _, side in { -1, 1 } do
		gel(oval(Vector3.new(2, 2.2, 2.2), Vector3.new(side * 1.5, 1.1, -0.2), deep))
		gel(oval(Vector3.new(1.8, 1.2, 2.2), Vector3.new(side * 1.65, 0.6, -1.1), jelly))
		oval(Vector3.new(0.9, 0.7, 0.3), Vector3.new(side * 1.65, 0.7, -2.2), light)
	end

	local head: { BasePart } = {
		gel(oval(Vector3.new(4, 3.6, 3.6), Vector3.new(0, 6.5, -0.2), jelly)),
		oval(Vector3.new(1.9, 1.4, 1.1), Vector3.new(0, 5.9, -1.9), light),
		oval(Vector3.new(0.8, 0.55, 0.4), Vector3.new(0, 6.3, -2.42), rgb(80, 12, 40)),
		block(Vector3.new(0.9, 0.2, 0.2), Vector3.new(0, 5.55, -2.4), rgb(80, 12, 40)),
	}
	for _, side in { -1, 1 } do
		table.insert(head, gel(oval(Vector3.new(1.5, 1.5, 0.9), Vector3.new(side * 1.6, 8.1, -0.1), deep)))
		table.insert(head, oval(Vector3.new(0.8, 0.8, 0.35), Vector3.new(side * 1.58, 8.1, -0.55), light))
		table.insert(head, oval(Vector3.new(0.7, 0.85, 0.4), Vector3.new(side * 0.85, 7.1, -1.85), rgb(255, 255, 255)))
		table.insert(head, oval(Vector3.new(0.35, 0.45, 0.2), Vector3.new(side * 0.8, 7.05, -2.08), rgb(30, 14, 30)))
		table.insert(head, block(Vector3.new(1, 0.25, 0.3), Vector3.new(side * 0.85, 7.75, -1.85), deep, CFrame.Angles(0, 0, side * 0.35)))
	end
	-- La couronne en sucre.
	table.insert(head, block(Vector3.new(2.2, 0.6, 2.2), Vector3.new(0, 8.4, -0.1), GOLD))
	for step = 0, 5 do
		local angle = step / 6 * 2 * math.pi
		local at = Vector3.new(math.cos(angle) * 0.95, 9, -0.1 + math.sin(angle) * 0.95)
		table.insert(head, block(Vector3.new(0.4, 0.9, 0.4), at, GOLD))
		table.insert(head, oval(Vector3.new(0.55, 0.55, 0.55), at + Vector3.new(0, 0.6, 0), CANDY[step % #CANDY + 1]))
	end

	local arms: { { side: number, parts: { { part: BasePart, at: CFrame } } } } = {}
	for _, side in { -1, 1 } do
		local arm = { side = side, parts = {} }
		for _, part in {
			gel(oval(Vector3.new(1.6, 2.8, 1.6), Vector3.new(side * 2.7, 3.7, -0.4), deep, CFrame.Angles(-0.3, 0, side * 0.5))),
			gel(oval(Vector3.new(1.8, 1.7, 1.8), Vector3.new(side * 3.3, 2.5, -0.9), jelly)),
			oval(Vector3.new(0.8, 0.8, 0.3), Vector3.new(side * 3.3, 2.5, -1.82), light),
		} do
			table.insert(arm.parts, { part = part, at = part.CFrame })
		end
		table.insert(arms, arm)
	end

	local headAt: { CFrame } = {}
	for index, part in head do
		headAt[index] = part.CFrame
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		local nod = around(
			Vector3.new(0, 5, 0),
			CFrame.Angles(lift * 0.25, 0, math.sin(clock * 2.6) * 0.1 * (1 - lift))
		)
		for index, part in head do
			part.CFrame = origin * nod * headAt[index]
		end
		for _, arm in arms do
			local sway = math.sin(clock * 3 + arm.side) * 0.12
			local turn = around(Vector3.new(arm.side * 2, 4.7, 0), CFrame.Angles(sway + lift * 2.5, 0, arm.side * lift * 0.5))
			for _, entry in arm.parts do
				entry.part.CFrame = origin * turn * entry.at
			end
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Crapaud géant, un champignon sur la tête : sa gorge respire, ses yeux clignent et il tire la
-- langue. Pour attaquer, il gonfle sa gorge puis bondit, et retombe quand ses flaques sont pleines.
local function toad(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Toad", gold)
	local skin, dark, belly = rgb(96, 164, 62), rgb(60, 112, 46), rgb(240, 226, 150)
	local red, cream = rgb(222, 48, 42), rgb(255, 238, 192)
	-- Les petits champignons à ses pieds : eux ne sautent pas.
	if not gold then
		for step = 1, 8 do
			local angle = step / 8 * 2 * math.pi + 0.3
			local size = 1 + (step % 3) * 0.35
			local at = Vector3.new(math.cos(angle) * 4.6, 0, math.sin(angle) * 4.6)
			block(Vector3.new(size * 0.35, size * 0.8, size * 0.35), at + Vector3.yAxis * (size * 0.4), cream)
			oval(Vector3.new(size, size * 0.65, size), at + Vector3.yAxis * (size * 0.85), if step % 2 == 0 then red else rgb(246, 150, 46))
		end
	end

	-- Tout ce qui suit bondit avec lui.
	local body: { { part: BasePart, at: CFrame } } = {}
	local function keep(part: Part): Part
		table.insert(body, { part = part, at = part.CFrame })
		return part
	end
	keep(oval(Vector3.new(5.8, 4, 4.8), Vector3.new(0, 2.5, 0.3), skin))
	keep(oval(Vector3.new(5.2, 2.8, 3.6), Vector3.new(0, 4.1, -0.7), skin))
	keep(oval(Vector3.new(3.8, 2.6, 1), Vector3.new(0, 1.7, -1.9), belly))
	keep(block(Vector3.new(3.4, 0.22, 0.3), Vector3.new(0, 3.85, -2.45), rgb(54, 40, 40)))
	for _, side in { -1, 1 } do
		keep(block(Vector3.new(0.8, 0.22, 0.3), Vector3.new(side * 1.9, 4.05, -2.3), rgb(54, 40, 40), CFrame.Angles(0, side * -0.4, side * 0.5)))
		-- Les gros yeux sur le dessus.
		keep(oval(Vector3.new(1.8, 1.8, 1.6), Vector3.new(side * 1.55, 5.35, -1.1), skin))
		keep(oval(Vector3.new(1.3, 1.4, 0.7), Vector3.new(side * 1.55, 5.45, -1.75), rgb(255, 226, 70)))
		keep(oval(Vector3.new(0.85, 0.4, 0.25), Vector3.new(side * 1.52, 5.42, -2.1), rgb(30, 22, 30)))
		keep(oval(Vector3.new(0.22, 0.2, 0.14), Vector3.new(side * 0.4, 4.6, -2.45), dark))
		keep(oval(Vector3.new(0.9, 0.5, 0.3), Vector3.new(side * 2.15, 3.4, -1.85), rgb(255, 150, 130)))
		-- Pattes de devant, et grosses cuisses repliées.
		keep(block(Vector3.new(1.1, 2.2, 1.1), Vector3.new(side * 2.3, 1.3, -1.5), dark, CFrame.Angles(0, 0, side * 0.25)))
		keep(oval(Vector3.new(2, 0.6, 1.8), Vector3.new(side * 2.6, 0.3, -2), skin))
		keep(oval(Vector3.new(2.1, 2.5, 3.2), Vector3.new(side * 2.8, 1.7, 1), dark))
		keep(oval(Vector3.new(1.8, 0.6, 3), Vector3.new(side * 3.35, 0.3, 0.2), skin))
		for toe = -1, 1 do
			keep(oval(Vector3.new(0.6, 0.45, 0.6), Vector3.new(side * 2.6 + toe * 0.7, 0.25, -2.9), belly))
			keep(oval(Vector3.new(0.55, 0.45, 0.55), Vector3.new(side * 3.35 + toe * 0.65, 0.25, -1.4), belly))
		end
	end
	-- Ses verrues.
	for _, wart in { Vector3.new(2.2, 3.8, 0.9), Vector3.new(-1.9, 4.2, 1.1), Vector3.new(0.9, 3.9, 2.3), Vector3.new(-2.4, 2.9, 1.7), Vector3.new(1.9, 2.3, 2.4) } do
		keep(oval(Vector3.new(0.75, 0.6, 0.75), wart, dark))
	end
	-- Le champignon qui pousse sur sa tête.
	local lean = CFrame.Angles(0.1, 0, -0.18)
	keep(block(Vector3.new(0.8, 1.2, 0.8), Vector3.new(0.2, 5.85, 0.2), cream, lean))
	keep(oval(Vector3.new(3.4, 1.8, 3.4), Vector3.new(0.35, 6.7, 0.2), red, lean))
	for _, dot in { Vector3.new(0.35, 7.55, 0.1), Vector3.new(-0.8, 7.1, -0.8), Vector3.new(1.55, 6.9, -0.7), Vector3.new(0.5, 6.85, -1.45), Vector3.new(1.4, 7.15, 1) } do
		keep(oval(Vector3.new(0.6, 0.35, 0.6), dot, cream, lean))
	end

	-- La gorge, qui gonfle, et la langue.
	local throatSize, throatAt = Vector3.new(3, 1.7, 1.6), Vector3.new(0, 2.9, -2.1)
	local throat = oval(throatSize, throatAt, belly)
	local tongue = oval(Vector3.new(0.9, 0.35, 0.5), Vector3.new(0, 3.8, -2.2), rgb(244, 104, 134))
	local lids: { BasePart } = {}
	for _, side in { -1, 1 } do
		table.insert(lids, oval(Vector3.new(1.45, 0.2, 0.8), Vector3.new(side * 1.55, 6.1, -1.75), dark))
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		-- Les deux tiers de l'attaque : la gorge gonfle et il se tasse. Le reste : le bond.
		local swell = if wind then math.min(1, wind / 0.65) else 0
		local jump = if wind then math.max(0, (wind - 0.65) / 0.35) else 0
		local height = math.sin(jump * math.pi) * 6
		local crouch = if jump > 0 then 0 else swell * 0.5
		local base = origin * CFrame.new(0, height - crouch, 0) * around(Vector3.new(0, 2.5, 0), CFrame.Angles(math.sin(jump * 2 * math.pi) * 0.35, 0, 0))
		for _, entry in body do
			entry.part.CFrame = base * entry.at
		end
		local breath = math.sin(clock * 3) * 0.06
		local puff = 1 + breath + (if jump > 0 then (1 - jump) * 0.9 else swell * 0.9)
		throat.Size = throatSize * puff
		throat.CFrame = base * CFrame.new(throatAt + Vector3.new(0, -(puff - 1) * 0.35, -(puff - 1) * 0.5))
		-- De temps en temps, un coup de langue (pas pendant l'attaque).
		local flick = clock % 3.7
		local out = if not wind and flick < 0.45 then math.sin(flick / 0.45 * math.pi) else 0
		tongue.Size = Vector3.new(0.9, 0.35, 0.5 + out * 3.2)
		tongue.CFrame = base * CFrame.new(0, 3.8 - out * 0.3, -2.2 - out * 1.8)
		-- Ses paupières descendent le temps d'un clignement.
		local blink = if clock % 2.9 < 0.16 then 1 else 0
		for index, lid in lids do
			local side = if index == 1 then -1 else 1
			lid.Size = Vector3.new(1.45, 0.2 + blink * 1.25, 0.8)
			lid.CFrame = base * CFrame.new(side * 1.55, 6.1 - blink * 0.65, -1.75 - blink * 0.2)
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Renard de cristal : il se cabre, la queue en éventail dressée, avant d'abattre ses pointes.
local function crystalfox(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "CrystalFox", gold)
	local ice, deep, violet, pink = rgb(170, 222, 255), rgb(110, 170, 235), rgb(176, 130, 255), rgb(255, 130, 200)
	local dark = rgb(54, 52, 96)
	-- Les éclats plantés autour de lui : eux ne bougent pas.
	if not gold then
		for step = 1, 9 do
			local angle = step / 9 * 2 * math.pi + 0.2
			local height = 1.6 + (step % 3) * 0.9
			local spike = block(
				Vector3.new(0.8, height, 0.8),
				Vector3.new(math.cos(angle) * 5.2, height / 2 - 0.1, math.sin(angle) * 5.2),
				if step % 2 == 0 then violet else deep,
				CFrame.Angles(math.sin(angle) * 0.25, angle, math.cos(angle) * 0.25)
			)
			spike.Material = Enum.Material.Glass
		end
	end

	-- Tout ce qui suit se cabre avec lui.
	local body: { { part: BasePart, at: CFrame } } = {}
	local function keep(part: Part): Part
		table.insert(body, { part = part, at = part.CFrame })
		return part
	end
	keep(oval(Vector3.new(3.4, 3.2, 5.6), Vector3.new(0, 3.1, 0.6), ice))
	keep(oval(Vector3.new(2.6, 1.6, 3.2), Vector3.new(0, 2.2, -0.4), rgb(236, 248, 255)))
	-- La tête, le museau et les oreilles en éclats.
	keep(oval(Vector3.new(2.9, 2.5, 2.7), Vector3.new(0, 4.5, -2.5), ice))
	keep(oval(Vector3.new(1.35, 1.15, 1.9), Vector3.new(0, 4.1, -4), rgb(236, 248, 255)))
	keep(oval(Vector3.new(0.55, 0.45, 0.4), Vector3.new(0, 4.35, -4.9), dark))
	for _, side in { -1, 1 } do
		keep(block(Vector3.new(0.7, 2.6, 0.9), Vector3.new(side * 0.95, 6.5, -2.2), violet, CFrame.Angles(0, 0, -side * 0.22))).Material =
			Enum.Material.Glass
		keep(block(Vector3.new(0.3, 1.6, 0.4), Vector3.new(side * 0.95, 6.4, -2.4), pink, CFrame.Angles(0, 0, -side * 0.22))).Material =
			Enum.Material.Neon
		keep(oval(Vector3.new(0.7, 0.85, 0.4), Vector3.new(side * 0.95, 4.85, -3.7), rgb(255, 255, 255)))
		keep(oval(Vector3.new(0.38, 0.55, 0.3), Vector3.new(side * 0.95, 4.8, -3.95), rgb(255, 60, 170))).Material = Enum.Material.Neon
		keep(oval(Vector3.new(0.7, 0.4, 0.3), Vector3.new(side * 1.5, 4.1, -3.5), pink))
		-- Quatre pattes à bouts sombres.
		keep(block(Vector3.new(0.95, 2.3, 1), Vector3.new(side * 1.15, 1.15, -1.5), deep))
		keep(block(Vector3.new(0.95, 2.3, 1.1), Vector3.new(side * 1.15, 1.15, 2.4), deep))
		keep(oval(Vector3.new(1.1, 0.5, 1.5), Vector3.new(side * 1.15, 0.25, -1.7), dark))
		keep(oval(Vector3.new(1.1, 0.5, 1.5), Vector3.new(side * 1.15, 0.25, 2.2), dark))
	end
	-- Des cristaux plantés le long du dos.
	for step = 0, 3 do
		local size = 1.8 - step * 0.28
		keep(block(
			Vector3.new(0.7, size, 0.7),
			Vector3.new(0, 4.9 + step * 0.05, -0.6 + step * 1.1),
			if step % 2 == 0 then violet else pink,
			CFrame.Angles(0.35, 0, 0)
		)).Material = Enum.Material.Glass
	end

	-- La queue : cinq cristaux en éventail, qui se balancent.
	local tail: { BasePart } = {}
	local colors = { violet, deep, pink, deep, violet }
	for index, color in colors do
		local size = if index == 3 then 4.4 else 3.6
		local part = block(Vector3.new(0.9, size, 0.9), Vector3.zero, color)
		part.Material = if index % 2 == 1 then Enum.Material.Glass else Enum.Material.Neon
		table.insert(tail, part)
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		-- Il se cabre : l'avant monte, la queue se dresse. À la fin il retombe d'un coup.
		local base = origin * around(Vector3.new(0, 2, 2.4), CFrame.Angles(lift * 0.32, 0, 0))
		for _, entry in body do
			entry.part.CFrame = base * entry.at
		end
		local root = base * CFrame.new(0, 3.2, 2.9)
		for index, part in tail do
			local spread = (index - 3) * (0.34 + lift * 0.25)
			local sway = math.sin(clock * 2.2 + index * 0.9) * 0.08
			local size = part.Size.Y
			part.CFrame = root * CFrame.Angles(-1 - lift * 0.55 + sway, 0, spread) * CFrame.new(0, size / 2, 0)
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Nuage d'orage : un gros nuage violet et grognon, un éclair pendu dessous. Quand il attaque, il
-- gonfle et monte, et l'éclair crépite avant de tomber.
local function stormcloud(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "StormCloud", gold)
	local dark, mid, light = rgb(78, 72, 124), rgb(104, 96, 156), rgb(142, 134, 190)
	local bolt = rgb(255, 238, 90)
	-- Des flaques de pluie sur le sol : elles ne bougent pas.
	if not gold then
		for step = 1, 7 do
			local angle = step / 7 * 2 * math.pi + 0.4
			local puddle = oval(
				Vector3.new(2.2 + (step % 3) * 0.5, 0.15, 1.6 + (step % 2) * 0.5),
				Vector3.new(math.cos(angle) * 4.6, 0.08, math.sin(angle) * 4.6),
				rgb(120, 150, 215),
				CFrame.Angles(0, angle, 0)
			)
			puddle.Material = Enum.Material.Glass
		end
	end

	-- Tout ce qui suit monte et descend avec lui.
	local body: { { part: BasePart, at: CFrame } } = {}
	local function keep(part: Part): Part
		table.insert(body, { part = part, at = part.CFrame })
		return part
	end
	-- Les bosses du nuage : le plus clair en haut, le plus sombre dessous.
	keep(oval(Vector3.new(7.4, 3.6, 5.8), Vector3.new(0, 4.6, 0), dark))
	keep(oval(Vector3.new(4.6, 3.6, 4.4), Vector3.new(-3.4, 4.9, 0.3), mid))
	keep(oval(Vector3.new(4.6, 3.4, 4.2), Vector3.new(3.5, 4.8, 0.2), mid))
	keep(oval(Vector3.new(5, 3.8, 4.4), Vector3.new(-1.2, 6.6, 0.4), light))
	keep(oval(Vector3.new(4.4, 3.4, 4), Vector3.new(1.9, 6.4, -0.2), light))
	keep(oval(Vector3.new(3.2, 2.4, 3), Vector3.new(0.2, 7.9, 0.2), rgb(176, 168, 216)))
	-- Son visage, vers -Z : deux yeux furieux et une bouche qui boude.
	for _, side in { -1, 1 } do
		keep(oval(Vector3.new(1.3, 1.5, 0.6), Vector3.new(side * 1.35, 5.1, -2.65), rgb(255, 255, 255)))
		keep(oval(Vector3.new(0.6, 0.8, 0.4), Vector3.new(side * 1.25, 5, -2.95), rgb(34, 28, 56)))
		keep(block(Vector3.new(1.7, 0.32, 0.4), Vector3.new(side * 1.45, 6, -2.7), rgb(40, 32, 70), CFrame.Angles(0, 0, side * 0.4)))
		keep(oval(Vector3.new(1, 0.6, 0.35), Vector3.new(side * 2.6, 4.2, -2.55), rgb(255, 140, 170)))
	end
	keep(oval(Vector3.new(2.2, 0.9, 0.5), Vector3.new(0, 3.9, -2.8), rgb(40, 32, 70)))

	-- L'éclair en zigzag sous le nuage.
	local flashes: { BasePart } = {}
	for index, spec in {
		{ Vector3.new(0.4, 2.4, 0), 1.4, 0.35 },
		{ Vector3.new(-0.5, 1.2, 0), 1.2, -0.45 },
		{ Vector3.new(0.3, 0.2, 0), 1, 0.4 },
	} do
		local part = keep(block(Vector3.new(0.55, spec[2] :: number, 0.55), spec[1] :: Vector3, bolt, CFrame.Angles(0, 0, spec[3] :: number)))
		part.Material = Enum.Material.Neon
		flashes[index] = part
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		local bob = math.sin(clock * 1.8) * 0.25
		-- Il gonfle, monte, puis retombe d'un coup au moment de la foudre.
		local base = origin * CFrame.new(0, bob + lift * 1.3, 0)
		for _, entry in body do
			entry.part.CFrame = base * entry.at
		end
		for _, part in flashes do
			part.Transparency = if gold then 0
				elseif wind then (if math.sin(clock * 50 + part.Size.Y * 7) > -0.2 then 0 else 0.85)
				else 0.55
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

-- Le Robot à clé : un jouet de fer-blanc rouge et bleu, une grande clé dans le dos. Quand il
-- attaque, il lève les poings au-dessus de sa tête, puis les abat.
local function robot(parent: Instance, gold: boolean): (Model, Pose?)
	local model, oval, block, done = kit(parent, "Robot", gold)
	local red, blue, steel, yellow = rgb(222, 62, 62), rgb(70, 132, 224), rgb(176, 184, 198), rgb(255, 208, 60)
	local dark = rgb(48, 52, 66)
	-- Un tapis de jeu sous ses pieds : trois cubes de bois éparpillés (ils ne bougent pas).
	if not gold then
		for step = 1, 3 do
			local angle = step / 3 * 2 * math.pi + 0.5
			block(
				Vector3.new(1.4, 1.4, 1.4),
				Vector3.new(math.cos(angle) * 5, 0.7, math.sin(angle) * 5),
				({ rgb(240, 90, 80), rgb(90, 190, 110), rgb(250, 210, 70) })[step],
				CFrame.Angles(0, angle * 2, 0)
			)
		end
	end
	-- Pieds et jambes.
	for _, side in { -1, 1 } do
		block(Vector3.new(2.4, 1.2, 3.6), Vector3.new(side * 1.7, 0.6, -0.2), dark)
		block(Vector3.new(1.3, 1.6, 1.3), Vector3.new(side * 1.7, 1.9, 0), steel)
	end
	-- Le corps, son plastron et ses boutons.
	block(Vector3.new(5.6, 4.2, 4.2), Vector3.new(0, 4.6, 0), red)
	block(Vector3.new(3.4, 2.2, 0.35), Vector3.new(0, 4.9, -2.15), yellow)
	for step, color in { rgb(70, 132, 224), rgb(90, 200, 120), rgb(255, 255, 255) } do
		local light = oval(Vector3.new(0.7, 0.7, 0.4), Vector3.new((step - 2) * 1.0, 5.1, -2.45), color)
		if not gold then
			light.Material = Enum.Material.Neon
		end
	end
	block(Vector3.new(2.6, 0.4, 0.3), Vector3.new(0, 3.9, -2.4), dark)
	-- La tête : un grand carré bleu, deux yeux ronds, une grille en guise de bouche.
	block(Vector3.new(4.6, 3.2, 3.8), Vector3.new(0, 8, 0), blue)
	for _, side in { -1, 1 } do
		oval(Vector3.new(1.3, 1.3, 0.5), Vector3.new(side * 1.2, 8.5, -1.95), rgb(255, 255, 255))
		local pupil = oval(Vector3.new(0.6, 0.6, 0.4), Vector3.new(side * 1.2, 8.45, -2.25), rgb(255, 70, 40))
		if not gold then
			pupil.Material = Enum.Material.Neon
		end
		block(Vector3.new(1.5, 0.3, 0.3), Vector3.new(side * 1.2, 9.4, -2), dark, CFrame.Angles(0, 0, side * 0.35))
		oval(Vector3.new(0.9, 0.9, 0.9), Vector3.new(side * 2.5, 8, 0), steel) -- les boulons des oreilles
	end
	for step = -2, 2 do
		block(Vector3.new(0.3, 0.7, 0.3), Vector3.new(step * 0.45, 7.1, -1.95), dark)
	end
	block(Vector3.new(0.3, 1.4, 0.3), Vector3.new(0, 10.3, 0), steel)
	oval(Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 11.1, 0), red)

	-- Ce qui bouge : les bras (tournent autour de l'épaule) et la clé (tourne dans le dos).
	local shoulder = 6.1
	local arms: { { part: BasePart, at: CFrame, side: number } } = {}
	for _, side in { -1, 1 } do
		local upper = block(Vector3.new(1.3, 3.4, 1.3), Vector3.new(side * 3.5, shoulder - 1.7, 0), steel)
		local fist = block(Vector3.new(2.1, 2.1, 2.1), Vector3.new(side * 3.5, shoulder - 3.8, 0), yellow)
		table.insert(arms, { part = upper, at = upper.CFrame, side = side })
		table.insert(arms, { part = fist, at = fist.CFrame, side = side })
	end
	local keyPoint = Vector3.new(0, 5, 2.6)
	local key: { { part: BasePart, at: CFrame } } = {}
	for _, part in {
		block(Vector3.new(0.6, 0.6, 1.2), Vector3.new(0, 5, 2.6), steel),
		block(Vector3.new(4.4, 0.6, 0.6), Vector3.new(0, 5, 3.3), yellow),
		oval(Vector3.new(1.7, 1.7, 0.6), Vector3.new(-2.2, 5, 3.3), yellow),
		oval(Vector3.new(1.7, 1.7, 0.6), Vector3.new(2.2, 5, 3.3), yellow),
	} do
		table.insert(key, { part = part, at = part.CFrame })
	end

	local function pose(clock: number, wind: number?)
		local origin = model:GetPivot()
		local lift = raised(wind)
		local shake = if wind then math.sin(clock * 45) * 0.12 * lift else 0
		local base = origin * CFrame.new(0, math.abs(math.sin(clock * 3)) * 0.15, 0)
		for _, entry in arms do
			local swing = if wind then lift * 2.7 else math.sin(clock * 3 + entry.side) * 0.15
			local turn = around(Vector3.new(entry.side * 3.5, shoulder, 0), CFrame.Angles(swing + shake, 0, 0))
			entry.part.CFrame = base * turn * entry.at
		end
		for _, entry in key do
			entry.part.CFrame = base * around(keyPoint, CFrame.Angles(0, 0, clock * (if wind then 7 else 2))) * entry.at
		end
	end
	done() -- le pivot d'abord : la pose s'en sert
	pose(0, nil)
	return model, if gold then nil else pose
end

EventModels.CandyColors = CANDY
EventModels.PinataBar = 9.6 -- hauteur de la barre qui porte la piñata
EventModels.PinataBody = -4.4 -- milieu de la piñata, sous la barre

-- Les deux sucres d'orge et la barre qui portent la piñata.
function EventModels.pinataStand(parent: Instance): Model
	local _, oval, block, done = kit(parent, "PinataStand", false)
	local red, white = rgb(232, 50, 70), rgb(250, 248, 244)
	for _, side in { -1, 1 } do
		for step = 0, 7 do
			block(
				Vector3.new(0.7, 1.25, 0.7),
				Vector3.new(side * 4.2, 0.6 + step * 1.25, 0),
				if step % 2 == 0 then red else white
			)
		end
		oval(Vector3.new(1.3, 1.3, 1.3), Vector3.new(side * 4.2, 10.2, 0), rgb(255, 205, 50))
		oval(Vector3.new(2, 0.8, 2), Vector3.new(side * 4.2, 0.2, 0), rgb(255, 130, 180))
	end
	block(Vector3.new(8.4, 0.5, 0.5), Vector3.new(0, EventModels.PinataBar, 0), rgb(150, 92, 48))
	return done()
end

-- La piñata : un petit âne en papier multicolore au bout de sa corde. Son pivot est en haut de la
-- corde, pour qu'elle se balance.
function EventModels.pinata(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Pinata", false)
	local y = EventModels.PinataBody
	block(Vector3.new(0.18, -y - 1.2, 0.18), Vector3.new(0, (y + 1.2) / 2, 0), rgb(236, 220, 180))
	-- Le corps rayé, en tranches.
	for step = -2, 2 do
		block(Vector3.new(0.82, 2.4, 2.1), Vector3.new(step * 0.8, y, 0), CANDY[step + 3])
	end
	-- Le cou et la tête, d'un côté ; la queue de l'autre.
	block(Vector3.new(1.1, 1.8, 1.2), Vector3.new(-2.1, y + 1.4, 0), CANDY[2], CFrame.Angles(0, 0, 0.3))
	block(Vector3.new(2, 1.2, 1.3), Vector3.new(-2.9, y + 2.3, 0), CANDY[1])
	block(Vector3.new(0.6, 0.9, 1), Vector3.new(-3.9, y + 2.1, 0), CANDY[3])
	for _, side in { -1, 1 } do
		block(Vector3.new(0.4, 1.4, 0.35), Vector3.new(-2.35, y + 3.45, side * 0.45), CANDY[5], CFrame.Angles(side * 0.2, 0, -0.25))
		oval(Vector3.new(0.45, 0.55, 0.2), Vector3.new(-3, y + 2.5, side * 0.68), rgb(255, 255, 255))
		oval(Vector3.new(0.22, 0.3, 0.12), Vector3.new(-3.04, y + 2.48, side * 0.8), rgb(30, 20, 30))
		for _, x in { -1.5, 1.5 } do
			block(Vector3.new(0.65, 1.7, 0.65), Vector3.new(x, y - 1.8, side * 0.6), CANDY[4])
			block(Vector3.new(0.75, 0.4, 0.75), Vector3.new(x, y - 2.7, side * 0.6), CANDY[3])
		end
	end
	for step = -1, 1 do
		block(
			Vector3.new(0.25, 1.6, 0.25),
			Vector3.new(2.45, y - 0.1, step * 0.3),
			CANDY[step + 3],
			CFrame.Angles(step * 0.3, 0, 0.7)
		)
	end
	local glint = oval(Vector3.new(0.5, 0.5, 0.5), Vector3.new(0, y + 1.3, 0), rgb(255, 235, 140))
	sparkle(glint, rgb(255, 235, 140))
	return done()
end

-- Un bonbon dans son papier, centré sur son pivot.
function EventModels.candy(parent: Instance, id: number): Model
	local color = CANDY[id % #CANDY + 1]
	local _, oval, block, done = kit(parent, "Candy", false)
	local core = oval(Vector3.new(1.5, 1.15, 1.15), Vector3.zero, color)
	oval(Vector3.new(0.35, 1.18, 1.18), Vector3.zero, rgb(255, 255, 255))
	for _, side in { -1, 1 } do
		for _, tilt in { -1, 1 } do
			block(
				Vector3.new(0.75, 0.2, 0.55),
				Vector3.new(side * 1.05, tilt * 0.22, 0),
				color:Lerp(Color3.new(1, 1, 1), 0.3),
				CFrame.Angles(0, 0, side * tilt * 0.55)
			)
		end
	end
	sparkle(core, color)
	return done()
end

-- Le bâton à piñata : un sucre d'orge.
function EventModels.stick(parent: Instance): Model
	local _, _, block, done = kit(parent, "Stick", false)
	for step = 0, 6 do
		block(
			Vector3.new(0.38, 0.52, 0.38),
			Vector3.new(0, -0.3 + step * 0.52, 0),
			if step % 2 == 0 then rgb(232, 50, 70) else rgb(250, 248, 244)
		)
	end
	block(Vector3.new(0.38, 0.38, 0.9), Vector3.new(0, 3.1, -0.3), rgb(250, 248, 244))
	block(Vector3.new(0.38, 0.55, 0.38), Vector3.new(0, 2.8, -0.75), rgb(232, 50, 70))
	return done()
end

-- Un boss par nom (voir EventConfig.Planets). Ceux qui ont des membres mobiles rendent aussi leur
-- animation.
EventModels.Bosses = {
	mole = mole,
	golem = golem,
	scorpion = scorpion,
	kraken = kraken,
	dragon = dragon,
	gummyking = gummyking,
	toad = toad,
	crystalfox = crystalfox,
	stormcloud = stormcloud,
	robot = robot,
} :: { [string]: (Instance, boolean) -> (Model, Pose?) }

-- Le rocher brûlant que crache le volcan.
function EventModels.shot(parent: Instance): Model
	local model, _, block, done = kit(parent, "Shot", false)
	local core = block(Vector3.new(2.1, 1.9, 2), Vector3.zero, rgb(60, 40, 44), CFrame.Angles(0.5, 0.4, 0.3))
	for step = -1, 1 do
		block(Vector3.new(0.35, 2.15, 2.15), Vector3.new(step * 0.65, 0, 0), rgb(255, 110, 24), CFrame.Angles(0.5 + step, 0.4, 0.3)).Material =
			Enum.Material.Neon
	end
	sparkle(core, rgb(255, 160, 40))
	return done()
end

-- Un éclat du coup d'un boss : terre (Taupe), rocher (Golem), dard de venin (Scorpion), bout de
-- tentacule (Pieuvre), flamme (Dragon), éclaboussure de vase (Crapaud) ou boule de gelée (Ours). Rend la pièce, son inclinaison et
-- la hauteur où elle monte.
function EventModels.impact(parent: Instance, name: string, index: number): (Part, CFrame, number)
	local spin = CFrame.Angles(0, index * 2.4, 0)
	local lean = CFrame.Angles(math.sin(index) * 0.35, index * 2.4, math.cos(index) * 0.35)
	local part: Part
	if name == "mole" then
		local color = rgb(150, 104, 62):Lerp(rgb(104, 70, 44), (index % 3) / 2)
		part = Shapes.ellipsoid(parent, Vector3.new(2.6, 1.9, 2.6), CFrame.identity, color)
		return part, spin, 0.5
	elseif name == "golem" then
		local color = rgb(120, 124, 140):Lerp(rgb(70, 74, 92), (index % 3) / 2)
		part = Shapes.block(parent, Vector3.new(1.4, 2.8, 1.4), CFrame.identity, color)
		return part, lean, 1.1
	elseif name == "scorpion" then
		part = Shapes.block(parent, Vector3.new(0.6, 3.2, 0.6), CFrame.identity, rgb(150, 230, 90))
		part.Material = Enum.Material.Neon
		return part, lean, 1.3
	elseif name == "kraken" then
		local color = if index % 2 == 0 then rgb(168, 76, 188) else rgb(255, 164, 204)
		part = Shapes.ellipsoid(parent, Vector3.new(1.3, 4.6, 1.3), CFrame.identity, color)
		return part, lean, 1.8
	elseif name == "dragon" then
		local color = rgb(255, 90, 20):Lerp(rgb(255, 210, 60), (index % 4) / 3)
		part = Shapes.block(parent, Vector3.new(1.5, 2.4, 1.5), CFrame.identity, color)
		part.Material = Enum.Material.Neon
		return part, lean * CFrame.Angles(0, 0, math.pi / 4), 2.2
	elseif name == "toad" then
		local color = rgb(150, 220, 80):Lerp(rgb(80, 150, 60), (index % 3) / 2)
		local size = if index % 3 == 0 then Vector3.new(1, 1.6, 1) else Vector3.new(3, 0.9, 3)
		part = Shapes.ellipsoid(parent, size, CFrame.identity, color)
		return part, spin, if index % 3 == 0 then 1.8 else 0.4
	elseif name == "crystalfox" then
		local color = ({ rgb(170, 222, 255), rgb(176, 130, 255), rgb(255, 130, 200) })[index % 3 + 1]
		part = Shapes.block(parent, Vector3.new(0.9, 3.8, 0.9), CFrame.identity, color)
		part.Material = Enum.Material.Neon
		return part, lean, 1.6
	elseif name == "stormcloud" then
		-- Un éclat d'éclair, ou une goutte de pluie qui retombe.
		if index % 2 == 0 then
			part = Shapes.block(parent, Vector3.new(0.6, 3.4, 0.6), CFrame.identity, rgb(255, 238, 90))
			part.Material = Enum.Material.Neon
			return part, lean, 1.8
		end
		part = Shapes.ellipsoid(parent, Vector3.new(0.9, 1.4, 0.9), CFrame.identity, rgb(150, 180, 240))
		return part, spin, 1
	elseif name == "robot" then
		-- Un boulon ou un cube de bois qui saute.
		local color = ({ rgb(222, 62, 62), rgb(70, 132, 224), rgb(255, 208, 60), rgb(90, 190, 110) })[index % 4 + 1]
		local size = if index % 2 == 0 then Vector3.new(1.3, 1.3, 1.3) else Vector3.new(0.8, 2.2, 0.8)
		part = Shapes.block(parent, size, CFrame.identity, color)
		return part, lean, 1.5
	end
	part = Shapes.ellipsoid(parent, Vector3.new(1.9, 1.9, 1.9), CFrame.identity, CANDY[index % #CANDY + 1])
	part.Transparency = 0.15
	return part, spin, 1.4
end

-- Le volcan de l'éruption.
function EventModels.volcano(parent: Instance): Model
	local model, oval, block, done = kit(parent, "Volcano", false)
	for step = 0, 5 do
		Shapes.pillar(model, 8.4 - step * 1.15, 1.1, CFrame.new(0, step, 0), rgb(88, 56, 52):Lerp(rgb(52, 36, 42), step / 5))
	end
	local lava = Shapes.pillar(model, 2.2, 0.3, CFrame.new(0, 6, 0), rgb(255, 150, 30))
	lava.Material = Enum.Material.Neon
	for step = 1, 5 do
		local angle = step / 5 * 2 * math.pi
		local streak = block(
			Vector3.new(0.55, 3.4 - (step % 3) * 0.8, 0.3),
			Vector3.new(math.cos(angle) * 1.8, 4.6 + (step % 3) * 0.3, math.sin(angle) * 1.8),
			rgb(255, 108, 20),
			CFrame.Angles(0, -angle + math.pi / 2, 0) * CFrame.Angles(-0.5, 0, 0)
		)
		streak.Material = Enum.Material.Neon
		oval(Vector3.new(1.8, 1.1, 1.8), Vector3.new(math.cos(angle + 0.6) * 4.3, 0.3, math.sin(angle + 0.6) * 4.3), rgb(66, 44, 48))
	end
	sparkle(lava, rgb(255, 190, 60))
	return done()
end

-- Une pépite brûlante, centrée sur son pivot.
function EventModels.ember(parent: Instance, id: number): Model
	local _, oval, block, done = kit(parent, "Ember", false)
	local core = oval(Vector3.new(1.5, 1.2, 1.4), Vector3.zero, GOLD)
	core.Material = Enum.Material.Neon
	block(Vector3.new(0.8, 0.8, 0.8), Vector3.new(0.4, 0.3, 0.2), rgb(255, 140, 30), CFrame.Angles(id, 0.6, 0.8)).Material =
		Enum.Material.Neon
	block(Vector3.new(0.7, 0.7, 0.7), Vector3.new(-0.45, -0.15, -0.2), rgb(255, 240, 150), CFrame.Angles(0.5, id, 0.7)).Material =
		Enum.Material.Neon
	sparkle(core, rgb(255, 215, 90))
	return done()
end

-- Un coquillage ouvert avec sa perle, posé sur le sol.
function EventModels.shell(parent: Instance, id: number): Model
	local colors = { rgb(255, 150, 170), rgb(255, 196, 120), rgb(206, 160, 255), rgb(255, 128, 108) }
	local color = colors[id % #colors + 1]
	local _, oval, block, done = kit(parent, "Seashell", false)
	for step = -2, 2 do
		oval(
			Vector3.new(0.75, 0.3, 1.9),
			Vector3.new(step * 0.45, 1 - math.abs(step) * 0.14, 0.55),
			if step % 2 == 0 then color else color:Lerp(Color3.new(1, 1, 1), 0.35),
			CFrame.Angles(-1.05, 0, 0) * CFrame.Angles(0, step * 0.28, 0)
		)
		oval(Vector3.new(0.75, 0.3, 1.5), Vector3.new(step * 0.42, 0.25, -0.15), color, CFrame.Angles(0, step * 0.28, 0))
	end
	block(Vector3.new(0.9, 0.3, 0.4), Vector3.new(0, 0.3, 0.65), color)
	local pearl = oval(Vector3.new(0.85, 0.85, 0.85), Vector3.new(0, 0.7, -0.2), rgb(250, 250, 255))
	pearl.Material = Enum.Material.Neon
	sparkle(pearl, color)
	return done()
end

-- Un champignon trampoline : chapeau large et bas, posé sur le sol.
function EventModels.trampoline(parent: Instance, id: number): Model
	local colors = { rgb(232, 56, 50), rgb(246, 150, 46), rgb(40, 190, 196), rgb(240, 90, 170) }
	local color = colors[id % #colors + 1]
	local model, oval, _, done = kit(parent, "Trampoline", false)
	local cream = rgb(255, 238, 192)
	Shapes.pillar(model, 2.2, 1.2, CFrame.identity, cream)
	oval(Vector3.new(5.6, 1.7, 5.6), Vector3.new(0, 1.35, 0), color)
	oval(Vector3.new(4.6, 0.5, 4.6), Vector3.new(0, 0.95, 0), cream)
	oval(Vector3.new(1.5, 0.35, 1.5), Vector3.new(0, 2.1, 0), cream)
	for step = 1, 5 do
		local angle = step / 5 * 2 * math.pi
		oval(Vector3.new(0.8, 0.35, 0.8), Vector3.new(math.cos(angle) * 1.8, 1.88, math.sin(angle) * 1.8), cream)
	end
	return done()
end

-- Un cristal chantant : un prisme sur son socle, de la couleur de sa note. Voir `lightCrystal`.
EventModels.NoteColors = { rgb(255, 110, 190), rgb(90, 220, 255), rgb(255, 220, 90), rgb(170, 120, 255) }

function EventModels.songCrystal(parent: Instance, index: number): Model
	local color = EventModels.NoteColors[(index - 1) % #EventModels.NoteColors + 1]
	local model, oval, _, done = kit(parent, "SongCrystal", false)
	oval(Vector3.new(3.8, 0.7, 3.8), Vector3.new(0, 0.3, 0), rgb(84, 84, 126))
	local parts = {}
	for _, spec in {
		{ Vector3.new(0, 0.5, 0), 1.9, 5.4 },
		{ Vector3.new(1.3, 0.5, 0.5), 1, 2.6 },
		{ Vector3.new(-1.2, 0.5, -0.6), 0.9, 2.2 },
	} do
		local foot = CFrame.new(spec[1] :: Vector3) * CFrame.Angles(0, index + (spec[3] :: number), 0)
		local body, tip = Shapes.crystal(model, foot, spec[2] :: number, spec[3] :: number, color)
		body.Name = "Prism"
		tip.Name = "Prism"
		table.insert(parts, body)
		table.insert(parts, tip)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 14
	light.Brightness = 0
	light.Parent = parts[1]
	for _, part in parts do
		part.Material = Enum.Material.Glass
		part.Transparency = 0.25
	end
	return done()
end

-- Allume un cristal chantant : `amount` de 0 (éteint) à 1 (en pleine lumière).
function EventModels.lightCrystal(model: Model, amount: number)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Prism" then
			part.Material = if amount > 0.05 then Enum.Material.Neon else Enum.Material.Glass
			part.Transparency = 0.25 * (1 - amount)
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = amount * 4
			end
		end
	end
end

-- Un anneau de la course : un cerceau doré debout, qui flotte au-dessus d'un petit nuage, et un
-- rayon de lumière pour le repérer de loin. Le cerceau est dans le plan X/Y : on le traverse par Z.
-- Voir `lightRing`.
EventModels.RingHeight = 4.6 -- le centre du cerceau, au-dessus du sol
EventModels.RingRadius = 3.4

function EventModels.ring(parent: Instance): Model
	local model, oval, _, done = kit(parent, "Ring", false)
	local cloud = rgb(255, 244, 236)
	oval(Vector3.new(3.4, 0.9, 2.8), Vector3.new(0, 0.7, 0), cloud)
	oval(Vector3.new(2.2, 0.9, 2), Vector3.new(1.2, 1.1, 0.3), cloud)
	local count = 16
	local radius = EventModels.RingRadius
	for step = 1, count do
		local angle = step / count * 2 * math.pi
		local part = Shapes.block(
			model,
			Vector3.new(radius * 2 * math.pi / count * 1.12, 0.8, 0.8),
			CFrame.new(math.cos(angle) * radius, EventModels.RingHeight + math.sin(angle) * radius, 0)
				* CFrame.Angles(0, 0, angle + math.pi / 2),
			if step % 2 == 0 then GOLD else rgb(255, 150, 70)
		)
		part.Name = "Hoop"
	end
	local beam = Shapes.pillar(model, 1, 26, CFrame.new(0, 0, 0), GOLD)
	beam.Name = "Beam"
	beam.Material = Enum.Material.Neon
	return done()
end

-- Allume un anneau : `amount` de 0 (tout pâle, c'est le suivant) à 1 (c'est à lui).
function EventModels.lightRing(model: Model, amount: number)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "Hoop" then
				part.Material = if amount > 0.5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				part.Transparency = 0.72 * (1 - amount)
			elseif part.Name == "Beam" then
				part.Transparency = if amount > 0.5 then 0.7 else 1
			end
		end
	end
end

-- L'étoile à attraper en l'air, centrée sur son pivot.
function EventModels.star(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Star", false)
	local core = oval(Vector3.new(1.4, 1.4, 0.8), Vector3.zero, GOLD)
	core.Material = Enum.Material.Neon
	for step = 0, 4 do
		local turn = CFrame.Angles(0, 0, step / 5 * 2 * math.pi)
		for _, part in {
			block(Vector3.new(0.7, 0.8, 0.45), turn:VectorToWorldSpace(Vector3.new(0, 0.8, 0)), GOLD, turn),
			block(Vector3.new(0.35, 0.7, 0.35), turn:VectorToWorldSpace(Vector3.new(0, 1.4, 0)), rgb(255, 240, 150), turn),
		} do
			part.Material = Enum.Material.Neon
		end
	end
	sparkle(core, rgb(255, 235, 140))
	return done()
end

-- La mer qui monte : une grosse boule d'eau autour de la planète, invisible à marée basse.
function EventModels.sea(parent: Instance, center: Vector3): Part
	local sea = Shapes.ball(parent, 1, center, rgb(40, 150, 220))
	sea.Transparency = 1
	return sea
end

-- Une feuille dorée, centrée sur son pivot.
function EventModels.leaf(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "GoldLeaf"
	for _, side in { -1, 1 } do
		local blade = Shapes.ellipsoid(
			model,
			Vector3.new(1.1, 0.18, 2.1),
			CFrame.new(side * 0.35, 0, 0) * CFrame.Angles(0, side * 0.35, side * 0.3),
			GOLD
		)
		blade.Material = Enum.Material.Neon
	end
	local stem = Shapes.block(model, Vector3.new(0.16, 0.16, 2.6), CFrame.new(0, 0, 0.2), rgb(190, 120, 30))
	sparkle(stem, rgb(255, 235, 140))
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return model
end

-- La couleur des cristaux d'une géode, selon son numéro.
function EventModels.geodeColor(id: number): Color3
	local colors = { rgb(170, 110, 255), rgb(90, 210, 255), rgb(255, 120, 190), rgb(120, 240, 150) }
	return colors[id % #colors + 1]
end

-- Une géode fermée : une grosse pierre ronde, avec une fente de la couleur de ses cristaux.
function EventModels.geode(parent: Instance, id: number): Model
	local model, oval, block, done = kit(parent, "Geode", false)
	local color = EventModels.geodeColor(id)
	local rock = oval(Vector3.new(3, 2.5, 3), Vector3.new(0, 1.1, 0), rgb(140, 112, 96))
	oval(Vector3.new(1.4, 1.1, 1.4), Vector3.new(0.9, 1.7, 0.5), rgb(118, 94, 84))
	oval(Vector3.new(1.2, 1, 1.2), Vector3.new(-0.9, 0.8, -0.8), rgb(160, 132, 112))
	for index = -2, 2 do
		local crack = block(
			Vector3.new(0.5, 0.14, 0.2),
			Vector3.new(index * 0.36, 2.32 - math.abs(index) * 0.1, (index % 2) * 0.3 - 0.15),
			color,
			CFrame.Angles(0, (index % 2) * 1.1 - 0.55, index * -0.2)
		)
		crack.Material = Enum.Material.Neon
	end
	for step = 1, 3 do
		local angle = step * 2.1
		local foot = CFrame.new(math.cos(angle) * 1.2, 0.2, math.sin(angle) * 1.2)
			* CFrame.Angles(math.sin(angle) * 0.5, 0, -math.cos(angle) * 0.5)
		local first, second = Shapes.crystal(model, foot, 0.45, 1.1, color)
		first.Material = Enum.Material.Neon
		second.Material = Enum.Material.Neon
	end
	sparkle(rock, color)
	return done()
end

-- La croix du trésor, au ras du sol.
function EventModels.cross(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Cross", false)
	oval(Vector3.new(4.2, 0.5, 4.2), Vector3.new(0, 0.05, 0), rgb(214, 164, 92))
	for _, side in { -1, 1 } do
		block(Vector3.new(0.6, 0.2, 3.4), Vector3.new(0, 0.35, 0), rgb(235, 60, 50), CFrame.Angles(0, side * math.pi / 4, 0))
	end
	return done()
end

-- Le coffre, qui sort du sable à mesure qu'on creuse.
function EventModels.chest(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Chest", false)
	block(Vector3.new(2.6, 1.4, 1.7), Vector3.new(0, 0.7, 0), rgb(150, 92, 48))
	block(Vector3.new(2.7, 0.6, 1.8), Vector3.new(0, 1.65, 0), rgb(176, 112, 56))
	for _, side in { -1, 1 } do
		block(Vector3.new(0.3, 2.1, 1.9), Vector3.new(side * 0.85, 1, 0), GOLD)
	end
	local lock = block(Vector3.new(0.55, 0.65, 0.2), Vector3.new(0, 1.35, -0.96), GOLD)
	oval(Vector3.new(0.18, 0.25, 0.1), Vector3.new(0, 1.35, -1.08), rgb(60, 40, 20))
	sparkle(lock, rgb(255, 235, 140))
	return done()
end

function EventModels.sword(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Sword"
	local function block(size: Vector3, position: Vector3, color: Color3): Part
		return Shapes.block(model, size, CFrame.new(position), color)
	end
	block(Vector3.new(0.35, 0.9, 0.35), Vector3.new(0, 0, 0), rgb(130, 82, 45))
	block(Vector3.new(1.5, 0.3, 0.5), Vector3.new(0, 0.55, 0), GOLD)
	block(Vector3.new(0.55, 3.2, 0.18), Vector3.new(0, 2.3, 0), rgb(215, 232, 245)).Material = Enum.Material.Metal
	block(Vector3.new(0.12, 3, 0.2), Vector3.new(0, 2.25, 0), rgb(120, 210, 255)).Material = Enum.Material.Neon
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return model
end

-- La flèche qui mène au trésor, à plat, tournée vers -Z.
function EventModels.arrow(parent: Instance, color: Color3): Model
	local _, _, block, done = kit(parent, "Arrow", false)
	local parts = { block(Vector3.new(0.7, 0.3, 2.6), Vector3.new(0, 0, 0.6), color) }
	for _, side in { -1, 1 } do
		table.insert(
			parts,
			block(Vector3.new(0.7, 0.3, 2.1), Vector3.new(side * 0.6, 0, -0.9), color, CFrame.Angles(0, side * -0.75, 0))
		)
	end
	for _, part in parts do
		part.Material = Enum.Material.Neon
	end
	return done()
end

function EventModels.pickaxe(parent: Instance): Model
	local _, _, block, done = kit(parent, "Pickaxe", false)
	block(Vector3.new(0.35, 3.4, 0.35), Vector3.new(0, 1.2, 0), rgb(130, 82, 45))
	block(Vector3.new(0.45, 0.6, 0.7), Vector3.new(0, 2.9, 0), rgb(120, 125, 140))
	for _, side in { -1, 1 } do
		local point = block(
			Vector3.new(0.35, 0.35, 1.3),
			Vector3.new(0, 2.7, side * 0.85),
			rgb(205, 215, 230),
			CFrame.Angles(side * 0.3, 0, 0)
		)
		point.Material = Enum.Material.Metal
	end
	return done()
end

function EventModels.shovel(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Shovel", false)
	block(Vector3.new(0.3, 3, 0.3), Vector3.new(0, 1, 0), rgb(130, 82, 45))
	block(Vector3.new(0.9, 0.3, 0.3), Vector3.new(0, -0.55, 0), rgb(200, 60, 50))
	block(Vector3.new(1.1, 1, 0.18), Vector3.new(0, 2.9, 0), rgb(190, 200, 215)).Material = Enum.Material.Metal
	oval(Vector3.new(1.1, 0.9, 0.18), Vector3.new(0, 3.4, 0), rgb(190, 200, 215)).Material = Enum.Material.Metal
	return done()
end

-- Le train jouet. Tout regarde vers -Z (l'avant) et pose ses roues sur le sol à l'origine.
EventModels.TrainColors = { rgb(232, 70, 70), rgb(80, 150, 235), rgb(250, 200, 60), rgb(100, 200, 120) }
EventModels.CarHeight = 3.4 -- où un jouet se pose, au-dessus du rail

-- Deux roues rouges à jante jaune de chaque côté.
local function wheels(oval: any, at: { number }, radius: number)
	for _, side in { -1, 1 } do
		for _, z in at do
			oval(Vector3.new(0.5, radius * 2, radius * 2), Vector3.new(side * 1.75, radius, z), rgb(52, 56, 70))
			oval(Vector3.new(0.55, radius * 1.1, radius * 1.1), Vector3.new(side * 1.78, radius, z), rgb(255, 208, 60))
		end
	end
end

-- La locomotive : chaudière ronde, cheminée qui fume, cabine à toit jaune.
function EventModels.locomotive(parent: Instance): Model
	local _, oval, block, done = kit(parent, "Locomotive", false)
	local red, blue, yellow = rgb(232, 70, 70), rgb(80, 150, 235), rgb(255, 208, 60)
	block(Vector3.new(3.6, 0.7, 6.2), Vector3.new(0, 1.15, 0), rgb(60, 64, 80))
	oval(Vector3.new(3, 2.7, 3.8), Vector3.new(0, 2.7, -1.2), red)
	block(Vector3.new(3.4, 2.7, 2.1), Vector3.new(0, 2.85, 1.9), blue)
	block(Vector3.new(3.9, 0.35, 2.6), Vector3.new(0, 4.35, 1.9), yellow)
	block(Vector3.new(1, 1.5, 1), Vector3.new(0, 4.5, -1.7), yellow)
	local stack = oval(Vector3.new(1.5, 0.6, 1.5), Vector3.new(0, 5.4, -1.7), rgb(60, 64, 80))
	local lamp = oval(Vector3.new(0.9, 0.9, 0.5), Vector3.new(0, 2.7, -3.2), rgb(255, 250, 200))
	lamp.Material = Enum.Material.Neon
	block(Vector3.new(0.5, 1.2, 0.3), Vector3.new(-0.9, 5.2, 1.9), rgb(255, 255, 255))
	wheels(oval, { -2.1, 0, 2.1 }, 0.85)
	local puffs = Instance.new("ParticleEmitter")
	puffs.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puffs.Color = ColorSequence.new(rgb(245, 245, 250))
	puffs.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	puffs.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	puffs.Lifetime = NumberRange.new(0.9, 1.4)
	puffs.Rate = 9
	puffs.Speed = NumberRange.new(2, 3)
	puffs.EmissionDirection = Enum.NormalId.Top
	puffs.Parent = stack
	return done()
end

-- Un wagon ouvert, d'une couleur de jouet selon son rang.
function EventModels.wagon(parent: Instance, index: number): Model
	local _, oval, block, done = kit(parent, "Wagon", false)
	local color = EventModels.TrainColors[index % #EventModels.TrainColors + 1]
	block(Vector3.new(3.6, 0.7, 5.4), Vector3.new(0, 1.15, 0), rgb(60, 64, 80))
	block(Vector3.new(3.4, 0.35, 5.2), Vector3.new(0, 1.7, 0), color)
	for _, side in { -1, 1 } do
		block(Vector3.new(0.35, 1.2, 5.2), Vector3.new(side * 1.5, 2.45, 0), color)
		block(Vector3.new(3.4, 1.2, 0.35), Vector3.new(0, 2.45, side * 2.4), color)
	end
	block(Vector3.new(0.5, 0.4, 2.6), Vector3.new(0, 1.2, -3.8), rgb(60, 64, 80)) -- l'attelage
	wheels(oval, { -1.6, 1.6 }, 0.85)
	return done()
end

-- Un jouet à prendre sur un wagon, centré sur son pivot : un cube, une balle ou un canard.
function EventModels.toy(parent: Instance, id: number): Model
	local _, oval, block, done = kit(parent, "Toy", false)
	local core: Part
	local kind = id % 3
	if kind == 0 then
		core = block(Vector3.new(1.5, 1.5, 1.5), Vector3.zero, rgb(240, 90, 80), CFrame.Angles(0, 0.5, 0))
		block(Vector3.new(1.55, 0.4, 1.55), Vector3.zero, rgb(255, 255, 255), CFrame.Angles(0, 0.5, 0))
	elseif kind == 1 then
		core = oval(Vector3.new(1.6, 1.6, 1.6), Vector3.zero, rgb(80, 150, 235))
		oval(Vector3.new(1.65, 0.4, 1.65), Vector3.zero, rgb(255, 255, 255))
	else
		core = oval(Vector3.new(1.7, 1.3, 1.4), Vector3.new(0, -0.15, 0), rgb(255, 214, 60))
		oval(Vector3.new(1, 1, 1), Vector3.new(0, 0.7, -0.5), rgb(255, 214, 60))
		block(Vector3.new(0.5, 0.2, 0.5), Vector3.new(0, 0.6, -1.1), rgb(255, 140, 40))
	end
	sparkle(core, rgb(255, 235, 140))
	return done()
end

-- Un morceau de rail (deux barres et une traverse), long de `EventModels.RailLength`.
EventModels.RailLength = 2.9
function EventModels.rail(parent: Instance): Model
	local _, _, block, done = kit(parent, "Rail", false)
	block(Vector3.new(3.4, 0.2, 0.9), Vector3.new(0, 0.1, 0), rgb(150, 100, 60))
	for _, side in { -1, 1 } do
		block(Vector3.new(0.3, 0.35, EventModels.RailLength), Vector3.new(side * 1.2, 0.3, 0), rgb(190, 196, 210))
	end
	return done()
end

return EventModels
