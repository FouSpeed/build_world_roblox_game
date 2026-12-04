--!strict
-- L'ouverture d'un œuf, façon dessin animé : il se balance trois fois de plus en plus fort, une
-- fissure fait peu à peu le tour de la coquille, puis il se casse en morceaux dans un éclat à la
-- couleur de la rareté. Environ 2 s avant l'éclat.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shapes = require(script.Parent.Shapes)

local EggBreak = {}

local RADIUS, HALF_HEIGHT = 1.7, 2.2 -- la taille de l'œuf (IslandBuilder)
local WOBBLES = 3
local WOBBLE_SECONDS = 0.6
local SEGMENTS = 12 -- la fissure en zigzag
local SHARDS = 16
local CRACK_COLOR = Color3.fromRGB(35, 30, 55)

-- Un point de la coquille, relatif au centre de l'œuf.
local function onShell(angle: number, y: number): Vector3
	local radius = RADIUS * math.sqrt(1 - (y / HALF_HEIGHT) ^ 2) + 0.03
	return Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
end

-- Appelle `step` à chaque image avec l'avancement, de 0 à 1.
local function animate(seconds: number, step: (progress: number) -> ())
	local elapsed = 0
	while elapsed < seconds do
		step(elapsed / seconds)
		elapsed += RunService.Heartbeat:Wait()
	end
	step(1)
end

-- Bloque le temps de l'animation ; `burst` est appelé à l'éclat. L'œuf est revenu à sa place au retour.
function EggBreak.play(
	model: Model,
	egg: BasePart,
	base: CFrame,
	color: Color3,
	sound: (key: string, speed: number) -> (),
	burst: () -> ()
)
	-- Les taches et la fissure suivent l'œuf.
	local followers: { [BasePart]: CFrame } = {}
	local spots: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child.Name == "EggSpot" and child:IsA("BasePart") then
			table.insert(spots, child)
			followers[child] = base:ToObjectSpace(child.CFrame)
		end
	end
	local home = table.clone(followers)

	local cracks: { BasePart } = {}
	for index = 1, SEGMENTS do
		local function corner(n: number): Vector3
			return onShell(n / SEGMENTS * math.pi * 2, if n % 2 == 0 then 0.3 else -0.3)
		end
		local a, b = corner(index - 1), corner(index)
		local offset = CFrame.lookAt((a + b) / 2, b)
		local crack = Shapes.block(model, Vector3.new(0.16, 0.16, (b - a).Magnitude + 0.1), base * offset, CRACK_COLOR)
		crack.Transparency = 1
		followers[crack] = offset
		cracks[index] = crack
	end

	local function place(cframe: CFrame)
		egg.CFrame = cframe
		for part, offset in followers do
			part.CFrame = cframe * offset
		end
	end
	local foot = CFrame.new(0, -HALF_HEIGHT, 0)

	for wobble = 1, WOBBLES do
		sound("knock", 0.9 + wobble * 0.12)
		local strength = 0.18 + wobble * 0.12
		animate(WOBBLE_SECONDS, function(progress)
			-- Gauche, droite, puis une courte pause ; il pivote sur sa pointe basse.
			local swing = math.min(progress / 0.75, 1)
			local angle = math.sin(swing * math.pi * 2) * strength
			place(base * foot * CFrame.Angles(0, 0, angle) * foot:Inverse())
		end)
		sound("crack", 0.9 + wobble * 0.15)
		-- Un tiers de la fissure de plus, réparti tout autour pour être vu de partout.
		for index, crack in cracks do
			if index % WOBBLES == wobble % WOBBLES then
				crack.Transparency = 0
			end
		end
		task.wait(0.08)
	end

	-- Cassé : les morceaux de coquille volent et retombent.
	egg.Transparency = 1
	for _, spot in spots do
		spot.Transparency = 1
	end
	for _, crack in cracks do
		crack:Destroy()
		followers[crack] = nil
	end

	local random = Random.new()
	local shards = {}
	for index = 1, SHARDS do
		local angle = index / SHARDS * math.pi * 2
		local start = base * onShell(angle, random:NextNumber(-1.5, 1.5))
		local size = Vector3.new(random:NextNumber(0.6, 1.1), random:NextNumber(0.6, 1.1), 0.18)
		local shard = Shapes.block(model, size, CFrame.lookAt(start, base.Position), egg.Color)
		local outward = (start - base.Position) * Vector3.new(1, 0, 1)
		table.insert(shards, {
			part = shard,
			start = shard.CFrame,
			velocity = outward.Unit * random:NextNumber(7, 12) + Vector3.yAxis * random:NextNumber(6, 16),
			spin = random:NextUnitVector() * random:NextNumber(6, 12),
		})
	end

	local flash = Shapes.ball(model, 2, base.Position, color)
	flash.Material = Enum.Material.Neon
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * 14,
		Transparency = 1,
	}):Play()
	burst()

	local seconds = 0.9
	animate(seconds, function(progress)
		local t = progress * seconds
		for _, shard in shards do
			local position = shard.start.Position + shard.velocity * t + Vector3.new(0, -20 * t * t, 0)
			shard.part.CFrame = CFrame.new(position)
				* CFrame.Angles(shard.spin.X * t, shard.spin.Y * t, shard.spin.Z * t)
				* shard.start.Rotation
			shard.part.Transparency = math.max(0, progress * 2 - 1)
		end
	end)

	flash:Destroy()
	for _, shard in shards do
		shard.part:Destroy()
	end
	egg.Transparency = 0
	egg.CFrame = base
	for spot, offset in home do
		spot.Transparency = 0
		spot.CFrame = base * offset
	end
end

return EggBreak
