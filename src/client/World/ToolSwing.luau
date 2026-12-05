--!strict
-- L'outil tenu pendant un événement (épée, pioche, pelle, bâton) et le bras qui le manie. Les
-- articulations du personnage sont posées par-dessus son animation ; l'outil suit sa main. L'épée
-- et le bâton enchaînent trois coups : de droite à gauche, revers, puis de haut en bas.

local RunService = game:GetService("RunService")

local STAYS = 1.2 -- secondes : l'outil reste en main après le dernier coup
local STROKE = 0.3 -- secondes d'un coup
local WINDUP, STRIKE = 0.22, 0.62 -- fin de l'élan, puis fin de la frappe (parts du coup)
local RECOVER = 0.3 -- secondes pour revenir en garde
local COMBO = 0.8 -- au-delà, on repart du premier coup

-- Angles en radians. `lift` : bras levé vers l'avant ; `side` : bras vers la gauche (positif) ;
-- `elbow` : coude plié ; `twist` : buste tourné vers la gauche ; `lean` : buste penché en arrière ;
-- `blade` : lame dans le prolongement du bras.
type Pose = { lift: number, side: number, elbow: number, twist: number, lean: number, blade: number }

local function pose(lift: number, side: number, elbow: number, twist: number, lean: number, blade: number): Pose
	return { lift = lift, side = side, elbow = elbow, twist = twist, lean = lean, blade = blade }
end

local GUARD = pose(0.55, -0.1, 0.9, -0.1, 0, 0.1)
-- Chaque coup : son élan, puis où il finit.
local SLASH = { pose(1.6, -1.45, 0.55, -0.75, 0.05, 1.35), pose(1.3, 1.15, 0.1, 0.7, -0.15, 1.5) }
local BACKHAND = { pose(1.35, 1.2, 1, 0.65, 0.05, 1.3), pose(1.65, -1.3, 0.1, -0.7, -0.1, 1.5) }
local CHOP = { pose(2.95, -0.2, 0.9, -0.25, 0.28, 0.2), pose(0.6, 0.15, 0.05, 0.2, -0.42, 1) }
local COMBOS = { SLASH, BACKHAND, CHOP }

local TRAILS: { [string]: Color3 } = {
	sword = Color3.fromRGB(170, 230, 255),
	pickaxe = Color3.fromRGB(215, 225, 240),
	shovel = Color3.fromRGB(240, 214, 150),
	stick = Color3.fromRGB(255, 150, 190),
}

