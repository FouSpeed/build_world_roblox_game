--!strict
-- La pluie de comètes (phase 8) : un moment partagé sur l'île commune. Toutes les 5 à 10 minutes,
-- une annonce, puis des comètes qui deviennent des créatures rares. Chaque joueur a les siennes.

local CometConfig = {
	-- Secondes entre la fin d'une pluie et l'annonce de la suivante (au hasard entre les deux).
	IntervalMin = 300,
	IntervalMax = 600,
	Warning = 30, -- annonce avec compte à rebours, avant la pluie
	Duration = 30, -- durée de la pluie ; les comètes restantes disparaissent ensuite

	-- Comètes par joueur (choix de Claude), qui tombent l'une après l'autre pendant les
	-- `SpawnWindow` premières secondes : il reste du temps pour attraper les dernières.
	PerPlayer = 10,
	SpawnWindow = 20,
	FallSeconds = 1.2, -- chute avant qu'on puisse l'attraper
	RainbowChance = 0.15, -- les autres sont dorées

	-- Attraper : en passant tout près, ou en appuyant dessus à cette distance au plus (studs).
	TouchReach = 6,
	TapReach = 18,
	TapCooldown = 0.1, -- secondes entre deux appuis acceptés

	-- Où elles se posent : sur l'île, entre ces deux distances du centre, à `Clearance` studs au
	-- moins des structures et à `Spacing` studs des autres comètes du même joueur.
	InnerRadius = 10,
	OuterRadius = 70,
	Clearance = 9,
	Spacing = 7,
}

return CometConfig
