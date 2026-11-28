--!strict
-- Ambiance générale : ciel nocturne étoilé, planète éclairée de façon uniforme.

local WorldConfig = {
	TimeOfDay = "00:00:00",
	Brightness = 2,
	Ambient = Color3.fromRGB(205, 205, 215),
	OutdoorAmbient = Color3.fromRGB(205, 205, 215),
	GlobalShadows = false, -- plus lisible sous la planète et plus léger sur téléphone
}

return WorldConfig
