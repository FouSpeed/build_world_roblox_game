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

-- La Taupe géante.
local function mole(parent: Instance, gold: boolean): Model
	local model, oval, block, done = kit(parent, "Mole", gold)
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
		oval(Vector3.new(2.1, 1.3, 1.7), Vector3.new(side * 2.8, 2.1, -1.5), pink, CFrame.Angles(0, side * -0.4, side * 0.5))
		for claw = -1, 1 do
			block(
				Vector3.new(0.26, 0.26, 0.85),
				Vector3.new(side * 2.9 + claw * 0.5, 1.75 - claw * side * 0.25, -2.4),
				rgb(250, 240, 225),
				CFrame.Angles(-0.25, 0, 0)
			)
		end
	end
	-- Son casque de mineur et sa lampe.
	oval(Vector3.new(3.9, 1.9, 3.9), Vector3.new(0, 6.15, -0.1), rgb(255, 196, 40))
	block(Vector3.new(4.2, 0.3, 4.2), Vector3.new(0, 5.85, -0.1), rgb(235, 160, 25))
	local lamp = oval(Vector3.new(1, 1, 0.6), Vector3.new(0, 6.35, -2), rgb(255, 250, 200))
	if not gold then
		lamp.Material = Enum.Material.Neon
	end
	return done()
end

-- Le Golem de pierre : de gros rochers, de la mousse et des cristaux sur les épaules.
local function golem(parent: Instance, gold: boolean): Model
	local model, oval, block, done, paint = kit(parent, "Golem", gold)
	local stone, dark, moss = rgb(92, 98, 116), rgb(62, 66, 84), rgb(104, 160, 84)
	local function glow(part: BasePart)
		if not gold then
			part.Material = Enum.Material.Neon
		end
	end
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
	block(Vector3.new(2.8, 2.1, 2.4), Vector3.new(0, 6.2, -0.4), stone, CFrame.Angles(0.06, 0, 0))
	block(Vector3.new(3.1, 0.55, 0.7), Vector3.new(0, 6.85, -1.5), dark, CFrame.Angles(-0.15, 0, 0))
	oval(Vector3.new(2, 0.7, 1.8), Vector3.new(0.3, 7.35, -0.2), moss)
	-- Son cœur de lave et sa bouche.
	glow(block(Vector3.new(1.1, 1.1, 0.3), Vector3.new(0, 3.7, -1.72), rgb(255, 150, 40), CFrame.Angles(0, 0, math.pi / 4)))
	block(Vector3.new(1.4, 0.28, 0.2), Vector3.new(0, 5.5, -1.62), dark)
	for _, side in { -1, 1 } do
		glow(block(Vector3.new(0.6, 0.45, 0.2), Vector3.new(side * 0.65, 6.3, -1.62), rgb(255, 190, 60), CFrame.Angles(0, 0, side * 0.25)))
		block(Vector3.new(1.9, 1.7, 2), Vector3.new(side * 3, 4.8, 0), dark, CFrame.Angles(0, 0, side * -0.25))
		block(Vector3.new(1.2, 2.4, 1.3), Vector3.new(side * 3.45, 3.1, -0.4), stone, CFrame.Angles(-0.25, 0, side * 0.1))
		block(Vector3.new(2, 1.8, 2.1), Vector3.new(side * 3.55, 1.45, -1), dark, CFrame.Angles(0, side * 0.3, 0))
		oval(Vector3.new(1.5, 0.6, 1.5), Vector3.new(side * 3, 5.75, 0), moss)
		for index = -1, 1 do
			local color = paint(rgb(150, 110, 255):Lerp(rgb(110, 210, 255), (index + 1) / 2))
			local foot = CFrame.new(side * (2.8 + index * 0.45), 5.5, 0.7 - math.abs(index) * 0.3)
				* CFrame.Angles(0.25, 0, side * -0.3 - index * 0.3)
			local first, second = Shapes.crystal(model, foot, 0.5, 1.5 - math.abs(index) * 0.5, color)
			glow(first)
			glow(second)
		end
	end
	return done()
end

-- Le Scorpion géant : grosses pinces, pattes et dard recourbé au-dessus du dos.
local function scorpion(parent: Instance, gold: boolean): Model
	local _, oval, block, done = kit(parent, "Scorpion", gold)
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
		oval(Vector3.new(size, size, size), at, if index % 2 == 0 then dark else shell)
	end
	oval(Vector3.new(1.3, 1.3, 1.5), Vector3.new(0, 7, 0.2), claw)
	local sting = block(Vector3.new(0.35, 1.5, 0.35), Vector3.new(0, 6.2, -0.45), rgb(255, 220, 90), CFrame.Angles(0.6, 0, 0))
	if not gold then
		sting.Material = Enum.Material.Neon
	end
	for _, side in { -1, 1 } do
		oval(Vector3.new(0.8, 0.9, 0.5), Vector3.new(side * 0.6, 3, -2.6), rgb(255, 255, 255))
		oval(Vector3.new(0.4, 0.5, 0.25), Vector3.new(side * 0.55, 2.95, -2.87), rgb(30, 20, 30))
		block(Vector3.new(0.95, 0.24, 0.3), Vector3.new(side * 0.6, 3.55, -2.65), dark, CFrame.Angles(0, 0, side * 0.35))
		-- Le bras et sa pince ouverte.
		block(Vector3.new(0.8, 0.8, 2.4), Vector3.new(side * 2.2, 1.9, -2), dark, CFrame.Angles(0, side * -0.75, 0))
		oval(Vector3.new(2.2, 1.5, 2.2), Vector3.new(side * 3, 2.2, -3), claw)
		for _, jaw in { -1, 1 } do
			oval(
				Vector3.new(0.7, 0.8, 2),
				Vector3.new(side * 3 + jaw * 0.6, 2.2, -4.3),
				if jaw == 1 then shell else claw,
				CFrame.Angles(0, jaw * 0.28, 0)
			)
		end
		for leg = 0, 2 do
			local z = -0.6 + leg * 1.2
			block(Vector3.new(1.8, 0.42, 0.42), Vector3.new(side * 2.5, 2, z), dark, CFrame.Angles(0, 0, side * 0.35))
			block(Vector3.new(0.42, 2.1, 0.42), Vector3.new(side * 3.45, 1.25, z), shell, CFrame.Angles(0, 0, side * 0.3))
		end
	end
	return done()
end

-- Un boss par nom (voir EventConfig.Planets).
EventModels.Bosses = {
	mole = mole,
	golem = golem,
	scorpion = scorpion,
} :: { [string]: (Instance, boolean) -> Model }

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

return EventModels
