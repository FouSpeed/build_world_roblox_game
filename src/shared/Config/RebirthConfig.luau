--!strict
-- Le rebirth (phase 7) : quand la planète 11 (Nexus) est remplie jusqu'au niveau demandé, le
-- joueur peut repartir de la planète 1, plus fort. Chaque rebirth donne un point à dépenser
-- dans l'arbre de rebirth, sur le panneau de l'île commune (lot 2, chantier 9).
--
-- À ne pas confondre avec le décollage (passer à la planète suivante), que les données
-- appellent encore `rebirths` pour ne pas changer les sauvegardes.

-- Une case de l'arbre. Elle s'achète quand sa case `Parent` est achetée (la racine n'en a pas).
export type Node = {
	Key: string, -- sert aux traductions et à la sauvegarde : ne pas le changer
	Branch: string, -- "root", "speed", "animals", "build", "planet" : couleur et texte
	-- "speed" (part de vitesse), "coins" (part de pièces), "animals" (places d'animaux),
	-- "trees" (places d'arbres), "composters" (composteurs), "buildSpeed" (part de vitesse de
	-- pose des blocs), "buildReach" (studs de portée de pose), "buildCount" (blocs posés en plus
	-- d'un coup)
	Effect: string,
	Value: number,
	Parent: string?,
	Col: number, -- position sur la grille, de 1 à `Columns` (2,5 : entre les colonnes 2 et 3)
	Row: number, -- de 1 à `Rows`
}

local RebirthConfig = {
	-- Niveau de Nexus à remplir pour le rebirth n : 1 pour le premier, puis 5 × (n - 1).
	FirstLevel = 1,
	LevelsPerRebirth = 5,

	-- Bonus permanents de chaque rebirth : vitesse (feuilles, recyclage, animaux) et pièces.
	SpeedBonus = 0.5,
	CoinBonus = 0.5,
	-- Ce que le joueur fait lui-même, à chaque rebirth : il court plus vite (jusqu'au
	-- plafond, pour rester facile à diriger) et vide son sac plus vite.
	WalkBonus = 0.25,
	MaxWalkBonus = 0.5,
	DepositBonus = 0.5,

	-- Les arbres, plantés ou non, ne dépassent jamais cette limite par planète (fluidité).
	MaxTrees = 40,

	-- L'arbre de rebirth : un point par rebirth, une case coûte un point.
	PointsPerRebirth = 1,
	NodePrice = 1,
	-- Une fois toutes les cases prises, chaque point gardé donne cette part de vitesse.
	SpeedPerSparePoint = 0.05,

	-- Grille de l'arbre : la racine en haut, au-dessus des quatre colonnes (une par branche), qui
	-- descendent côte à côte. Pas de forme en moulinet : elle rappelait une croix gammée.
	Columns = 4,
	Rows = 7,
	Tree = {
		{ Key = "root", Branch = "root", Effect = "speed", Value = 0.1, Col = 2.5, Row = 1 },

		-- Vitesse : première colonne.
		{ Key = "speed1", Branch = "speed", Effect = "speed", Value = 0.1, Parent = "root", Col = 1, Row = 2 },
		{ Key = "speed2", Branch = "speed", Effect = "speed", Value = 0.1, Parent = "speed1", Col = 1, Row = 3 },
		{ Key = "coins1", Branch = "speed", Effect = "coins", Value = 0.25, Parent = "speed2", Col = 1, Row = 4 },
		{ Key = "speed3", Branch = "speed", Effect = "speed", Value = 0.1, Parent = "coins1", Col = 1, Row = 5 },
		{ Key = "coins2", Branch = "speed", Effect = "coins", Value = 0.25, Parent = "speed3", Col = 1, Row = 6 },

		-- Animaux : deuxième colonne.
		{ Key = "animals1", Branch = "animals", Effect = "animals", Value = 1, Parent = "root", Col = 2, Row = 2 },
		{ Key = "animals2", Branch = "animals", Effect = "animals", Value = 1, Parent = "animals1", Col = 2, Row = 3 },
		{ Key = "animals3", Branch = "animals", Effect = "animals", Value = 1, Parent = "animals2", Col = 2, Row = 4 },
		{ Key = "animals4", Branch = "animals", Effect = "animals", Value = 1, Parent = "animals3", Col = 2, Row = 5 },
		{ Key = "animals5", Branch = "animals", Effect = "animals", Value = 1, Parent = "animals4", Col = 2, Row = 6 },

		-- Construction : troisième colonne.
		{ Key = "build1", Branch = "build", Effect = "buildSpeed", Value = 0.2, Parent = "root", Col = 3, Row = 2 },
		{ Key = "double", Branch = "build", Effect = "buildCount", Value = 1, Parent = "build1", Col = 3, Row = 3 },
		{ Key = "build2", Branch = "build", Effect = "buildSpeed", Value = 0.2, Parent = "double", Col = 3, Row = 4 },
		{ Key = "reach1", Branch = "build", Effect = "buildReach", Value = 2, Parent = "build2", Col = 3, Row = 5 },
		{ Key = "build3", Branch = "build", Effect = "buildSpeed", Value = 0.2, Parent = "reach1", Col = 3, Row = 6 },
		{ Key = "reach2", Branch = "build", Effect = "buildReach", Value = 2, Parent = "build3", Col = 3, Row = 7 },

		-- Planète : quatrième colonne.
		{ Key = "trees1", Branch = "planet", Effect = "trees", Value = 2, Parent = "root", Col = 4, Row = 2 },
		{ Key = "trees2", Branch = "planet", Effect = "trees", Value = 2, Parent = "trees1", Col = 4, Row = 3 },
		{ Key = "trees3", Branch = "planet", Effect = "trees", Value = 2, Parent = "trees2", Col = 4, Row = 4 },
		{ Key = "composter1", Branch = "planet", Effect = "composters", Value = 1, Parent = "trees3", Col = 4, Row = 5 },
		{ Key = "trees4", Branch = "planet", Effect = "trees", Value = 2, Parent = "composter1", Col = 4, Row = 6 },
		{ Key = "composter2", Branch = "planet", Effect = "composters", Value = 1, Parent = "trees4", Col = 4, Row = 7 },
	} :: { Node },
}

return RebirthConfig
