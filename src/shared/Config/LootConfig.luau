--!strict
-- Raretés, œufs et graines : chances et prix. Les chances sont en pour cent et chaque ligne
-- fait exactement 100 (vérifié par les tests). Une graine a les chances de l'œuf de même rang.
-- Ces chances sont affichées au joueur avant l'achat : les changer ici suffit.

export type Tier = {
	Key: string,
	EggPrice: number,
	SeedPrice: number,
	Odds: { [string]: number },
	Guarantee: string, -- rareté minimale du 20e, 40e… œuf de ce type
	-- Planète à atteindre une fois (gardée au rebirth) pour ouvrir cet œuf et cette graine.
	Planet: number,
}

local tiers: { Tier } = {
	{
		Key = "simple",
		EggPrice = 150,
		SeedPrice = 120,
		Odds = { common = 70, rare = 22, epic = 7, legendary = 1 },
		Guarantee = "rare",
		Planet = 1,
	},
	{
		Key = "golden",
		EggPrice = 1500,
		SeedPrice = 1200,
		Odds = { common = 40, rare = 40, epic = 16, legendary = 3.5, mythic = 0.5 },
		Guarantee = "epic",
		Planet = 2,
	},
	{
		Key = "crystal",
		EggPrice = 12000,
		SeedPrice = 10000,
		Odds = { rare = 50, epic = 33, legendary = 14, mythic = 2.7, celestial = 0.3 },
		Guarantee = "legendary",
		Planet = 3,
	},
	{
		Key = "stellar",
		EggPrice = 90000,
		SeedPrice = 75000,
		Odds = { epic = 55, legendary = 33, mythic = 10, celestial = 2 },
		Guarantee = "mythic",
		Planet = 4,
	},
}

local LootConfig = {
	-- De la plus fréquente à la plus rare.
	Rarities = { "common", "rare", "epic", "legendary", "mythic", "celestial" },
	RarityColors = {
		basic = Color3.fromRGB(235, 235, 235),
		common = Color3.fromRGB(200, 210, 220),
		rare = Color3.fromRGB(80, 160, 255),
		epic = Color3.fromRGB(180, 100, 240),
		legendary = Color3.fromRGB(255, 190, 40),
		mythic = Color3.fromRGB(255, 80, 110),
		celestial = Color3.fromRGB(110, 245, 235),
		-- L'arbre unique est à part : il ne sort ni d'un œuf ni d'une graine en pièces.
		unique = Color3.fromRGB(225, 185, 255),
	} :: { [string]: Color3 },

	Tiers = tiers,
	GuaranteeEvery = 20,
	-- Le tout premier œuf ouvert (une fois par joueur, gardé au rebirth) : au moins cette rareté.
	FirstEggMinimum = "rare",
	-- Bouton « x5 » (touche R) devant une structure : autant d'œufs ouverts ou de graines achetées
	-- d'un coup (payés ensemble).
	Batch = 5,
	-- Pas d'œuf suivant avant ce délai (secondes) : le précédent doit avoir éclos. Un peu moins
	-- que l'animation du client (~1,75 s), qui attend déjà la fin de l'éclosion.
	HatchSeconds = 1.5,

	-- Graine tombée d'un arbre (gratuite). Plus l'arbre est rare ou de haut niveau, plus le
	-- bonus est grand : le poids de la graine de rang r est multiplié par (1 + bonus)^(r - 1).
	Drop = {
		Chance = 0.001, -- 0,1 % à chaque feuille qui tombe
		Weights = { simple = 90, golden = 8, crystal = 1.8, stellar = 0.2 } :: { [string]: number },
		RarityBonus = {
			basic = 0,
			common = 0.1,
			rare = 0.3,
			epic = 0.6,
			legendary = 1,
			mythic = 1.5,
			celestial = 2.2,
			unique = 2.2, -- les mêmes graines qu'un céleste, deux fois plus souvent
		} :: { [string]: number },
		LevelsPerBonus = 50, -- niveaux qui ajoutent 1 au bonus
	},
}

return LootConfig
