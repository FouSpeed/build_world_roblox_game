--!strict
-- Les voyageurs du ciel : de temps en temps un engin passe près du joueur, qui appuie dessus
-- pour un bonus. Chacun a les siens. Voir Game/Travelers (règles) et client/World/TravelerView.

local TravelerConfig = {
	-- Secondes entre la fin d'un passage et le suivant (au hasard entre les deux).
	IntervalMin = 120,
	IntervalMax = 240,
	Duration = 14, -- secondes de traversée
	Grace = 3, -- secondes de plus où le serveur accepte encore un appui (réseau lent)

	Kinds = { "ship", "rocket", "saucer", "satellite", "asteroid" },

	-- Le vaisseau donne des pièces : ce que les animaux gagnent en `CoinSeconds`, et au moins
	-- la valeur de `CoinCatches` créatures.
	CoinSeconds = 120,
	CoinCatches = 25,
	BoostSeconds = 120, -- la fusée : production ×2
	FullBagCatches = 10, -- le satellite, quand le sac est déjà plein : des pièces à la place
	-- L'astéroïde : des blocs, cette part des cases de la planète, et au moins `BlockMin`.
	BlockShare = 0.02,
	BlockMin = 10,
}

return TravelerConfig
