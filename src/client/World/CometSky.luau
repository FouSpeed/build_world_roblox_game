--!strict
-- Le décor de la pluie de comètes : nuit violette et aurore boréale dès l'annonce, puis étoiles
-- filantes et lueurs flottantes pendant la pluie. Tout est local et suit le joueur, pour être vu
-- aussi depuis les planètes (`up` = le haut du joueur).

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local FADE_IN, FADE_OUT = 8, 3 -- secondes pour installer puis retirer le décor
local AMBIENT = Color3.fromRGB(198, 170, 232)
-- Le ciel noir ne se teinte pas : on l'éclaircit un peu, puis on colore le tout en violet.
local LIFT = 0.12
local TINT = Color3.fromRGB(225, 192, 255)

-- L'aurore : des rideaux de rayons verticaux, loin dans le ciel.
local CURTAINS, RAYS = 3, 16
local DISTANCE = 420
local STEP = 0.05 -- radians entre deux rayons
local AURORA = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 255, 210)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(165, 90, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 100, 210)),
})

local STAR_EVERY = 0.35 -- secondes entre deux étoiles filantes
local STAR_COLORS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 200, 250), Color3.fromRGB(255, 225, 140) }

export type CometSky = {
	set: (self: CometSky, phase: string) -> (), -- "idle", "warning" ou "shower"
	update: (self: CometSky, dt: number, focus: Vector3, up: Vector3) -> (),
}

type Ray3 = { bottom: Attachment, top: Attachment, beam: Beam, angle: number, wave: number }

local CometSky = {}

