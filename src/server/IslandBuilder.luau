--!strict
-- L'île commune, construite avec des pièces Roblox simples : sol, barrière invisible,
-- étals des deux marchands, un portail par planète, celui de l'observatoire et un peu de
-- décor, puis le pont et la petite île des records. Les panneaux écrits sont ajoutés par chaque client, dans sa langue.
-- Chantier 9 : les clients remplacent rochers, arbres, portails, socles et statues par leurs
-- objets 3D (Build.dress, client/World/IslandMeshes) ; les blocs restent pour les collisions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)
local WorldConfig = require(Shared.Config.WorldConfig)

local Build = require(script.Parent.Build)

local island = WorldConfig.Island
local records = WorldConfig.Records

local RECORDS_DIRECTION = WorldConfig.recordsCFrame().Position.Unit

local GRASS = Color3.fromRGB(122, 196, 78)
local SOIL = Color3.fromRGB(150, 103, 66)
local STONE = Color3.fromRGB(128, 120, 128)
local PATH = Color3.fromRGB(232, 206, 150)
local WOOD = Color3.fromRGB(150, 98, 55)
local GOLD = Color3.fromRGB(240, 196, 60)
local PLAZA = Color3.fromRGB(244, 234, 210)
local LANTERN = Color3.fromRGB(255, 196, 110)
local LEAVES = Color3.fromRGB(58, 160, 70)

local part, disc, decoration = Build.part, Build.disc, Build.decoration
local block, dress = Build.block, Build.dress

