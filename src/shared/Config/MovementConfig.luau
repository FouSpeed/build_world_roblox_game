--!strict
-- Réglages du déplacement sur la planète. Distances en studs, durées en secondes.

local MovementConfig = {
	WalkSpeed = 16, -- un tour de la première planète en 20 secondes environ
	GroundAcceleration = 110,
	AirAcceleration = 50,
	TurnSpeed = 14, -- radians par seconde, rotation du personnage

	Gravity = 110, -- vers le centre de la planète ; plus faible que Roblox, saut plus doux
	JumpHeight = 6,
	JumpBufferTime = 0.15, -- un appui juste avant l'atterrissage est pris en compte

	FootRadius = 1.1, -- distance minimale entre le centre du personnage et un bord
	MaxSubstep = 1 / 60,

	Animation = {
		RunThreshold = 9, -- au-dessus de cette vitesse, animation de course
		WalkReferenceSpeed = 8, -- vitesse à laquelle l'animation de marche paraît naturelle
		RunReferenceSpeed = 16,
		FadeTime = 0.15,
	},
}

export type Movement = typeof(MovementConfig)

return MovementConfig
