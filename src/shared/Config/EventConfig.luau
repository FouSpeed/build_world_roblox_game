--!strict
-- Les événements des planètes (point 6) : chaque joueur a les siens. Un événement arrive sur sa
-- planète en cours ou sur une planète terminée ; il a `Arrive` secondes pour s'y rendre, puis
-- l'événement commence. Le rater ne coûte rien.

local EventConfig = {
	-- Les planètes qui ont des événements, avec leur boss et leur happening à elles : Terre, Roche
	-- et Désert pour l'instant.
	Planets = {
		[1] = { Boss = "mole", Happening = "wind" },
		[2] = { Boss = "golem", Happening = "geodes" },
		[3] = { Boss = "scorpion", Happening = "treasure" },
	} :: { [number]: { Boss: string, Happening: string } },

	FirstMin = 120, -- secondes avant le premier d'une session
	FirstMax = 180,
	IntervalMin = 300, -- puis entre la fin d'un événement et le suivant
	IntervalMax = 600,
	Retry = 30, -- aucune planète prête : nouvel essai
	Arrive = 60, -- secondes pour se rendre sur place
	MinPlayTime = 150, -- pas d'événement pendant les tout premiers pas
	MinTiles = 30, -- cases posées pour qu'il ait lieu sur la planète en cours

	-- Les mêmes réglages pour tous les boss.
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

	-- Les happenings. `Total` objets à prendre en `Duration` secondes ; `Value` : pièces de chacun,
	-- et `AllBonus` la prime si tous sont pris (en créatures normales). `TapReach` : portée d'un
	-- appui, en studs.
	Wind = {
		Duration = 40,
		Total = 20, -- feuilles
		Every = 1.5, -- secondes entre deux feuilles
		Fall = 6, -- secondes de chute
		Rest = 1.5, -- puis au sol avant de disparaître
		Height = 14,
		MinDistance = 4,
		MaxDistance = 16,
		LowShare = 0.55, -- en marchant dessous, on l'attrape après cette part de la chute
		TouchReach = 5,
		TapReach = 20,
		Value = 2,
		AllBonus = 20,
	},

	Geodes = {
		Duration = 45,
		Total = 8, -- géodes à casser
		Every = 0.4, -- secondes entre deux géodes qui sortent
		Hits = 4, -- coups de pioche pour en ouvrir une
		MinDistance = 5,
		MaxDistance = 18,
		Room = 5, -- studs entre deux géodes, quand c'est possible
		TapReach = 14,
		Value = 5,
		AllBonus = 20,
	},

	Treasure = {
		Duration = 75,
		Total = 4, -- trésors, cachés un par un
		Hits = 3, -- coups de pelle une fois la croix trouvée
		MinDistance = 14, -- où il est caché, par rapport au joueur
		MaxDistance = 36,
		FindReach = 5, -- la croix apparaît quand le joueur passe aussi près
		-- Chaud ou froid : à moins de ces distances, de « tiède » à « brûlant ».
		Warm = { 24, 16, 10 },
		TapReach = 14,
		Value = 10,
		AllBonus = 20,
	},
}

return EventConfig
