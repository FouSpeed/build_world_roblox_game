--!strict
-- Réglages de la caméra sur la planète. Angles en degrés.

local CameraConfig = {
	FieldOfView = 70,

	Distance = 28,
	MinDistance = 14,
	MaxDistance = 110, -- permet de voir la planète entière

	Pitch = 38, -- inclinaison de départ vers le sol
	MinPitch = 8,
	MaxPitch = 80,

	FocusHeight = 4.5, -- hauteur du point visé au-dessus des pieds
	HeightSmoothing = 9, -- plus petit = la caméra suit les sauts plus doucement
	ZoomSmoothing = 15,

	MouseDegreesPerPixel = 0.35,
	TouchYawPerScreenWidth = 300,
	TouchPitchPerScreenHeight = 160,
	GamepadYawSpeed = 160, -- degrés par seconde
	GamepadPitchSpeed = 90,
	GamepadDeadzone = 0.15,
	WheelZoomStep = 0.12,

	-- Sur écran tactile, la caméra pivote doucement derrière le personnage.
	TouchAutoFollowSpeed = 60, -- degrés par seconde au maximum, 0 pour désactiver
	AutoFollowDelay = 1.5, -- après un réglage manuel de la caméra
}

export type Camera = typeof(CameraConfig)

return CameraConfig
