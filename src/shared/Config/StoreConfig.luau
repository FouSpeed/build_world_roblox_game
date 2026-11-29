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
	{ Key = "coins", Pass = true, Id = 0, Price = 199 }, -- pièces ×2
	{ Key = "animals", Pass = true, Id = 0, Price = 149 }, -- 2 animaux actifs de plus
	{ Key = "pickup", Pass = true, Id = 0, Price = 99 }, -- ramassage automatique
	{ Key = "offline", Pass = true, Id = 0, Price = 99 }, -- gains hors ligne pendant 12 h
	{ Key = "boost", Pass = false, Id = 0, Price = 49 }, -- production ×2 pendant 30 min
	{ Key = "voidSeed", Pass = false, Id = 0, Price = 79 }, -- graine du vide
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