export type ToolSwing = {
	-- Un nouveau coup.
	swing: (self: ToolSwing) -> (),
	-- Chaque image : le personnage (nil : l'outil est rangé), la sorte d'outil et comment le bâtir.
	update: (
		self: ToolSwing,
		dt: number,
		root: BasePart?,
		kind: string,
		build: (Instance) -> Model
	) -> (),
}

local function mix(a: Pose, b: Pose, t: number): Pose
	local function between(x: number, y: number): number
		return x + (y - x) * t
	end
	return pose(
		between(a.lift, b.lift),
		between(a.side, b.side),
		between(a.elbow, b.elbow),
		between(a.twist, b.twist),
		between(a.lean, b.lean),
		between(a.blade, b.blade)
	)
end

-- La traînée de lumière au bout de l'outil, allumée pendant la frappe.
local function addTrail(model: Model, kind: string): Trail?
	local part = model:FindFirstChildWhichIsA("BasePart")
	if not part then
		return nil
	end
	local ends = {}
	for _, height in if kind == "sword" then { 1, 3.9 } else { 1.8, 3.3 } do
		local attachment = Instance.new("Attachment")
		attachment.CFrame = part.CFrame:ToObjectSpace(model:GetPivot() * CFrame.new(0, height, 0))
		attachment.Parent = part
		table.insert(ends, attachment)
	end
	local color = TRAILS[kind] or TRAILS.sword
	local trail = Instance.new("Trail")
	trail.Attachment0 = ends[1]
	trail.Attachment1 = ends[2]
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Lifetime = 0.14
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = part
	return trail
end

local ToolSwing = {}

function ToolSwing.new(parent: Instance): ToolSwing
	local clock = 0
	local swungAt = -10
	local combo = 0
	local stroke = SLASH
	local from = GUARD
	local current = GUARD
	local body: Model? = nil -- le personnage dont on tient le bras
	local model: Model? = nil
	local modelKind = ""
	local trail: Trail? = nil
	local toolKind = "sword"

	-- La pose du moment.
	local function now(): (Pose, boolean)
		local since = clock - swungAt
		local share = since / STROKE
		if share < WINDUP then
			local t = share / WINDUP
			return mix(from, stroke[1], 1 - (1 - t) ^ 2), false
		elseif share < STRIKE then
			local t = (share - WINDUP) / (STRIKE - WINDUP)
			return mix(stroke[1], stroke[2], t * t), true
		elseif share < 1 then
			return stroke[2], share < STRIKE + 0.15
		end
		return mix(stroke[2], GUARD, math.min(1, (since - STROKE) / RECOVER)), false
	end

	-- Pose une articulation par-dessus l'animation. `turn` est exprimé dans les axes du buste.
	local function bend(character: Model, name: string, turn: CFrame)
		local joint: any = character:FindFirstChild(name, true)
		if joint and joint:IsA("Motor6D") then
			local axes = joint.C0.Rotation
			joint.Transform = axes:Inverse() * turn * axes
		elseif joint and joint:IsA("AnimationConstraint") then
			local attachment = joint.Attachment0
			local axes = if attachment then attachment.CFrame.Rotation else CFrame.identity
			joint.Transform = axes:Inverse() * turn * axes
		end
	end

	local function release()
		local character = body
		if character then
			for _, name in { "RightShoulder", "Right Shoulder", "RightElbow", "Waist" } do
				bend(character, name, CFrame.identity)
			end
		end
		body = nil
		if model then
			model:Destroy()
			model = nil
			trail = nil
		end
	end

	-- Après l'animation, avant le calcul des positions : le bras.
	RunService.PreSimulation:Connect(function()
		local character = body
		if not character then
			return
		end
		local striking
		current, striking = now()
		local arm = CFrame.Angles(0, current.side, 0) * CFrame.Angles(current.lift, 0, 0)
		bend(character, "RightShoulder", arm)
		bend(character, "Right Shoulder", arm)
		bend(character, "RightElbow", CFrame.Angles(current.elbow, 0, 0))
		bend(character, "Waist", CFrame.Angles(0, current.twist, 0) * CFrame.Angles(current.lean, 0, 0))
		if trail then
			trail.Enabled = striking
		end
	end)

	-- Une fois les positions calculées : l'outil dans la main.
	RunService.PostSimulation:Connect(function()
		local character, tool = body, model
		if not (character and tool) then
			return
		end
		local hand = character:FindFirstChild("RightHand")
		local grip = CFrame.new(0, -0.15, 0)
		if not hand then
			hand = character:FindFirstChild("Right Arm")
			grip = CFrame.new(0, -1, 0)
		end
		if hand and hand:IsA("BasePart") then
			tool:PivotTo(hand.CFrame * grip * CFrame.Angles(-math.pi / 2 - current.blade, 0, 0))
		end
	end)

	return {
		swing = function(_)
			local since = clock - swungAt
			-- Pioche et pelle ne frappent que de haut en bas.
			if toolKind == "pickaxe" or toolKind == "shovel" then
				stroke = CHOP
			else
				combo = if since > COMBO then 1 else combo % #COMBOS + 1
				stroke = COMBOS[combo]
			end
			from = if since > STAYS then GUARD else current
			swungAt = clock
		end,

		update = function(_, dt: number, root: BasePart?, kind: string, build: (Instance) -> Model)
			clock += dt
			toolKind = kind
			local character = root and root.Parent
			if not (character and character:IsA("Model")) or clock - swungAt > STAYS then
				release()
				return
			end
			if body ~= character then
				release()
				body = character
			end
			if not model or modelKind ~= kind or not model.Parent then
				if model then
					model:Destroy()
				end
				local built = build(parent)
				model = built
				modelKind = kind
				trail = addTrail(built, kind)
			end
		end,
	}
end

return ToolSwing
