--!strict
-- Le cadeau du jour (chantier 5 de la sortie) : un par jour, à prendre dans la fenêtre 🎁.
-- Les cadeaux se suivent : jour 1, jour 2… jour 7, puis on recommence au jour 1. Un jour manqué
-- ne fait rien perdre (choix de l'utilisateur) : le joueur reprend au cadeau suivant.

-- `Coins` : des pièces, comptées en créatures normales de la planète en cours (le cadeau suit
-- l'avancée du joueur). `Boost` : des secondes de boost (production ×2), comme celui de la
-- boutique.
export type Gift = { Coins: number?, Boost: number? }

local gifts: { Gift } = {
	{ Coins = 20 },
	{ Boost = 10 * 60 },
	{ Coins = 40 },
	{ Boost = 15 * 60 },
	{ Coins = 60 },
	{ Boost = 20 * 60 },
	{ Coins = 120, Boost = 30 * 60 }, -- le grand cadeau du 7e jour
}

local DailyConfig = {
	-- Un jour commence à minuit UTC (1 h ou 2 h en France), comme les records de la semaine.
	DaySeconds = 24 * 3600,
	Gifts = gifts,
}

return DailyConfig
