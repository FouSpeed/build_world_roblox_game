--!strict
-- Les badges Roblox (chantier 5 de la sortie). Le serveur les remet dès que la partie remplit leur
-- condition (voir BadgeRules), y compris pour ce qui a été fait avant leur création.
--
-- À REMPLIR : `Id` est l'identifiant du badge créé sur create.roblox.com (le jeu, menu « ⋯ »,
-- Create Badge ; puis Engagement → Badges, menu « ⋯ », Copy Asset ID). Un badge à 0 n'est pas
-- remis. Noms et descriptions à donner : README, « Badges ». 5 badges gratuits par jour et par
-- jeu (documentation Roblox, décembre 2026), puis 100 Robux chacun : les créer en deux jours.

export type Badge = { Key: string, Id: number }

local badges: { Badge } = {
	{ Key = "welcome", Id = 3494843106507567 }, -- jouer pour la première fois
	{ Key = "takeoff", Id = 615518680448103 }, -- premier décollage
	{ Key = "golden", Id = 2286572714503516 }, -- première créature dorée
	{ Key = "page", Id = 685375788716298 }, -- première page du carnet prise
	{ Key = "gifts", Id = 2681106910327786 }, -- 7 cadeaux du jour pris
	{ Key = "nexus", Id = 813770601631779 }, -- arrivée sur Nexus (planète 11)
	{ Key = "reborn", Id = 4161409703033337 }, -- premier rebirth
	{ Key = "giant", Id = 201258764184345 }, -- une créature de taille ×2 attrapée soi-même
	{ Key = "rainbow", Id = 16445779338019 }, -- première créature arc-en-ciel
	{ Key = "book", Id = 902389571344972 }, -- carnet complet, toutes les pages prises
}

local BadgeConfig = {
	Badges = badges,
	GiantSize = 2, -- taille du badge « géante » (×2 : une créature sur 100 environ)
	GiftCount = 7, -- cadeaux du jour du badge « cadeaux »
}

return BadgeConfig
