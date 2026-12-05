--!strict
-- Les événements des planètes (point 6) : chaque joueur a les siens. Un événement arrive sur sa
-- planète en cours ou sur une planète terminée ; il a `Arrive` secondes pour s'y rendre, puis
-- l'événement commence. Le rater ne coûte rien.

local EventConfig = {
	-- Les planètes qui ont des événements, avec leur boss et leur happening à elles. Pilote : la
	-- Terre seulement.
	Planets = {
		[1] = { Boss = "mole", Happening = "wind" },
	} :: { [number]: { Boss: string, Happening: string } },

	FirstMin = 120, -- secondes avant le premier d'une session
	FirstMax = 180,
	IntervalMin = 300, -- puis entre la fin d'un événement et le suivant
	IntervalMax = 600,
	Retry = 30, -- aucune planète prête : nouvel essai
	Arrive = 60, -- secondes pour se rendre sur place
	MinPlayTime = 150, -- pas d'événement pendant les tout premiers pas
	MinTiles = 30, -- cases posées pour qu'il ait lieu sur la planète en cours

	Boss = {
		Health = 60, -- un coup d'épée en enlève 1
		Duration = 90,
		TapGap = 0.18, -- secondes entre deux coups d'un même joueur
		TapReach = 18, -- portée de l'épée, en studs
		AnimalDamage = 5, -- dégâts par seconde d'un animal : sa vitesse (AnimalConfig.Rates) × ceci
		Moves = 2, -- il replonge sous terre et ressort ailleurs ce nombre de fois
		MinDistance = 8, -- où il sort, par rapport au joueur
		MaxDistance = 16,
		BoardRoom = 12, -- il sort au moins à cette distance du panneau et du portail
		TreeRoom = 7, -- et à celle-ci des arbres et machines, quand c'est possible
		Reward = 40, -- pièces : ce que valent tant de créatures normales
		HelperShare = 0.25, -- un ami gagne, par coup, cette part d'une de ses créatures
	},

	Wind = {
		Duration = 40,
		Leaves = 20,
		Every = 1.5, -- secondes entre deux feuilles
		Fall = 6, -- secondes de chute
		Rest = 1.5, -- puis au sol avant de disparaître
		Height = 14,
		MinDistance = 4,
		MaxDistance = 16,
		LowShare = 0.55, -- en marchant dessous, on l'attrape après cette part de la chute
		TouchReach = 5,
		TapReach = 20,
		Value = 2, -- pièces d'une feuille, en créatures normales
		AllBonus = 20, -- prime si toutes les feuilles sont attrapées
	},
}

return EventConfig
