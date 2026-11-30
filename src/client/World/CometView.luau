--!strict
-- Les comètes de la pluie, sur l'île : chacun ne voit que les siennes. Une boule de feu tombe du
-- ciel avec sa traînée, puis devient une petite comète qui flotte au sol, à attraper.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local CreatureModels = require(script.Parent.CreatureModels)
local Shapes = require(script.Parent.Shapes)

local SCALE = 2.2 -- plus grosses que sur une planète : l'île est vue de plus loin
local PICK_RADIUS = 3.5
local COLORS = {
	golden = Color3.fromRGB(255, 200, 40),
	rainbow = Color3.fromRGB(255, 120, 230),
}

type Shown = {
	built: CreatureModels.Built?, -- nil tant qu'elle tombe
	variant: string,
	position: Vector3,
	phase: number,
}

export type CometView = {
	add: (self: CometView, id: number, variant: string, position: Vector3, fall: number) -> (),
	-- `toward` : vers qui elle s'envole ; `value` : pièces montrées au-dessus.
	remove: (self: CometView, id: number, toward: Vector3?, value: number?) -> (),
	clear: (self: CometView) -> (),
	update: (self: CometView, dt: number) -> (),
	pick: (self: CometView, ray: Ray) -> number?,
	nearest: (self: CometView, from: Vector3) -> Vector3?,
	count: (self: CometView) -> number,
}

local CometView = {}

function CometView.new(parent: Instance): CometView
	local shown: { [number]: Shown } = {}
	local clock = 0

	local function color(variant: string): Color3
		return COLORS[variant] or COLORS.golden
	end

	-- La boule de feu qui tombe en `fall` secondes, puis `landed()`.
	local function meteor(variant: string, position: Vector3, fall: number, landed: () -> ())
		if fall <= 0.05 then
			landed()
			return
		end
		local start = position + Vector3.new(25, 140, 15)
		local ball = Shapes.ball(parent, 2.4, start, color(variant))
		ball.Material = Enum.Material.Neon
		local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
		tail.Position, head.Position = Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)
		tail.Parent, head.Parent = ball, ball
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = tail, head
		trail.Color = ColorSequence.new(color(variant), Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0, 1)
		trail.Lifetime = 0.5
		trail.LightEmission = 1
		trail.Parent = ball
		local tween = TweenService:Create(ball, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = position + Vector3.yAxis,
		})
		tween.Completed:Once(function()
			ball:Destroy()
			landed()
		end)
		tween:Play()
	end

	-- Un éclat d'étincelles là où elle touche le sol.
	local function burst(position: Vector3, variant: string)
		local anchor = Shapes.block(parent, Vector3.one * 0.2, CFrame.new(position + Vector3.yAxis), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(color(variant))
		emitter.LightEmission = 1
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(8, 16)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.8, 0)
		emitter.Parent = anchor
		emitter:Emit(30)
		task.delay(1.2, function()
			anchor:Destroy()
		end)
	end

	-- « +150 » qui monte et s'efface.
	local function showValue(at: Vector3, value: number, variant: string)
		local anchor = Shapes.block(parent, Vector3.one * 0.2, CFrame.new(at + Vector3.yAxis * 3), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		local label = Shapes.sign(anchor, `+{Locale.number(value)}`, 6, 80)
		label.TextColor3 = color(variant)
		local rise = TweenService:Create(anchor, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = anchor.CFrame * CFrame.new(0, 4, 0),
		})
		local fade = TweenService:Create(label, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		})
		rise.Completed:Once(function()
			anchor:Destroy()
		end)
		rise:Play()
		fade:Play()
	end

	local function pose(entry: Shown)
		local built = entry.built
		if not built then
			return
		end
		local bob = math.sin(clock * 2.5 + entry.phase) * 0.4
		local pivot = CFrame.new(entry.position + Vector3.yAxis * (built.height * SCALE + 1.5 + bob))
			* CFrame.Angles(0, clock * 1.2 + entry.phase, 0)
		built.model:PivotTo(pivot)
		if entry.variant == "rainbow" then
			local hue = Color3.fromHSV((clock * 0.4 + entry.phase) % 1, 0.75, 1)
			for _, part in built.painted do
				part.Color = hue
			end
		end
	end

	local view: CometView
	view = {
		add = function(_, id: number, variant: string, position: Vector3, fall: number)
			if shown[id] then
				return
			end
			local entry: Shown = { built = nil, variant = variant, position = position, phase = (id * 1.37) % (2 * math.pi) }
			shown[id] = entry
			meteor(variant, position, fall, function()
				if shown[id] ~= entry then
					return -- déjà attrapée ou effacée pendant la chute
				end
				local built = CreatureModels.build("comet", variant, id)
				built.model:ScaleTo(SCALE)
				built.model.Parent = parent
				entry.built = built
				pose(entry)
				burst(position, variant)
			end)
		end,

		remove = function(_, id: number, toward: Vector3?, value: number?)
			local entry = shown[id]
			shown[id] = nil
			if not entry then
				return
			end
			if value and value > 0 then
				showValue(entry.position, value, entry.variant)
			end
			local built = entry.built
			if not built then
				return
			end
			local model = built.model
			local at = model:GetPivot()
			local goal = if toward then CFrame.new(toward) else at * CFrame.new(0, 6, 0)
			local handle = Instance.new("CFrameValue")
			handle.Value = at
			handle.Changed:Connect(function(cframe: CFrame)
				model:PivotTo(cframe)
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

		clear = function(_)
			for _, entry in shown do
				if entry.built then
					entry.built.model:Destroy()
				end
			end
			table.clear(shown)
		end,

		update = function(_, dt: number)
			clock += dt
			for _, entry in shown do
				pose(entry)
			end
		end,

		pick = function(_, ray: Ray): number?
			local direction = ray.Direction.Unit
			local best, bestDistance = nil :: number?, PICK_RADIUS
			for id, entry in shown do
				local built = entry.built
				if built then
					local offset = built.model:GetPivot().Position - ray.Origin
					local along = offset:Dot(direction)
					if along > 0 then
						local distance = (offset - direction * along).Magnitude
						if distance < bestDistance then
							best, bestDistance = id, distance
						end
					end
				end
			end
			return best
		end,

		nearest = function(_, from: Vector3): Vector3?
			local best, bestDistance = nil :: Vector3?, math.huge
			for _, entry in shown do
				local distance = (entry.position - from).Magnitude
				if entry.built and distance < bestDistance then
					best, bestDistance = entry.position, distance
				end
			end
			return best
		end,

		count = function(_): number
			local total = 0
			for _ in shown do
				total += 1
			end
			return total
		end,
	}
	return view
end

return CometView
