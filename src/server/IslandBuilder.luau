--!strict
-- L'île commune, construite avec des pièces Roblox simples : sol, barrière invisible,
-- étals des deux marchands, un portail par planète, celui de l'observatoire et un peu de
-- décor. Les panneaux écrits sont ajoutés par chaque client, dans sa langue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared.Config.WorldConfig)

local Build = require(script.Parent.Build)

local island = WorldConfig.Island

local GRASS = Color3.fromRGB(122, 196, 78)
local SOIL = Color3.fromRGB(150, 103, 66)
local STONE = Color3.fromRGB(128, 120, 128)
local PATH = Color3.fromRGB(232, 206, 150)
local WOOD = Color3.fromRGB(150, 98, 55)

local part, disc, decoration = Build.part, Build.disc, Build.decoration

local function buildGround(parent: Instance)
	local radius, thickness = island.Radius, island.Thickness
	disc(parent, Vector3.zero, radius, 2, 0, GRASS).Name = "Ground"
	disc(parent, Vector3.zero, radius - 1, thickness, -2, SOIL)
	disc(parent, Vector3.zero, radius * 0.7, thickness, -2 - thickness, STONE)
	disc(parent, Vector3.zero, radius * 0.4, thickness, -2 - thickness * 2, STONE)
	decoration(disc(parent, island.MerchantPosition, 13, 0.2, 0.1, PATH))
	decoration(disc(parent, island.PlanetMerchantPosition, 10, 0.2, 0.09, PATH))
	decoration(disc(parent, island.AltarPosition, 9, 0.2, 0.09, PATH))
	decoration(disc(parent, island.SpawnPosition, 7, 0.2, 0.08, PATH))
	decoration(disc(parent, island.ObservatoryPortal, 7, 0.2, 0.07, PATH))

	Build.barrier(parent, Vector3.zero, radius, island.WallHeight)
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

