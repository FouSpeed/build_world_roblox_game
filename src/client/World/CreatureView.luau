--!strict
-- Les créatures de la planète affichée : le serveur annonce chaque trajet, le client les fait
-- voler, sautiller ou marcher image par image. Une créature attrapée s'envole vers celui qui
-- l'a eue en montrant ce qu'elle rapporte (« +15 »).

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)
local Locale = require(Shared.Locale)

local CreatureModels = require(script.Parent.CreatureModels)
local Shapes = require(script.Parent.Shapes)

type Mover = {
	built: CreatureModels.Built,
	variant: string,
	species: string,
	size: number,
	from: Vector3,
	to: Vector3,
	duration: number,
	elapsed: number,
	heading: Vector3,
	phase: number,
	life: number?, -- secondes avant qu'elle s'enfuie (rares) ; nil : elle reste
	starter: boolean, -- la dorée garantie de la première partie
	warned: boolean, -- étincelles du départ déjà ajoutées
}

export type CreatureView = {
	set: (self: CreatureView, creatures: { any }) -> (),
	move: (
		self: CreatureView,
		id: number,
		variant: string,
		from: Vector3,
		to: Vector3,
		duration: number,
		life: number?,
		starter: boolean?,
		species: string?,
		size: number?
	) -> (),
	-- `toward` : où elle s'envole ; `value` : pièces gagnées, montrées au-dessus, avec le combo.
	-- `size` : sa taille, montrée en cm si elle est grosse.
	remove: (
		self: CreatureView,
		id: number,
		toward: Vector3?,
		value: number?,
		variant: string?,
		combo: number?,
		size: number?
	) -> (),
	-- Une rare s'envole dans un petit nuage, sans rien rapporter.
	flee: (self: CreatureView, id: number) -> (),
	update: (self: CreatureView, dt: number) -> (),
	-- Où est chaque créature maintenant (id → direction), dans `into` vidée d'abord (mode Auto).
	positions: (self: CreatureView, into: { [number]: Vector3 }) -> (),
	-- La direction de la créature la plus proche de `from` (flèche du tutoriel).
	nearest: (self: CreatureView, from: Vector3) -> Vector3?,
	-- La direction de la dorée garantie, si elle est là (flèche du tutoriel).
	starter: (self: CreatureView) -> Vector3?,
	-- La direction de la dorée ou arc-en-ciel la plus proche de `from`, s'il y en a une.
	rare: (self: CreatureView, from: Vector3) -> Vector3?,
	-- La créature que vise un rayon de la caméra (un appui à l'écran), s'il y en a une.
	pick: (self: CreatureView, ray: Ray) -> number?,
	clear: (self: CreatureView) -> (),
}

local PICK_RADIUS = 2.2 -- studs autour de la créature : facile à toucher au doigt
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

local CreatureView = {}

local VALUE_COLORS = {
	normal = Color3.fromRGB(255, 220, 70),
	golden = Color3.fromRGB(255, 190, 20),
	rainbow = Color3.fromRGB(255, 120, 230),
}
local COMBO_COLOR = Color3.fromRGB(255, 150, 40)

-- `frame` donne le repère au sol dans une direction (voir PlanetView) ; `kind` : la créature de
-- cette planète, pour celles dont la sorte n'est pas donnée.
function CreatureView.new(
	parent: Instance,
	frame: (up: Vector3, heading: Vector3?) -> CFrame,
	kind: string
): CreatureView
	local movers: { [number]: Mover } = {}
	local clock = 0

	local function pose(mover: Mover)
		local alpha = if mover.duration > 0 then math.min(1, mover.elapsed / mover.duration) else 1
		local up = mover.from:Lerp(mover.to, alpha).Unit
		local built = mover.built
		local lift = built.height
		if built.hops and alpha < 1 then
			lift += math.abs(math.sin(alpha * math.pi * 2)) * 1.6 -- deux bonds par trajet
		elseif built.height > 0 then
			lift += math.sin(clock * 2.4 + mover.phase) * 0.25 -- vol qui ondule
		end
		local pivot = frame(up, mover.heading) * CFrame.new(0, lift, 0)
		local life = mover.life
		if life and life < CreatureConfig.FleeWarning then
			-- Elle va partir : elle tremble de plus en plus fort.
			local strength = 1 - math.max(0, life) / CreatureConfig.FleeWarning
			local shake = math.sin(clock * 55 + mover.phase) * (0.1 + 0.25 * strength)
			pivot *= CFrame.new(shake, 0, 0) * CFrame.Angles(0, 0, shake * 0.6)
		end
		if mover.species == "cosmic" then
			pivot *= CFrame.Angles(0, 0, clock * 1.5 + mover.phase)
		end
		built.model:PivotTo(pivot)
		-- Ailes : elles battent autour du corps.
		local flap = math.sin(clock * 16 + mover.phase) * math.rad(35)
		for _, wing in built.wings do
			wing.part.CFrame = pivot * CFrame.Angles(0, 0, wing.side * flap) * wing.base
		end
		if mover.variant == "rainbow" then
			local color = Color3.fromHSV((clock * 0.4 + mover.phase) % 1, 0.75, 1)
			for _, part in built.painted do
				part.Color = color
			end
		end
	end

	-- Avant le départ, des étincelles bien plus nombreuses.
	local function warn(mover: Mover)
		mover.warned = true
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SPARKLE_TEXTURE
		emitter.Color = ColorSequence.new(VALUE_COLORS[mover.variant] or VALUE_COLORS.golden)
		emitter.LightEmission = 1
		emitter.Rate = 30
		emitter.Lifetime = NumberRange.new(0.4, 0.8)
		emitter.Speed = NumberRange.new(3, 6)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.5, 0)
		emitter.Parent = mover.built.hitbox
	end

	local function create(id: number, variant: string, at: Vector3, species: string, size: number): Mover
		local built = CreatureModels.build(species, variant, id, size)
		built.model.Parent = parent
		local mover: Mover = {
			built = built,
			variant = variant,
			species = species,
			size = size,
			from = at,
			to = at,
			duration = 0,
			elapsed = 0,
			heading = at:Cross(Vector3.xAxis),
			phase = (id * 1.37) % (2 * math.pi),
			life = nil,
			starter = false,
			warned = false,
		}
		movers[id] = mover
		return mover
	end

	local function start(mover: Mover, from: Vector3, to: Vector3, duration: number)
		mover.from = from
		mover.to = to
		mover.duration = duration
		mover.elapsed = 0
		local direction = to - from
		if direction.Magnitude > 1e-4 then
			mover.heading = direction
		end
		pose(mover)
	end

	-- « +15 » au-dessus de l'endroit, qui monte et s'efface ; dessus, le combo s'il y en a un.
	local function showValue(at: CFrame, value: number, variant: string, combo: number?, length: string?)
		local anchor = Shapes.block(parent, Vector3.one * 0.2, at * CFrame.new(0, 2.5, 0), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		local label = Shapes.sign(anchor, `+{Locale.number(value)}`, if variant == "normal" then 3 else 5, 80)
		label.TextColor3 = VALUE_COLORS[variant] or VALUE_COLORS.normal
		local fades = { label }
		local above = if combo and combo >= 2 then Locale.text("creature.combo", { n = combo }) else nil
		if length then
			above = if above then `{length} · {above}` else `📏 {length}`
		end
		if above then
			local comboLabel = Shapes.sign(anchor, above, 3.5, 80)
			comboLabel.TextColor3 = COMBO_COLOR
			local board = comboLabel.Parent :: BillboardGui
			board.StudsOffset = Vector3.new(0, 1.3, 0)
			table.insert(fades, comboLabel)
		end
		local rise = TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = anchor.CFrame * CFrame.new(0, 3, 0),
		})
		for _, text in fades do
			TweenService:Create(text, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				TextTransparency = 1,
			}):Play()
		end
		rise.Completed:Once(function()
			anchor:Destroy()
		end)
		rise:Play()
	end

	local view: CreatureView
	view = {
		set = function(_, creatures: { any })
			view:clear()
			for _, entry in creatures do
				view:move(
					entry.id,
					entry.variant,
					entry.from,
					entry.to,
					entry.duration,
					entry.life,
					entry.starter,
					entry.species,
					entry.size
				)
			end
		end,

		move = function(
			_,
			id: number,
			variant: string,
			from: Vector3,
			to: Vector3,
			duration: number,
			life: number?,
			starter: boolean?,
			species: string?,
			size: number?
		)
			local mover = movers[id] or create(id, variant, from, species or kind, size or 1)
			mover.life = life
			mover.starter = starter == true
			start(mover, from, to, duration)
		end,

		remove = function(
			_,
			id: number,
			toward: Vector3?,
			value: number?,
			variant: string?,
			combo: number?,
			size: number?
		)
			local mover = movers[id]
			movers[id] = nil
			if not mover then
				return
			end
			local model = mover.built.model
			local at = model:GetPivot()
			if value and value > 0 then
				local big = size and size >= CreatureConfig.Size.Notable
				showValue(at, value, variant or "normal", combo, if big then Locale.length(mover.species, size :: number) else nil)
			end
			-- Elle file vers celui qui l'a attrapée en rapetissant, puis disparaît.
			local goal = if toward then CFrame.new(toward) else at * CFrame.new(0, 3, 0)
			local handle = Instance.new("CFrameValue")
			handle.Value = at
			handle.Changed:Connect(function(value: CFrame)
				model:PivotTo(value)
			end)
			local tween = TweenService:Create(handle, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Value = goal,
			})
			tween.Completed:Once(function()
				handle:Destroy()
				model:Destroy()
			end)
			tween:Play()
		end,

		flee = function(_, id: number)
			local mover = movers[id]
			movers[id] = nil
			if not mover then
				return
			end
			local model = mover.built.model
			local at = model:GetPivot()
			-- Un petit nuage là où elle était.
			local puff = Shapes.block(parent, Vector3.one * 0.2, at, Color3.new(1, 1, 1))
			puff.Transparency = 1
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = SMOKE_TEXTURE
			smoke.Rate = 0
			smoke.Lifetime = NumberRange.new(0.5, 0.9)
			smoke.Speed = NumberRange.new(2, 5)
			smoke.SpreadAngle = Vector2.new(180, 180)
			smoke.Size = NumberSequence.new(1.2, 2.5)
			smoke.Transparency = NumberSequence.new(0.2, 1)
			smoke.Parent = puff
			smoke:Emit(14)
			task.delay(1.2, function()
				puff:Destroy()
			end)
			-- Elle file vers le ciel en rapetissant.
			local handle = Instance.new("CFrameValue")
			handle.Value = at
			handle.Changed:Connect(function(value: CFrame)
				model:PivotTo(value)
			end)
			local tween = TweenService:Create(handle, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Value = at * CFrame.new(0, 14, 0),
			})
			tween.Completed:Once(function()
				handle:Destroy()
				model:Destroy()
			end)
			tween:Play()
		end,

		update = function(_, dt: number)
			clock += dt
			for _, mover in movers do
				if mover.elapsed < mover.duration then
					mover.elapsed = math.min(mover.duration, mover.elapsed + dt)
				end
				local life = mover.life
				if life then
					mover.life = life - dt
					if not mover.warned and life - dt < CreatureConfig.FleeWarning then
						warn(mover)
					end
				end
				pose(mover)
			end
		end,

		positions = function(_, into: { [number]: Vector3 })
			table.clear(into)
			for id, mover in movers do
				local alpha = if mover.duration > 0 then math.min(1, mover.elapsed / mover.duration) else 1
				into[id] = mover.from:Lerp(mover.to, alpha).Unit
			end
		end,

		nearest = function(_, from: Vector3): Vector3?
			local best, bestDot = nil :: Vector3?, -2
			for _, mover in movers do
				local alpha = if mover.duration > 0 then math.min(1, mover.elapsed / mover.duration) else 1
				local up = mover.from:Lerp(mover.to, alpha).Unit
				if up:Dot(from) > bestDot then
					best, bestDot = up, up:Dot(from)
				end
			end
			return best
		end,

		starter = function(_): Vector3?
			for _, mover in movers do
				if mover.starter then
					local alpha = if mover.duration > 0 then math.min(1, mover.elapsed / mover.duration) else 1
					return mover.from:Lerp(mover.to, alpha).Unit
				end
			end
			return nil
		end,

		rare = function(_, from: Vector3): Vector3?
			local best, bestDot = nil :: Vector3?, -2
			for _, mover in movers do
				if mover.variant == "golden" or mover.variant == "rainbow" then
					local alpha = if mover.duration > 0 then math.min(1, mover.elapsed / mover.duration) else 1
					local up = mover.from:Lerp(mover.to, alpha).Unit
					if up:Dot(from) > bestDot then
						best, bestDot = up, up:Dot(from)
					end
				end
			end
			return best
		end,

		pick = function(_, ray: Ray): number?
			local direction = ray.Direction.Unit
			local best, bestDistance = nil :: number?, math.huge
			for id, mover in movers do
				local offset = mover.built.model:GetPivot().Position - ray.Origin
				local along = offset:Dot(direction)
				if along > 0 then
					local distance = (offset - direction * along).Magnitude
					local radius = PICK_RADIUS * math.max(1, mover.size)
					if distance < radius and distance < bestDistance then
						best, bestDistance = id, distance
					end
				end
			end
			return best
		end,

		clear = function(_)
			for _, mover in movers do
				mover.built.model:Destroy()
			end
			table.clear(movers)
		end,
	}
	return view
end

return CreatureView
