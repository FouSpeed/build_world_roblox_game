--!strict
-- Ambiance et disposition du monde : l'île commune au centre, les planètes autour.

local SLOT_COUNT = 8

local WorldConfig = {
	TimeOfDay = "00:00:00",
	Brightness = 2,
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
		PortalRing = 62,
		WallHeight = 30,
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

return WorldConfig