-- Le marchand des planètes : un petit astronaute derrière un stand violet et bleu nuit, avec
-- des planètes miniatures sur le comptoir. Le devant est tourné vers le centre de l'île.
local function buildPlanetMerchant(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "PlanetMerchant"
	model.Parent = parent
	local position = island.PlanetMerchantPosition
	local base = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local NIGHT = Color3.fromRGB(42, 46, 100)
	local PURPLE = Color3.fromRGB(128, 86, 205)
	local GOLD = Color3.fromRGB(255, 215, 80)
	local SUIT = Color3.fromRGB(238, 240, 248)

	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local function ball(diameter: number, cframe: CFrame, color: Color3): Part
		local created = part(model, Vector3.one * diameter, cframe, color, Enum.PartType.Ball)
		decoration(created)
		return created
	end

	-- Le stand
	part(model, Vector3.new(11, 3, 2), at(0, 1.5, -1.5), NIGHT).Name = "Counter"
	decoration(part(model, Vector3.new(11.4, 0.35, 2.4), at(0, 3.1, -1.5), PURPLE))
	for _, x in { -5.5, 5.5 } do
		for _, z in { -2, 4 } do
			part(model, Vector3.new(0.8, 9, 0.8), at(x, 4.5, z), PURPLE)
		end
	end
	decoration(part(model, Vector3.new(12.6, 0.8, 8), at(0, 9.3, 1), NIGHT))
	decoration(part(model, Vector3.new(13.2, 0.3, 8.6), at(0, 8.8, 1), PURPLE))
	for index, x in { -4.2, -1.4, 1.4, 4.2 } do
		local star = part(
			model,
			Vector3.new(0.7, 0.7, 0.2),
			at(x, if index % 2 == 0 then 9.45 else 9.2, -3.05) * CFrame.Angles(0, 0, math.pi / 4),
			GOLD
		)
		star.Material = Enum.Material.Neon
		decoration(star)
	end

	-- L'astronaute
	part(model, Vector3.new(2.4, 3, 1.4), at(0, 2.8, 1.2), SUIT)
	decoration(part(model, Vector3.new(1.8, 2.2, 0.8), at(0, 3.2, 2.2), PURPLE))
	ball(2.6, at(0, 5.5, 1.2), SUIT)
	local visor = ball(1.9, at(0, 5.5, 0.65), Color3.fromRGB(60, 150, 230))
	visor.Material = Enum.Material.Glass
	decoration(part(model, Vector3.new(0.15, 1, 0.15), at(0.7, 7.1, 1.2), SUIT))
	ball(0.45, at(0.7, 7.75, 1.2), GOLD).Material = Enum.Material.Neon

	-- Planètes miniatures sur le comptoir : Terre, Roche, une planète à anneau.
	ball(1.5, at(-3.8, 4.1, -1.5), Color3.fromRGB(96, 190, 80))
	ball(1.2, at(-2, 3.95, -1.5), Color3.fromRGB(163, 166, 178))
	ball(1.4, at(3.2, 4.3, -1.5), Color3.fromRGB(240, 150, 60))
	local ring = part(
		model,
		Vector3.new(0.12, 2.6, 2.6),
		at(3.2, 4.3, -1.5) * CFrame.Angles(0, 0, math.pi / 2 - 0.4),
		GOLD,
		Enum.PartType.Cylinder
	)
	decoration(ring)

	local anchor = part(model, Vector3.one, at(0, 11.5, 0), GOLD)
	anchor.Name = "Sign"
	anchor.Transparency = 1
	decoration(anchor)
end

-- L'autel du rebirth : un socle de pierre blanche et dorée, un grand cristal qui flotte
-- au-dessus et quatre colonnes violettes.
local function buildAltar(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Altar"
	model.Parent = parent
	local position = island.AltarPosition
	local base = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local WHITE = Color3.fromRGB(240, 236, 250)
	local GOLD = Color3.fromRGB(255, 205, 70)
	local PURPLE = Color3.fromRGB(150, 90, 230)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end

	part(model, Vector3.new(7, 1, 7), at(0, 0.5, 0), WHITE)
	decoration(part(model, Vector3.new(7.4, 0.3, 7.4), at(0, 1.1, 0), GOLD))
	part(model, Vector3.new(4.5, 2.6, 4.5), at(0, 2.5, 0), WHITE).Name = "Counter"
	decoration(part(model, Vector3.new(4.9, 0.3, 4.9), at(0, 3.9, 0), GOLD))
	for _, x in { -3, 3 } do
		for _, z in { -3, 3 } do
			part(model, Vector3.new(0.8, 7, 0.8), at(x, 4.5, z), PURPLE)
			local top = part(model, Vector3.one * 1.1, at(x, 8.3, z), GOLD, Enum.PartType.Ball)
			top.Material = Enum.Material.Neon
			decoration(top)
		end
	end
	local crystal = part(model, Vector3.new(1.8, 3.4, 1.8), at(0, 6.6, 0) * CFrame.Angles(0, math.pi / 4, 0), PURPLE)
	crystal.Name = "Crystal"
	crystal.Material = Enum.Material.Neon
	decoration(crystal)

	local anchor = part(model, Vector3.one, at(0, 10.5, 0), GOLD)
	anchor.Name = "Sign"
	anchor.Transparency = 1
	decoration(anchor)
end

-- Couleurs des œufs et des graines, du plus simple au plus rare.
local TIER_COLORS = {
	simple = { main = Color3.fromRGB(245, 242, 230), accent = Color3.fromRGB(110, 200, 90) },
	golden = { main = Color3.fromRGB(255, 200, 50), accent = Color3.fromRGB(255, 235, 140) },
	crystal = { main = Color3.fromRGB(110, 225, 255), accent = Color3.fromRGB(200, 245, 255) },
	stellar = { main = Color3.fromRGB(70, 40, 140), accent = Color3.fromRGB(255, 220, 90) },
	void = { main = Color3.fromRGB(60, 20, 90), accent = Color3.fromRGB(190, 90, 255) },
}

-- Les structures des œufs et des graines : un socle à la couleur du tirage ; au-dessus, un gros
-- œuf qui flotte (les clients le font tourner), un pot géant avec sa graine, ou la graine du vide
-- dans son anneau.
local function buildStands(parent: Instance)
	for index, stand in island.Stands do
		local model = Instance.new("Model")
		model.Name = `Stand{index}`
		model:SetAttribute("Kind", stand.Kind)
		model:SetAttribute("Tier", stand.Tier)
		model.Parent = parent
		local base = WorldConfig.standCFrame(index)
		local colors = TIER_COLORS[stand.Tier]
		local function at(x: number, y: number, z: number): CFrame
			return base * CFrame.new(x, y, z)
		end

		part(model, Vector3.new(1, 5.5, 5.5), at(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), colors.accent, Enum.PartType.Cylinder)
		local counter = part(model, Vector3.new(2.6, 4.2, 4.2), at(0, 2.1, 0) * CFrame.Angles(0, 0, math.pi / 2), colors.main, Enum.PartType.Cylinder)
		counter.Name = "Counter"

		if stand.Kind == "egg" then
			-- Un bloc habillé d'une sphère étirée : la forme d'un œuf.
			local egg = part(model, Vector3.new(3.4, 4.4, 3.4), at(0, 7, 0), colors.main)
			egg.Name = "Egg"
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = egg
			decoration(egg)
			-- Des taches de la couleur d'accent.
			for spot = 1, 4 do
				local angle = spot * math.pi / 2
				local dot = part(
					model,
					Vector3.one * 0.9,
					at(math.cos(angle) * 1.5, 7 + (spot % 2) * 0.8 - 0.4, math.sin(angle) * 1.5),
					colors.accent,
					Enum.PartType.Ball
				)
				dot.Name = "EggSpot"
				decoration(dot)
			end
		else
			-- Le pot géant (ou le socle de la graine du vide) et sa graine.
			local pot = part(model, Vector3.new(2.6, 3.4, 3.4), at(0, 5.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(196, 104, 62), Enum.PartType.Cylinder)
			decoration(pot)
			decoration(part(model, Vector3.new(0.3, 3.1, 3.1), at(0, 6.8, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(96, 64, 40), Enum.PartType.Cylinder))
			local seed = part(model, Vector3.new(1.4, 1.8, 1.4), at(0, 7.6, 0), colors.main)
			seed.Name = "Seed"
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = seed
			decoration(seed)
			if stand.Kind == "void" then
				pot.Color = colors.main
				seed.Material = Enum.Material.Neon
				seed.Color = colors.accent
				local ring = part(model, Vector3.new(0.2, 5, 5), at(0, 7.6, 0) * CFrame.Angles(0, math.pi / 2, 0), colors.accent, Enum.PartType.Cylinder)
				ring.Name = "Ring"
				ring.Material = Enum.Material.Neon
				ring.Transparency = 0.65
				decoration(ring)
			end
		end

		local anchor = part(model, Vector3.one, at(0, 12, 0), colors.accent)
		anchor.Name = "Sign"
		anchor.Transparency = 1
		decoration(anchor)
	end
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
	buildPlanetMerchant(model)
	buildAltar(model)
	buildStands(model)
	for slot = 1, WorldConfig.SlotCount do
		buildPortal(model, slot)
	end
	Build.ringPortal(model, "ObservatoryPortal", WorldConfig.observatoryPortalCFrame())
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
