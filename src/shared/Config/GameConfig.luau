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
		Rate = 0.25,
		RatePerLevel = 0.07,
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
		Rate = 0.18,
		RatePerLevel = 0.07,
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
		-- davantage chaque seconde.
		Kinds = {
			basic = { DropInterval = 1.5, DropRadius = 11, Obstacle = 1.2, CoinsPerSecond = 1 },
		},
		MaxGroundLeaves = 40,
	},

	Bag = {
		BaseCapacity = 20,
		CapacityPerLevel = 10,
		MaxLevel = 10,
		Price = 40,
		PriceGrowth = 1.55,
		RebirthBonus = 0.25, -- +25 % de capacité par renaissance, additionnés
	},

	LeavesPerBlock = 2,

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
