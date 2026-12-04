--!strict
-- La boutique Robux : les articles, leurs identifiants et leurs effets.
--
-- À REMPLIR : `Id` est l'identifiant de l'article créé sur create.roblox.com (le jeu,
-- Monetization, puis Passes ou Developer Products, menu « ⋯ », « Copy Asset ID »). Un article
-- à 0 est affiché « bientôt » et ne peut pas être acheté. `Price` est le prix prévu, pour
-- mémoire : le prix demandé est celui réglé sur Roblox, et c'est lui que la boutique affiche.

export type Item = {
	Key: string,
	Pass: boolean, -- vrai : pass permanent (Game Pass) ; faux : produit développeur
	Id: number,
	Price: number,
}

local items: { Item } = {
	{ Key = "coins", Pass = true, Id = 2108375866, Price = 199 }, -- pièces ×2
	{ Key = "animals", Pass = true, Id = 2109562785, Price = 149 }, -- 2 animaux actifs de plus
	{ Key = "bigCreatures", Pass = true, Id = 2104662311, Price = 149 }, -- grosses créatures
	{ Key = "pickup", Pass = true, Id = 2104236370, Price = 99 }, -- ramassage automatique
	{ Key = "offline", Pass = true, Id = 2108363799, Price = 99 }, -- gains hors ligne pendant 12 h
	{ Key = "seedMax", Pass = true, Id = 2109466848, Price = 99 }, -- bouton « Max » des graines
	{ Key = "autoEggs", Pass = true, Id = 2107481977, Price = 99 }, -- ouverture automatique des œufs
	{ Key = "auto", Pass = true, Id = 2111436819, Price = 149 }, -- mode Auto complet (blocs, feuilles, tout)
	{ Key = "boost", Pass = false, Id = 3738994065, Price = 49 }, -- production ×2 pendant 30 min
	{ Key = "goldRain", Pass = false, Id = 3738994136, Price = 99 }, -- pluie dorée pour tout le serveur
	{ Key = "voidSeed", Pass = false, Id = 3738994154, Price = 79 }, -- graine du vide
}

local StoreConfig = {
	Items = items,

	-- Effets des pass
	CoinFactor = 2,
	ExtraAnimals = 2,
	ReachFactor = 3, -- rayon dans lequel le joueur attire feuilles et ressources
	OfflineSeconds = 12 * 3600,

	-- Le boost double la production ; son temps ne s'écoule qu'en jeu et les achats
	-- s'additionnent.
	Boost = {
		Factor = 2,
		Seconds = 30 * 60,
	},

	-- Pass « grosses créatures » : sur l'île de qui l'a, la taille d'une créature est tirée
	-- `Rolls` fois et la plus grosse est gardée (×2 1 fois sur 50 au lieu de 100). Elles
	-- comptent dans les records de la semaine.
	BigCreatures = {
		Rolls = 2,
	},

	-- Pluie dorée : pendant `Seconds`, sur toutes les îles du serveur, chaque créature qui
	-- apparaît est dorée, et `RainbowChance` d'entre elles arc-en-ciel. Un nouvel achat ajoute
	-- `Seconds`. Le temps est celui du serveur : il s'écoule même si l'acheteur part.
	GoldRain = {
		Seconds = 3 * 60,
		RainbowChance = 0.1,
	},

	-- Articles au résultat tiré au hasard, ou qui ne servent qu'à des tirages (œufs et graines) :
	-- retirés pour les joueurs concernés par les règles Roblox sur l'aléatoire.
	Random = { voidSeed = true, goldRain = true, seedMax = true, autoEggs = true } :: { [string]: boolean },

	-- Achats que « Max » ne répète que pour qui possède ce pass (les autres « Max » sont libres).
	MaxPasses = { buySeed = "seedMax" } :: { [string]: string },

	-- La graine du vide : chances en pour cent, total 100, affichées avant l'achat. Aucune
	-- amélioration ne les change.
	VoidSeed = {
		Key = "void",
		Odds = {
			{ kind = "legendary", chance = 55 },
			{ kind = "mythic", chance = 33 },
			{ kind = "celestial", chance = 10 },
			{ kind = "unique", chance = 2 },
		},
	},
}

return StoreConfig