local function darker(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Une allée de sable au sol, de `from` à `to`, un peu sous les ronds de sable.
local function buildPath(parent: Instance, from: Vector3, to: Vector3, width: number)
	local middle = (from + to) / 2 - Vector3.yAxis * 0.05
	local size = Vector3.new(width, 0.2, (to - from).Magnitude + 0.4)
	local path = part(parent, size, CFrame.lookAt(middle, middle + (to - from)), PATH)
	path.Name = "Path"
	decoration(path)
end

-- Les allées partent de l'arrivée vers chaque endroit de l'île (pas vers les portails).
local function buildPaths(parent: Instance)
	local spawn = island.SpawnPosition
	local function around(degrees: number): Vector3
		local angle = math.rad(degrees)
		return Vector3.new(math.sin(angle), 0, math.cos(angle)) * island.StandPathRadius
	end
	-- L'allée du milieu, jusqu'à la graine du vide, et l'arc qui passe devant les socles.
	local widest = 0
	for index, stand in island.Stands do
		widest = math.max(widest, math.abs(stand.Angle))
		if stand.Kind == "void" then
			buildPath(parent, spawn, WorldConfig.standCFrame(index).Position, 7)
		end
	end
	local steps = 24
	for step = 1, steps do
		local from = -widest + (step - 1) * widest * 2 / steps
		buildPath(parent, around(from), around(from + widest * 2 / steps), 5)
	end
	for _, place in {
		island.LeaderboardPosition + Vector3.zAxis * 4,
		island.PlanetMerchantPosition,
		island.AltarPosition,
		island.ObservatoryPortal,
		RECORDS_DIRECTION * (island.Radius - 6),
	} do
		buildPath(parent, spawn, place, 5)
	end
end

local function buildGround(parent: Instance)
	local radius, thickness = island.Radius, island.Thickness
	disc(parent, Vector3.zero, radius, 2, 0, GRASS).Name = "Ground"
	disc(parent, Vector3.zero, radius - 1, thickness, -2, SOIL)
	disc(parent, Vector3.zero, radius * 0.7, thickness, -2 - thickness, STONE)
	disc(parent, Vector3.zero, radius * 0.4, thickness, -2 - thickness * 2, STONE)
	decoration(disc(parent, island.PlanetMerchantPosition, 10, 0.2, 0.09, PATH))
	decoration(disc(parent, island.AltarPosition, 9, 0.2, 0.09, PATH))
	decoration(disc(parent, island.SpawnPosition, 7, 0.2, 0.08, PATH))
	decoration(disc(parent, island.ObservatoryPortal, 7, 0.2, 0.07, PATH))
	buildPaths(parent)

	-- Ouverte vers le pont de la petite île.
	Build.barrier(parent, Vector3.zero, radius, island.WallHeight, {
		direction = RECORDS_DIRECTION,
		width = records.BridgeWidth + 1,
	})
end

-- Un grand panneau du lobby (phase 7) : on touche ses boutons directement, sans marchand à qui
-- parler. Sa face avant, la pièce « Screen », porte la page que chaque client y dessine.
local function buildBoard(parent: Instance, name: string, position: Vector3, frame: Color3, glow: Color3)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	local base = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	for _, x in { -8.6, 8.6 } do
		part(model, Vector3.new(1, 14, 1), at(x, 7, 0.6), frame)
	end
	part(model, Vector3.new(18.4, 12.4, 0.8), at(0, 9, 0.6), frame)
	-- L'écran : sa face avant (-Z) regarde le centre de l'île.
	local screen = part(model, Vector3.new(17, 11, 0.2), at(0, 9, 0.1), Color3.fromRGB(30, 26, 56))
	screen.Name = "Screen"
	local top = part(model, Vector3.new(18.8, 0.6, 1.2), at(0, 15.4, 0.6), glow)
	top.Material = Enum.Material.Neon
	decoration(top)
end

-- Le classement (phase 8) : un grand panneau à deux faces, chacune avec son écran (« Screen »
-- vers le centre, « ScreenBack » de l'autre côté), que chaque client remplit.
local function buildLeaderboard(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Leaderboard"
	model.Parent = parent
	local position = island.LeaderboardPosition
	local base = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local frame, glow = Color3.fromRGB(60, 40, 110), Color3.fromRGB(255, 205, 70)
	for _, x in { -12.6, 12.6 } do
		part(model, Vector3.new(1.2, 20, 1.2), at(x, 10, 0), frame)
	end
	part(model, Vector3.new(26.4, 16.4, 1), at(0, 11, 0), frame)
	local screen = part(model, Vector3.new(25, 15, 0.2), at(0, 11, -0.6), Color3.fromRGB(30, 26, 56))
	screen.Name = "Screen"
	local back = part(model, Vector3.new(25, 15, 0.2), at(0, 11, 0.6) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(30, 26, 56))
	back.Name = "ScreenBack"
	local top = part(model, Vector3.new(26.8, 0.8, 1.4), at(0, 19.4, 0), glow)
	top.Material = Enum.Material.Neon
	decoration(top)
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

		block(part(model, Vector3.new(1, 5.5, 5.5), at(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), colors.accent, Enum.PartType.Cylinder), "stand")
		local counter = part(model, Vector3.new(2.6, 4.2, 4.2), at(0, 2.1, 0) * CFrame.Angles(0, 0, math.pi / 2), colors.main, Enum.PartType.Cylinder)
		counter.Name = "Counter"
		block(counter, "stand")
		dress(model, "stand", base, { Main = colors.main, Accent = colors.accent, Gem = colors.accent }, { neon = { "Gem" } })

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
			local potColor = if stand.Kind == "void" then colors.main else Color3.fromRGB(196, 104, 62)
			local soil = Color3.fromRGB(96, 64, 40)
			local pot = part(model, Vector3.new(2.6, 3.4, 3.4), at(0, 5.5, 0) * CFrame.Angles(0, 0, math.pi / 2), potColor, Enum.PartType.Cylinder)
			decoration(block(pot, "pot"))
			decoration(block(part(model, Vector3.new(0.3, 3.1, 3.1), at(0, 6.8, 0) * CFrame.Angles(0, 0, math.pi / 2), soil, Enum.PartType.Cylinder), "pot"))
			dress(model, "pot", base, {
				Stem = colors.accent,
				Pot = potColor,
				Rim = darker(potColor, 0.15),
				Soil = soil,
			})
			local seed = part(model, Vector3.new(1.4, 1.8, 1.4), at(0, 7.6, 0), colors.main)
			seed.Name = "Seed"
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = seed
			decoration(seed)
			if stand.Kind == "void" then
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
		block(part(model, Vector3.new(1.4, 9, 1.4), base * CFrame.new(x, 4.5, 0), frame), "portal")
	end
	block(part(model, Vector3.new(10.4, 1.4, 1.6), base * CFrame.new(0, 9.4, 0), frame), "portal")
	dress(model, "portal", base, {
		Stone = frame,
		StoneDark = darker(frame, 0.3),
		Rune = Color3.fromRGB(225, 210, 255),
		Crystal = Color3.fromRGB(90, 255, 220),
	}, { neon = { "Rune", "Crystal" } })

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

-- Un arbre : en 3D, l'arbre feuillu des planètes (TreeMeshes), à la taille de la boule.
local function buildTree(parent: Instance, position: Vector3, size: number, turn: number)
	local holder = Instance.new("Model")
	holder.Name = "Tree"
	block(part(holder, Vector3.new(1.4, 5, 1.4), CFrame.new(position + Vector3.yAxis * 2.5), WOOD), "leafy")
	decoration(block(part(holder, Vector3.one * size, CFrame.new(position + Vector3.yAxis * 6.5), LEAVES, Enum.PartType.Ball), "leafy"))
	dress(holder, "leafy", CFrame.new(position) * CFrame.Angles(0, turn, 0), {
		Trunk = WOOD,
		Foliage = LEAVES,
		FoliageDark = darker(LEAVES, 0.12),
	}, { folder = "TreeMeshes", scale = size / 5.5 })
	holder.Parent = parent
end

-- Un rocher : en 3D, l'un des trois cailloux, à la taille du bloc.
local function buildRock(parent: Instance, position: Vector3, mesh: string, size: Vector3, turn: number)
	local holder = Instance.new("Model")
	holder.Name = "Rock"
	block(part(holder, size, CFrame.new(position + Vector3.yAxis) * CFrame.Angles(0, turn, 0.2), STONE), mesh)
	dress(holder, mesh, CFrame.new(position) * CFrame.Angles(0, turn, 0), {
		Rock = STONE,
		RockLight = STONE:Lerp(Color3.new(1, 1, 1), 0.2),
	}, { scale = (size.X + size.Y + size.Z) / 8 })
	holder.Parent = parent
end

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- l'axe des cylindres à la verticale

-- Une lanterne chaude, posée à `base` (le dessous de la lumière).
local function buildLantern(parent: Instance, base: CFrame)
	local light = part(parent, Vector3.new(0.9, 1.1, 0.9), base * CFrame.new(0, 0.55, 0), LANTERN)
	light.Name = "Lantern"
	light.Material = Enum.Material.Neon
	decoration(light)
	decoration(part(parent, Vector3.new(1.3, 0.3, 1.3), base * CFrame.new(0, 1.25, 0), darker(WOOD, 0.45)))
end

-- Le pont en bois, de l'île principale à la petite : un tablier solide, des planches, des
-- poteaux et deux cordes ; des murs invisibles empêchent de tomber.
local function buildBridge(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Bridge"
	local base = CFrame.lookAt(Vector3.zero, RECORDS_DIRECTION)
	local first, last = island.Radius, island.Radius + records.BridgeLength
	local width = records.BridgeWidth
	-- `along` : distance au centre de l'île principale ; `x` : de côté.
	local function at(x: number, y: number, along: number): CFrame
		return base * CFrame.new(x, y, -along)
	end

	local middle = (first + last) / 2
	local deck = part(model, Vector3.new(width, 1, records.BridgeLength + 2), at(0, -0.48, middle), darker(WOOD, 0.3))
	deck.Name = "Deck"
	for index = 0, records.BridgeLength // 2 do
		local shade = if index % 2 == 0 then WOOD else darker(WOOD, 0.12)
		decoration(part(model, Vector3.new(width, 0.1, 1.7), at(0, 0.03, first + index * 2), shade))
	end

	for _, side in { -1, 1 } do
		local x = side * (width / 2 + 0.1)
		for index = 0, 4 do
			local along = first + index * records.BridgeLength / 4
			decoration(part(model, Vector3.new(0.8, 3.6, 0.8), at(x, 1.8, along), darker(WOOD, 0.2)))
			if index % 2 == 1 then
				buildLantern(model, at(x, 3.6, along))
			end
		end
		for _, height in { 1.8, 3.2 } do
			decoration(part(model, Vector3.new(0.25, 0.25, records.BridgeLength), at(x, height, middle), PATH))
		end
		-- Le mur invisible, de l'arche jusqu'au-delà de la barrière de la petite île.
		local wall = part(
			model,
			Vector3.new(1, island.WallHeight, records.BridgeLength + 4),
			at(side * (width / 2 + 0.5), island.WallHeight / 2, middle),
			Color3.new(1, 1, 1)
		)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanQuery = false
	end

	-- L'arche d'entrée, du côté de l'île principale ; chaque client écrit son titre (RecordView).
	local entrance = first - 2
	decoration(disc(model, at(0, 0, entrance - 4).Position, 6, 0.2, 0.07, PATH))
	for _, side in { -1, 1 } do
		local x = side * (width / 2 + 0.9)
		part(model, Vector3.new(1.4, 11, 1.4), at(x, 5.5, entrance), WOOD)
		buildLantern(model, at(x, 12.2, entrance))
	end
	decoration(part(model, Vector3.new(width + 4, 1.4, 1.6), at(0, 11.5, entrance), WOOD))
	decoration(part(model, Vector3.new(width + 4.2, 0.35, 1.8), at(0, 12.35, entrance), GOLD))

	model.Parent = parent
end

-- La grande coupe dorée, au fond de la petite île, visible de loin.
local function buildTrophy(parent: Instance, base: CFrame)
	local model = Instance.new("Model")
	model.Name = "Trophy"
	local function cylinder(height: number, diameter: number, y: number, color: Color3): Part
		return part(model, Vector3.new(height, diameter, diameter), base * CFrame.new(0, y, 0) * UPRIGHT, color, Enum.PartType.Cylinder)
	end
	cylinder(2.4, 6, 1.2, STONE)
	cylinder(0.6, 4.6, 2.7, GOLD)
	decoration(cylinder(3, 1.4, 4.5, GOLD))
	decoration(part(model, Vector3.one * 2.2, base * CFrame.new(0, 5.2, 0), GOLD, Enum.PartType.Ball))
	decoration(cylinder(1.2, 4, 6.6, GOLD))
	decoration(cylinder(3.6, 6, 9, GOLD))
	decoration(cylinder(0.6, 7, 11.1, darker(GOLD, 0.12)))
	for _, side in { -1, 1 } do
		decoration(part(model, Vector3.new(1.8, 0.6, 0.6), base * CFrame.new(side * 3.6, 10, 0), GOLD))
		decoration(part(model, Vector3.new(0.6, 2.6, 0.6), base * CFrame.new(side * 4.5, 8.9, 0), GOLD))
		decoration(part(model, Vector3.new(1.8, 0.6, 0.6), base * CFrame.new(side * 3.6, 7.8, 0), GOLD))
	end
	local star = part(model, Vector3.one * 2, base * CFrame.new(0, 13.4, 0), Color3.fromRGB(255, 232, 130), Enum.PartType.Ball)
	star.Material = Enum.Material.Neon
	decoration(star)
	model.Parent = parent
end

-- La petite île des records (chantier 4) : une statue par sorte de créature, en fer à cheval
-- autour d'un poteau, la coupe au fond. Chaque client pose sur les statues les créatures records
-- de la semaine et écrit les noms (voir RecordView).
local function buildRecords(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Records"
	local base = WorldConfig.recordsCFrame()
	local center = base.Position
	local radius = records.Radius

	disc(model, center, radius, 2, 0, GRASS).Name = "RecordsGround"
	disc(model, center, radius - 1, 10, -2, SOIL)
	disc(model, center, radius * 0.65, 8, -12, STONE)
	disc(model, center, radius * 0.32, 8, -20, STONE)
	decoration(disc(model, center, records.StatueRadius + 4, 0.2, 0.05, GOLD))
	decoration(disc(model, center, records.StatueRadius + 3, 0.2, 0.08, PLAZA))
	Build.barrier(model, center, radius, island.WallHeight, {
		direction = -RECORDS_DIRECTION,
		width = records.BridgeWidth + 1,
	})

	part(model, Vector3.new(1, 6, 1), CFrame.new(center + Vector3.new(0, 3, 0)), WOOD)
	local sign = part(model, Vector3.new(0.4, 0.4, 0.4), CFrame.new(center + Vector3.new(0, 6.5, 0)), WOOD)
	sign.Name = "Sign"
	sign.Transparency = 1
	sign.CanCollide = false
	local arch = CFrame.lookAt(Vector3.zero, RECORDS_DIRECTION) * CFrame.new(0, 14, -(island.Radius - 2))
	local archSign = part(model, Vector3.new(0.4, 0.4, 0.4), arch, WOOD)
	archSign.Name = "ArchSign"
	archSign.Transparency = 1
	decoration(archSign)

	for index, species in CreatureConfig.All do
		local place = WorldConfig.statueCFrame(index, #CreatureConfig.All)
		local statue = Instance.new("Model")
		statue.Name = species
		block(part(statue, Vector3.new(3, 4, 4), place * CFrame.new(0, 1.5, 0) * UPRIGHT, STONE, Enum.PartType.Cylinder), "pedestal")
		local top = part(statue, Vector3.new(0.4, 4.6, 4.6), place * CFrame.new(0, 3.2, 0) * UPRIGHT, GOLD, Enum.PartType.Cylinder)
		top.Name = "Top"
		block(top, "pedestal")
		dress(statue, "pedestal", place, { Stone = STONE, StoneDark = darker(STONE, 0.25), Gold = GOLD })
		statue.Parent = model
	end

	-- Autour des statues : `degrees` part du fond de l'île (la coupe), 180 est le pont.
	local function edge(degrees: number, distance: number): CFrame
		local angle = math.rad(degrees)
		return base * CFrame.new(math.sin(angle) * distance, 0, math.cos(angle) * distance)
	end
	buildTrophy(model, edge(0, radius - 4.5))
	for _, side in { -1, 1 } do
		for _, degrees in { 22, 68, 118 } do
			local foot = edge(side * degrees, radius - 2.5)
			decoration(part(model, Vector3.new(0.6, 3.4, 0.6), foot * CFrame.new(0, 1.7, 0), darker(WOOD, 0.2)))
			buildLantern(model, foot * CFrame.new(0, 3.4, 0))
		end
		buildTree(model, edge(side * 44, radius - 3.5).Position, 6, side * 1.3)
		buildTree(model, edge(side * 142, radius - 3.5).Position, 5, side * 2.6)
		buildRock(model, edge(side * 94, radius - 3).Position, if side < 0 then "rock1" else "rock2", Vector3.new(3, 2, 3), side * 0.8)
	end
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
			buildTree(parent, position, random:NextNumber(5, 7), angle * 3)
		else
			local size = Vector3.new(random:NextNumber(2, 4), random:NextNumber(1.5, 3), random:NextNumber(2, 4))
			buildRock(parent, position, `rock{(index // 2) % 3 + 1}`, size, random:NextNumber(0, 6))
		end
	end
end

local IslandBuilder = {}

function IslandBuilder.build()
	local model = Instance.new("Model")
	model.Name = "Island"
	buildGround(model)
	-- Le marchand des planètes et l'autel du rebirth : deux panneaux, face au centre.
	buildBoard(model, "UpgradeBoard", island.PlanetMerchantPosition, Color3.fromRGB(42, 46, 100), Color3.fromRGB(128, 86, 205))
	buildBoard(model, "AltarBoard", island.AltarPosition, Color3.fromRGB(240, 236, 250), Color3.fromRGB(255, 205, 70))
	buildStands(model)
	buildLeaderboard(model)
	buildBridge(model)
	buildRecords(model)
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
