--!strict
-- Toutes les valeurs d'équilibrage. Durées en secondes, distances en studs.
-- Le rythme visé (Terre en 10 à 15 minutes, puis des planètes qui ne ralentissent pas, voir
-- PROMPT.md section 13) se vérifie avec tests/PaceTests.

export type MachineKind = {
	Price: number, -- prix du premier exemplaire (0 : non vendu)
	PriceGrowth: number, -- multiplicateur du prix à chaque exemplaire possédé
	MaxOwned: number,
	MaxLevel: number,
	UpgradePrice: number, -- prix du passage au niveau 2
	UpgradeGrowth: number,
	Rate: number, -- actions par seconde au niveau 1 (feuilles ou blocs)
	RatePerLevel: number,
	Radius: number, -- portée du ramasseur, 0 pour les autres
	Obstacle: number, -- rayon que le personnage ne traverse pas
}

local machines: { [string]: MachineKind } = {
	-- Le composteur, seule machine du jeu (phase 7) : offert sur la planète 1, il suit le joueur
	-- de planète en planète avec son niveau. Débit en feuilles par seconde.
	basic = {
		Price = 0,
		PriceGrowth = 1,
		MaxOwned = 1,
		MaxLevel = 30,
		UpgradePrice = 30,
		UpgradeGrowth = 1.42,
		Rate = 1.5,
		RatePerLevel = 0.75,
		Radius = 0,
		Obstacle = 1.8,
	},
}

local GameConfig = {
	DataStoreName = "PlayerData_v1",
	TickInterval = 0.1,
	MaxPlayers = 8,

	Machines = machines,
	-- Machines en vente chez le marchand : aucune pour l'instant, le composteur est offert.
	ShopOrder = {} :: { string },

	Tree = {
		-- Les arbres donnent les feuilles, les graines et la ressource de planète (plus de pièces
		-- depuis la phase 7 : les créatures les donnent). Un arbre plus rare fait tomber plus de feuilles.
		Kinds = {
			basic = { DropInterval = 0.75, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.01, DepositBonus = 0.02 },
			common = { DropInterval = 0.7, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.012, DepositBonus = 0.04 },
			rare = { DropInterval = 0.575, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.018, DepositBonus = 0.07 },
			epic = { DropInterval = 0.475, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.03, DepositBonus = 0.11 },
			legendary = { DropInterval = 0.375, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.055, DepositBonus = 0.16 },
			mythic = { DropInterval = 0.3, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.1, DepositBonus = 0.24 },
			celestial = { DropInterval = 0.225, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.2, DepositBonus = 0.35 },
			-- L'arbre unique (graine du vide seulement) : deux fois un arbre céleste.
			unique = { DropInterval = 0.1125, DropRadius = 11, Obstacle = 1.2, ResourcePerSecond = 0.4, DepositBonus = 0.6 },
		},

		-- Chaque arbre planté accélère le vidage du sac sur sa planète (`DepositBonus`),
		-- jusqu'à ce plafond.
		MaxDepositBonus = 1,

		Limit = 15, -- arbres par planète au départ, arbre basique compris
		-- Planète pleine, « Planter tout » : une graine tirée toutes les `ExtraDelay` secondes.
		ExtraDelay = 0.8,

		-- Le niveau monte avec le temps : il faut LevelSeconds × (niveau - 1)^LevelExponent
		-- secondes pour l'atteindre (niveau 10 en 27 min, 25 en 2 h, 50 en 5 h 40).
		LevelSeconds = 60,
		LevelExponent = 1.5,
		BonusPerLevel = 0.03, -- feuilles et pièces en plus à chaque niveau

		-- Taille affichée : elle grandit aux paliers, puis un peu à chaque niveau.
		Stages = {
			{ Level = 1, Scale = 0.75 },
			{ Level = 10, Scale = 0.9 },
			{ Level = 25, Scale = 1.05 },
			{ Level = 50, Scale = 1.2 },
			{ Level = 100, Scale = 1.35 },
		},
		ScalePerLevelAfter = 0.002,
		MaxScale = 1.55,

		-- Feuilles au sol : le maximum augmente avec le nombre d'arbres.
		MaxGroundLeaves = 40,
		GroundLeavesPerTree = 6,
		GroundLeavesLimit = 150,
		-- Feuilles qui tombent au plus de chaque arbre par seconde : au-delà, une feuille en vaut
		-- plusieurs (rien n'est perdu, mais il y a moins d'objets à afficher et à envoyer).
		LeavesPerSecond = 3,
	},

	-- Bonus d'amis (phase 8) : par ami Roblox présent sur le serveur, vitesse et pièces, en jeu
	-- seulement ; `Max` amis comptent au plus.
	Friends = {
		PerFriend = 0.1,
		Max = 3,
	},

	Offline = {
		Efficiency = 0.5, -- part de la production normale quand le joueur est déconnecté
		MaxSeconds = 4 * 3600, -- durée comptée au plus (production et niveaux des arbres)
		BuildLimit = 0.99, -- la construction hors ligne s'arrête à cette part de la planète
		ChunkSeconds = 300, -- pas de calcul : les arbres montent de niveau pendant l'absence
		SummaryAfter = 60, -- absence minimale pour afficher le bilan au retour
	},

	Bag = {
		BaseCapacity = 50,
		CapacityPerLevel = 20,
		MaxLevel = 10,
		Price = 40,
		PriceGrowth = 1.55,
		RebirthBonus = 0.25, -- +25 % de capacité par renaissance, additionnés
	},

	Rewards = {
		XpPerTile = 2,
		XpPerBlockRecycled = 1,
	},

	Rebirth = {
		Crystals = 1,
		CoinBonusPerCrystal = 0.25,
		-- Un cristal par décollage : assez de vitesse pour que les planètes, plus grandes, se
		-- remplissent de plus en plus vite (tests/PaceTests).
		SpeedBonusPerCrystal = 0.6,
		-- Portée de pose gagnée à chaque décollage : les planètes grandissent, les bras aussi
		-- (remplace la compétence « Longs bras », v13).
		ReachBonusPerCrystal = 0.1,
		-- Chance d'un bloc de plus par bloc fabriqué, à chaque décollage (remplace la compétence
		-- « Blocs en bonus », v13).
		BlockBonusPerCrystal = 0.1,
	},

	Level = {
		BaseXp = 20, -- XP du niveau 1 au niveau 2
		Growth = 1.18,
		MaxCost = 300, -- un niveau ne coûte jamais plus : des points sur chaque planète
	},

	Reach = {
		Pickup = 7, -- aimant à feuilles : elles volent vers le joueur dans ce rayon
		Composter = 7, -- dépôt des feuilles du sac
		Build = 7.2, -- remplissage d'un emplacement fantôme
		Machine = 24, -- pose d'une machine ou d'un arbre (cases vertes autour du joueur)
		Portal = 3.2,
		Merchant = 16,
		Board = 30, -- les panneaux du lobby (marchand des planètes, autel du rebirth)
		-- Marge accordée par le serveur pour le décalage réseau.
		Tolerance = 8,
	},

	-- Écart entre deux objets posés (arbres, machines), en tailles de case : au-delà de la
	-- diagonale (1,41), en deçà de la case suivante (2). Une case libre les sépare.
	Spacing = 1.7,

	BoardObstacle = 2.2, -- rayon du panneau des améliorations, sur chaque planète

	DepositPerSecond = 30,
	DepositPerSkillLevel = 0.25, -- « Composteurs rapides » : +25 % de vidage du sac par niveau
	BuildInterval = 0.18, -- délai minimal entre deux tuiles posées par le joueur
}

return GameConfig
