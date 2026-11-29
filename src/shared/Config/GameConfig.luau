--!strict
-- Toutes les valeurs d'équilibrage. Durées en secondes, distances en studs.
-- Le rythme visé (première machine en moins de 10 minutes, Terre en 45 à 60 minutes)
-- se vérifie avec tests/PaceTests.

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
	-- Composteur manuel offert au départ de chaque planète.
	basic = {
		Price = 0,
		PriceGrowth = 1,
		MaxOwned = 1,
		MaxLevel = 5,
		UpgradePrice = 60,
		UpgradeGrowth = 1.9,
		Rate = 0.21,
		RatePerLevel = 0.06,
		Radius = 0,
		Obstacle = 1.8,
	},
	composter = {
		Price = 220,
		PriceGrowth = 2.2,
		MaxOwned = 3,
		MaxLevel = 5,
		UpgradePrice = 120,
		UpgradeGrowth = 1.8,
		Rate = 0.15,
		RatePerLevel = 0.06,
		Radius = 0,
		Obstacle = 1.8,
	},
	collector = {
		Price = 100,
		PriceGrowth = 2.5,
		MaxOwned = 2,
		MaxLevel = 5,
		UpgradePrice = 90,
		UpgradeGrowth = 1.8,
		Rate = 0.25,
		RatePerLevel = 0.1,
		Radius = 14,
		Obstacle = 1.4,
	},
	placer = {
		Price = 320,
		PriceGrowth = 2.5,
		MaxOwned = 2,
		MaxLevel = 5,
		UpgradePrice = 180,
		UpgradeGrowth = 1.8,
		Rate = 0.2,
		RatePerLevel = 0.08,
		Radius = 0,
		Obstacle = 1.4,
	},
}

local GameConfig = {
	DataStoreName = "PlayerData_v1",
	TickInterval = 0.1,
	MaxPlayers = 8,

	Machines = machines,
	ShopOrder = { "collector", "composter", "placer" },

	Tree = {
		-- Les arbres sont la seule source de pièces : un arbre plus rare en rapporte
		-- davantage chaque seconde et fait tomber plus de feuilles.
		Kinds = {
			basic = { DropInterval = 1.5, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 1, ResourcePerSecond = 0.01 },
			common = { DropInterval = 1.4, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 1.2, ResourcePerSecond = 0.012 },
			rare = { DropInterval = 1.15, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 1.8, ResourcePerSecond = 0.018 },
			epic = { DropInterval = 0.95, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 3, ResourcePerSecond = 0.03 },
			legendary = { DropInterval = 0.75, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 5.5, ResourcePerSecond = 0.055 },
			mythic = { DropInterval = 0.6, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 10, ResourcePerSecond = 0.1 },
			celestial = { DropInterval = 0.45, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 20, ResourcePerSecond = 0.2 },
			-- L'arbre unique (graine du vide seulement) : deux fois un arbre céleste.
			unique = { DropInterval = 0.225, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 40, ResourcePerSecond = 0.4 },
		},

		Limit = 15, -- arbres par planète au départ, arbre basique compris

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
	},

	-- Planètes terminées : leurs arbres produisent la ressource de la planète
	-- (`ResourcePerSecond`), qui attend au sol, en sacs, que le joueur vienne la ramasser.
	Resource = {
		MaxPiles = 60, -- sacs affichés au plus ; au-delà, ils grossissent (rien n'est perdu)
	},

	Offline = {
		Efficiency = 0.5, -- part de la production normale quand le joueur est déconnecté
		MaxSeconds = 4 * 3600, -- durée comptée au plus (production et niveaux des arbres)
		BuildLimit = 0.99, -- la construction hors ligne s'arrête à cette part de la planète
		ChunkSeconds = 300, -- pas de calcul : les arbres montent de niveau pendant l'absence
		SummaryAfter = 60, -- absence minimale pour afficher le bilan au retour
	},

	Bag = {
		BaseCapacity = 20,
		CapacityPerLevel = 10,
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
		SpeedBonusPerCrystal = 0.1,
	},

	Level = {
		BaseXp = 20, -- XP du niveau 1 au niveau 2
		Growth = 1.18,
		MaxCost = 300, -- un niveau ne coûte jamais plus : des points sur chaque planète
	},

	Reach = {
		Pickup = 3.4, -- ramassage des feuilles
		Composter = 7, -- dépôt des feuilles du sac
		Build = 7.2, -- remplissage d'un emplacement fantôme
		Machine = 12, -- pose d'une machine
		Portal = 3.2,
		Merchant = 16,
		-- Marge accordée par le serveur pour le décalage réseau.
		Tolerance = 8,
	},

	DepositPerSecond = 30,
	BuildInterval = 0.18, -- délai minimal entre deux tuiles posées par le joueur
}

return GameConfig
