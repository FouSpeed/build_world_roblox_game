--!strict
-- L'île commune, construite avec des pièces Roblox simples : sol, barrière invisible,
-- étal du marchand, un portail par planète et un peu de décor. Les panneaux écrits sont
-- ajoutés par chaque client, dans sa langue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared.Config.WorldConfig)

local island = WorldConfig.Island

local GRASS = Color3.fromRGB(122, 196, 78)
local SOIL = Color3.fromRGB(150, 103, 66)
local STONE = Color3.fromRGB(128, 120, 128)
local PATH = Color3.fromRGB(232, 206, 150)
local WOOD = Color3.fromRGB(150, 98, 55)

local function part(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local created = Instance.new("Part")
	created.Anchored = true
	created.Size = size
	if shape then
		created.Shape = shape
	end
	created.CFrame = cframe
	created.Color = color
	created.Material = Enum.Material.SmoothPlastic
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

-- Disque horizontal dont le dessus est à la hauteur `top`.
local function disc(parent: Instance, center: Vector3, radius: number, thickness: number, top: number, color: Color3)
	return part(
		parent,
		Vector3.new(thickness, radius * 2, radius * 2),
		CFrame.new(center.X, top - thickness / 2, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		Enum.PartType.Cylinder
	)
end

local function decoration(created: Part)
	created.CanCollide = false
	created.CanTouch = false
	created.CastShadow = false
end

local function buildGround(parent: Instance)
	local radius, thickness = island.Radius, island.Thickness
	disc(parent, Vector3.zero, radius, 2, 0, GRASS).Name = "Ground"
	disc(parent, Vector3.zero, radius - 1, thickness, -2, SOIL)
	disc(parent, Vector3.zero, radius * 0.7, thickness, -2 - thickness, STONE)
	disc(parent, Vector3.zero, radius * 0.4, thickness, -2 - thickness * 2, STONE)
	decoration(disc(parent, island.MerchantPosition, 13, 0.2, 0.1, PATH))
	decoration(disc(parent, island.SpawnPosition, 7, 0.2, 0.08, PATH))

	-- Barrière invisible pour ne pas tomber dans le vide.
	local segments = 40
	local width = 2 * math.pi * radius / segments + 1
	for index = 1, segments do
		local angle = index / segments * math.pi * 2
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local position = direction * (radius - 1) + Vector3.yAxis * island.WallHeight / 2
		local wall = part(
			parent,
			Vector3.new(width, island.WallHeight, 1),
			CFrame.lookAt(position, position + direction),
			GRASS
		)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanQuery = false
	end
end

local function buildMerchant(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Merchant"
	model.Parent = parent
	local base = CFrame.new(island.MerchantPosition)

	part(model, Vector3.new(12, 3, 2), base * CFrame.new(0, 1.5, 1.5), WOOD).Name = "Counter"
	for _, x in { -6, 6 } do
		for _, z in { -4, 2 } do
			part(model, Vector3.new(0.8, 9, 0.8), base * CFrame.new(x, 4.5, z), WOOD)
		end
	end
	for stripe = 0, 6 do
		local color = if stripe % 2 == 0 then Color3.fromRGB(235, 70, 70) else Color3.fromRGB(250, 244, 232)
		decoration(part(model, Vector3.new(2, 0.6, 8.4), base * CFrame.new(-6 + stripe * 2, 9.2, -1), color))
	end
	-- Le marchand
	part(model, Vector3.new(2.4, 3, 1.4), base * CFrame.new(0, 3, -1.5), Color3.fromRGB(72, 120, 220))
	part(model, Vector3.new(1.8, 1.8, 1.8), base * CFrame.new(0, 5.4, -1.5), Color3.fromRGB(255, 207, 160))
	part(model, Vector3.new(2.6, 0.4, 2.6), base * CFrame.new(0, 6.5, -1.5), Color3.fromRGB(240, 190, 40))
	part(model, Vector3.new(1.5, 1, 1.5), base * CFrame.new(0, 7.1, -1.5), Color3.fromRGB(240, 190, 40))
	for _, x in { -0.4, 0.4 } do
		decoration(part(model, Vector3.new(0.25, 0.35, 0.1), base * CFrame.new(x, 5.6, -0.58), Color3.new()))
	end
	-- Sur le comptoir : des œufs à gauche et des sacs de graines à droite.
	local eggs = { Color3.fromRGB(250, 245, 230), Color3.fromRGB(255, 200, 60), Color3.fromRGB(130, 225, 245) }
	for index, color in eggs do
		local position = base * CFrame.new(-5.4 + index * 1.3, 3.75, 1.5)
		local egg = part(model, Vector3.new(1.1, 1.5, 1.1), position, color)
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = egg
		decoration(egg)
	end
	for _, x in { 2.2, 3.8 } do
		decoration(part(model, Vector3.new(1.1, 1.2, 0.9), base * CFrame.new(x, 3.6, 1.5), Color3.fromRGB(196, 158, 104)))
		decoration(part(model, Vector3.one * 0.6, base * CFrame.new(x, 4.4, 1.5), Color3.fromRGB(96, 190, 80), Enum.PartType.Ball))
	end

	local anchor = part(model, Vector3.one, base * CFrame.new(0, 11.5, 0), PATH)
	anchor.Name = "Sign"
	anchor.Transparency = 1
	decoration(anchor)
end

local function buildPortal(parent: Instance, slot: number)
	local model = Instance.new("Model")
	model.Name = `Portal{slot}`
	model:SetAttribute("Slot", slot)
	local base = WorldConfig.portalCFrame(slot)
	local frame = Color3.fromRGB(180, 150, 240)

	for _, x in { -4, 4 } do
		part(model, Vector3.new(1.4, 9, 1.4), base * CFrame.new(x, 4.5, 0), frame)
	end
	part(model, Vector3.new(10.4, 1.4, 1.6), base * CFrame.new(0, 9.4, 0), frame)

	local veil = part(model, Vector3.new(6.6, 8, 0.3), base * CFrame.new(0, 4.2, 0), Color3.fromRGB(110, 90, 200))
	veil.Name = "Veil"
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.55
	decoration(veil)

	local anchor = part(model, Vector3.one, base * CFrame.new(0, 11.6, 0), frame)
	anchor.Name = "Sign"
	anchor.Transparency = 1
	decoration(anchor)
	model.Parent = parent
end

local function buildDecor(parent: Instance)
	local random = Random.new(12)
	for index = 1, 16 do
		-- Entre les portails, près du bord.
		local angle = (index - 0.5) / 16 * math.pi * 2 + math.pi / 8
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local position = direction * random:NextNumber(68, 74)
		if index % 2 == 0 then
			part(parent, Vector3.new(1.4, 5, 1.4), CFrame.new(position + Vector3.yAxis * 2.5), WOOD)
			decoration(part(
				parent,
				Vector3.one * random:NextNumber(5, 7),
				CFrame.new(position + Vector3.yAxis * 6.5),
				Color3.fromRGB(58, 160, 70),
				Enum.PartType.Ball
			))
		else
			part(
				parent,
				Vector3.new(random:NextNumber(2, 4), random:NextNumber(1.5, 3), random:NextNumber(2, 4)),
				CFrame.new(position + Vector3.yAxis) * CFrame.Angles(0, random:NextNumber(0, 6), 0.2),
				STONE
			)
		end
	end
end

local IslandBuilder = {}

function IslandBuilder.build()
	local model = Instance.new("Model")
	model.Name = "Island"
	buildGround(model)
	buildMerchant(model)
	for slot = 1, WorldConfig.SlotCount do
		buildPortal(model, slot)
	end
	buildDecor(model)

	-- Les personnages apparaissent ici, puis le client les emmène sur leur planète.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "IslandSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(island.SpawnPosition + Vector3.yAxis * 0.5)
	spawn.Parent = model

	model.Parent = workspace
end

return IslandBuilder
