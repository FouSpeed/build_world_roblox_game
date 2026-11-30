--!strict
-- Les classements (phase 8) : le top 10 de tous les joueurs du jeu, sur un grand panneau de l'île.

local LeaderboardConfig = {
	Size = 10, -- joueurs montrés par colonne
	-- Secondes entre deux mises à jour : les scores en attente sont envoyés, puis le top relu
	-- (Roblox limite les lectures et écritures des magasins de données).
	RefreshSeconds = 120,
	-- Les deux colonnes et leur magasin trié. Dans Studio, « _Studio » est ajouté au nom : les
	-- essais ne vont jamais dans le vrai classement.
	Boards = {
		{ Key = "rebirths", Store = "TopRebirths_v1" },
		{ Key = "nexus", Store = "TopNexus_v1" },
	},
}

return LeaderboardConfig
