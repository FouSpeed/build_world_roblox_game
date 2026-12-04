--!strict
-- Ambiance et disposition du monde : l'île commune au centre, les planètes autour.

local SLOT_COUNT = 8

local WorldConfig = {
	-- En plein jour avec un soleil très faible : la nuit, Roblox noircit les images du ciel. La
	-- lumière du monde vient surtout de Ambient.
	TimeOfDay = "14:00:00",
	Brightness = 0.4,
	Ambient = Color3.fromRGB(205, 205, 215),
	OutdoorAmbient = Color3.fromRGB(205, 205, 215),
	GlobalShadows = false, -- plus lisible sous la planète et plus léger sur téléphone

	SlotCount = SLOT_COUNT,
	PlanetRingRadius = 330,
	PlanetHeight = 80,

	Island = {
		Radius = 80,
		Thickness = 14,
		SpawnPosition = Vector3.new(0, 0, 8),
		MerchantPosition = Vector3.new(0, 0, -24),
		-- Entre deux arrivées de portail, à l'écart de l'autre marchand.
		PlanetMerchantPosition = Vector3.new(26, 0, 0),
		-- L'autel du rebirth, en face du marchand des planètes.
		AltarPosition = Vector3.new(-26, 0, 0),
		-- Les structures des œufs et des graines (phase 7), derrière l'arrivée, en deux quartiers :
		-- quand on se tourne vers eux, les œufs à gauche (X > 0), les graines à droite, une allée
		-- libre au milieu et la graine du vide au bout. De chaque côté, du plus simple (près du
		-- bord) au plus rare (près de l'allée).
		-- `Angle` : en degrés depuis +Z, vu du centre de l'île.
		Stands = {
			{ Kind = "egg", Tier = "simple", Angle = 76, Radius = 46 },
			{ Kind = "egg", Tier = "golden", Angle = 57, Radius = 46 },
			{ Kind = "egg", Tier = "crystal", Angle = 38, Radius = 46 },
			{ Kind = "egg", Tier = "stellar", Angle = 19, Radius = 46 },
			{ Kind = "void", Tier = "void", Angle = 0, Radius = 56 },
			{ Kind = "seed", Tier = "simple", Angle = -76, Radius = 46 },
			{ Kind = "seed", Tier = "golden", Angle = -57, Radius = 46 },
			{ Kind = "seed", Tier = "crystal", Angle = -38, Radius = 46 },
			{ Kind = "seed", Tier = "stellar", Angle = -19, Radius = 46 },
		},
		-- L'allée de sable qui passe devant les socles.
		StandPathRadius = 39,
		PortalRing = 62,
		WallHeight = 30,
		-- Portail de l'observatoire, près du marchand des planètes et à l'écart des arrivées.
		ObservatoryPortal = Vector3.new(28, 0, -28),
		-- Le grand panneau du classement (phase 8), face au centre, lisible des deux côtés.
		LeaderboardPosition = Vector3.new(0, 0, -36),
	},

	-- La petite île des records de la semaine (chantier 4), au sud-ouest, entre deux portails,
	-- reliée à l'île principale par un pont en bois. Ses statues sont en fer à cheval autour d'un
	-- panneau, ouvert vers le pont.
	Records = {
		Angle = math.rad(225), -- direction depuis le centre de l'île principale
		Radius = 28,
		BridgeLength = 24,
		BridgeWidth = 10,
		-- Deux rangées en fer à cheval : 16 statues dehors et 11 dedans au plus (27 en tout).
		StatueRadius = 19.5,
		InnerStatueRadius = 12.5,
		StatueArc = math.rad(280),
	},

	-- Une plateforme par emplacement, haut dans le ciel et loin des autres. On y arrive tourné
	-- vers -Z, la première planète en face, les autres tout autour. Les positions partent de son centre.
	Observatory = {
		Height = 4000,
		Spacing = 3000,
		Radius = 32,
		WallHeight = 30,
		Arrival = Vector3.new(0, 3.5, 14),
		ReturnPortal = Vector3.new(-21, 0, 4),
		Telescope = Vector3.new(20, 0, -2),
	},
}

-- Direction horizontale d'un emplacement (1 à SlotCount) vu depuis le centre de l'île.
local function slotDirection(slot: number): Vector3
	local angle = (slot - 1) / SLOT_COUNT * math.pi * 2 + math.pi / SLOT_COUNT
	return Vector3.new(math.sin(angle), 0, math.cos(angle))
end

function WorldConfig.planetCenter(slot: number): Vector3
	return slotDirection(slot) * WorldConfig.PlanetRingRadius + Vector3.yAxis * WorldConfig.PlanetHeight
end

-- Position au sol du portail de l'île, tourné vers le centre.
function WorldConfig.portalCFrame(slot: number): CFrame
	local position = slotDirection(slot) * WorldConfig.Island.PortalRing
	return CFrame.lookAt(position, Vector3.zero)
end

-- Une structure d'œuf ou de graine, au sol, tournée vers le centre de l'île.
function WorldConfig.standCFrame(index: number): CFrame
	local stand = WorldConfig.Island.Stands[index]
	local angle = math.rad(stand.Angle)
	local position = Vector3.new(math.sin(angle), 0, math.cos(angle)) * stand.Radius
	return CFrame.lookAt(position, Vector3.zero)
end

-- Le centre de la petite île des records, au sol, tourné vers l'île principale.
function WorldConfig.recordsCFrame(): CFrame
	local records = WorldConfig.Records
	local direction = Vector3.new(math.sin(records.Angle), 0, math.cos(records.Angle))
	local distance = WorldConfig.Island.Radius + records.BridgeLength + records.Radius
	return CFrame.lookAt(direction * distance, Vector3.zero)
end

-- Une statue des records (1 à `count`), au sol, tournée vers le panneau du milieu.
function WorldConfig.statueCFrame(index: number, count: number): CFrame
	local records = WorldConfig.Records
	local base = WorldConfig.recordsCFrame()
	-- Un nombre pair dehors : aucune statue devant la coupe, au fond.
	local outer = 2 * math.floor(count * 16 / 27 / 2 + 0.5)
	local inside = index > outer
	local rank = if inside then index - outer else index
	local row = if inside then count - outer else outer
	local radius = if inside then records.InnerStatueRadius else records.StatueRadius
	local angle = ((rank - 1) / (row - 1) - 0.5) * records.StatueArc
	local position = base * (Vector3.new(math.sin(angle), 0, math.cos(angle)) * radius)
	return CFrame.lookAt(position, base.Position)
end

-- Portail de l'observatoire sur l'île, tourné vers le centre.
function WorldConfig.observatoryPortalCFrame(): CFrame
	return CFrame.lookAt(WorldConfig.Island.ObservatoryPortal, Vector3.zero)
end

-- Centre du sol de la plateforme d'un emplacement.
function WorldConfig.observatoryCenter(slot: number): Vector3
	local across = (slot - (SLOT_COUNT + 1) / 2) * WorldConfig.Observatory.Spacing
	return Vector3.new(across, WorldConfig.Observatory.Height, 0)
end

-- Portail qui ramène de la plateforme à l'île, tourné vers son centre.
function WorldConfig.returnPortalCFrame(slot: number): CFrame
	local center = WorldConfig.observatoryCenter(slot)
	return CFrame.lookAt(center + WorldConfig.Observatory.ReturnPortal, center)
end

return WorldConfig
