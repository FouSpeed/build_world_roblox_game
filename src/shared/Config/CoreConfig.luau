--!strict
-- La planète 11, « Nexus » (phase 7) : la dernière, à niveaux. Chaque fois qu'elle est remplie,
-- son niveau monte : elle grandit, repart presque vide, et donne des Éclats de noyau. Ses blocs
-- deviennent de plus en plus beaux avec le niveau.
--
-- Dans les données, le niveau L de la planète 11 est le numéro de planète 10 + L : le niveau 1
-- est la planète 11, le niveau 2 la planète 12, etc. (voir PlanetCatalog.coreLevel).

local CoreConfig = {
	Family = "shards", -- famille du marchand ouverte par Nexus

	-- Taille : un cran de plus à chaque niveau, jusqu'au maximum (à mesurer sur téléphone).
	FirstTilesPerEdge = 19, -- 2 166 tuiles au niveau 1
	MaxTilesPerEdge = 22, -- 2 904 tuiles, atteintes au niveau 4

	-- Coût d'un bloc : fixe tant que la planète grandit, puis ×LeavesGrowth à chaque niveau.
	LeavesPerBlock = 3,
	LeavesGrowth = 1.12,

	-- Les créatures rapportent ×ValueGrowth à chaque niveau.
	ValueGrowth = 1.3,

	-- Éclats d'un niveau rempli : Base × ShardGrowth^(niveau - 1), arrondi.
	ShardBase = 20,
	ShardGrowth = 1.25,

	-- Paliers d'apparence : niveau à partir duquel chacun commence.
	Tiers = {
		Rich = 3, -- couleurs plus riches
		Motifs = 5, -- motifs au sol
		Shine = 7, -- reflets
		Glow = 10, -- cases lumineuses
		Sparkle = 15, -- particules
	},
}

return CoreConfig