local function ghost(parent: Instance, size: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

function CometSky.new(parent: Instance): CometSky
	local phase = "idle"
	local strength = 0 -- 0 : décor normal ; 1 : tout installé
	local clock, nextStar = 0, 0
	local basis = CFrame.identity -- le repère du ciel, qui tourne avec le haut du joueur
	local random = Random.new()

	-- Créés au début d'une annonce, détruits quand le décor est revenu à la normale.
	local folder: Folder? = nil
	local rays: { Ray3 } = {}
	local anchor: Part, dust: Part, emitter: ParticleEmitter
	local lift: ColorCorrectionEffect, tint: ColorCorrectionEffect
	local ambient, outdoor = Lighting.Ambient, Lighting.OutdoorAmbient

	local function build()
		local made = Instance.new("Folder")
		made.Name = "CometSky"
		made.Parent = parent
		folder = made
		ambient, outdoor = Lighting.Ambient, Lighting.OutdoorAmbient

		lift = Instance.new("ColorCorrectionEffect")
		lift.Parent = Lighting
		tint = Instance.new("ColorCorrectionEffect")
		tint.Parent = Lighting

		anchor = ghost(made, Vector3.one)
		for curtain = 1, CURTAINS do
			for index = 1, RAYS do
				local bottom, top = Instance.new("Attachment"), Instance.new("Attachment")
				bottom.Parent, top.Parent = anchor, anchor
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = bottom, top
				beam.Color = AURORA
				beam.Width0, beam.Width1 = DISTANCE * STEP * 2, DISTANCE * STEP * 2
				beam.FaceCamera = true
				beam.LightEmission, beam.LightInfluence = 1, 0
				beam.Transparency = NumberSequence.new(1)
				beam.Parent = anchor
				table.insert(rays, {
					bottom = bottom,
					top = top,
					beam = beam,
					angle = curtain * 2 * math.pi / CURTAINS + (index - RAYS / 2) * STEP,
					wave = index * 0.55 + curtain * 2,
				})
			end
		end

		dust = ghost(made, Vector3.new(70, 30, 70))
		emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 190, 250), Color3.fromRGB(150, 220, 255))
		emitter.LightEmission, emitter.LightInfluence = 1, 0
		emitter.Rate = 18
		emitter.Lifetime = NumberRange.new(3, 5)
		emitter.Speed = NumberRange.new(0.3, 1.2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.7),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Enabled = false
		emitter.Parent = dust
	end

	local function remove()
		if folder then
			folder:Destroy()
			folder = nil
			table.clear(rays)
			lift:Destroy()
			tint:Destroy()
			Lighting.Ambient, Lighting.OutdoorAmbient = ambient, outdoor
		end
	end

	local function paint()
		Lighting.Ambient = ambient:Lerp(AMBIENT, strength)
		Lighting.OutdoorAmbient = outdoor:Lerp(AMBIENT, strength)
		lift.Brightness = LIFT * strength
		tint.TintColor = Color3.new(1, 1, 1):Lerp(TINT, strength)
		tint.Saturation = 0.2 * strength
		local see = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 1 - 0.4 * strength),
			NumberSequenceKeypoint.new(1, 1),
		})
		for _, ray in rays do
			ray.beam.Transparency = see
		end
	end

	-- Une étoile filante, loin : elle traverse un bout de ciel puis disparaît.
	local function star(into: Instance, focus: Vector3)
		local turn = CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
		local tilt = CFrame.Angles(math.rad(random:NextNumber(-14, 16)), 0, 0)
		local at = basis * turn * tilt
		local start = focus + at.LookVector * 340
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local goal = start + at.RightVector * side * 130 - at.UpVector * 60

		local head = ghost(into, Vector3.one * 4.5)
		head.Shape = Enum.PartType.Ball
		head.Material = Enum.Material.Neon
		head.Color = STAR_COLORS[random:NextInteger(1, #STAR_COLORS)]
		head.Transparency = 0
		head.Position = start
		local high, low = Instance.new("Attachment"), Instance.new("Attachment")
		high.Position, low.Position = Vector3.new(0, 2.2, 0), Vector3.new(0, -2.2, 0)
		high.Parent, low.Parent = head, head
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = high, low
		trail.Color = ColorSequence.new(head.Color)
		trail.Transparency = NumberSequence.new(0, 1)
		trail.Lifetime = 0.6
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.FaceCamera = true
		trail.Parent = head

		local fly = TweenService:Create(head, TweenInfo.new(0.9, Enum.EasingStyle.Linear), { Position = goal })
		fly.Completed:Once(function()
			head:Destroy()
		end)
		fly:Play()
	end

	local sky: CometSky
	sky = {
		set = function(_, newPhase: string)
			phase = newPhase
		end,

		update = function(_, dt: number, focus: Vector3, up: Vector3)
			local goal = if phase == "idle" then 0 else 1
			if not folder then
				if goal == 0 then
					return
				end
				build()
				basis = CFrame.identity
			end
			local made = folder :: Folder
			clock += dt

			if strength ~= goal then
				local step = dt / (if goal == 1 then FADE_IN else FADE_OUT)
				strength = if goal == 1 then math.min(1, strength + step) else math.max(0, strength - step)
				paint()
				if strength == 0 then
					remove()
					return
				end
			end

			local axis = basis.UpVector:Cross(up)
			if axis.Magnitude > 1e-4 then
				basis = CFrame.fromAxisAngle(axis.Unit, math.asin(math.min(1, axis.Magnitude))) * basis
			end

			anchor.CFrame = basis + focus
			for _, ray in rays do
				local angle = ray.angle + math.sin(clock * 0.3 + ray.wave * 0.4) * 0.03
				local flat = Vector3.new(math.sin(angle), 0, math.cos(angle)) * DISTANCE
				-- Bas dans le ciel : la caméra regarde vers le sol, et sur une planète l'horizon descend.
				local low = -45 + math.sin(clock * 0.8 + ray.wave) * 22
				local high = low + 140 + math.sin(clock * 0.6 - ray.wave * 1.7) * 45
				ray.bottom.Position = flat + Vector3.yAxis * low
				ray.top.Position = flat + Vector3.yAxis * high
			end

			dust.CFrame = basis + focus + up * 8
			emitter.Enabled = phase == "shower"
			if phase == "shower" and clock >= nextStar then
				nextStar = clock + STAR_EVERY
				star(made, focus)
			end
		end,
	}
	return sky
end

return CometSky
