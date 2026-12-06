--!strict
-- Les événements des planètes (point 6) : chaque joueur a les siens. Un événement arrive sur sa
-- planète en cours ou sur une planète terminée ; il a `Arrive` secondes pour s'y rendre, puis
-- l'événement commence. Le rater ne coûte rien.

local EventConfig = {
	-- Les planètes qui ont des événements, avec leur boss et leur happening à elles : les neuf
	-- premières pour l'instant.
	Planets = {
		[1] = { Boss = "mole", Happening = "wind" },
		[2] = { Boss = "golem", Happening = "geodes" },
		[3] = { Boss = "scorpion", Happening = "treasure" },
		[4] = { Boss = "kraken", Happening = "tide" },
		[5] = { Boss = "dragon", Happening = "eruption" },
		[6] = { Boss = "gummyking", Happening = "pinata" },
		[7] = { Boss = "toad", Happening = "trampolines" },
		[8] = { Boss = "crystalfox", Happening = "crystals" },
		[9] = { Boss = "stormcloud", Happening = "rings" },
		[10] = { Boss = "robot", Happening = "train" },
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
		Health = 180, -- un coup d'épée en enlève 1
		Duration = 100,
		TapGap = 0.18, -- secondes entre deux coups d'un même joueur
		TapReach = 18, -- portée de l'épée, en studs
		AnimalDamage = 5, -- dégâts par seconde d'un animal : sa vitesse (AnimalConfig.Rates) × ceci
		AnimalCap = 1.5, -- et au plus tant à eux tous : le joueur doit faire le gros du travail
		Moves = 3, -- il replonge sous terre et ressort ailleurs ce nombre de fois
		-- Son attaque : une zone rouge, différente pour chaque boss (voir Game/BossShapes). Si le
		-- joueur y est encore à la fin, il est assommé et le boss reprend de la vie.
		AttackMin = 3, -- secondes entre deux attaques
		AttackMax = 4.5,
		AttackWarn = 1.4, -- le temps de sortir du rond
		AttackRange = 32, -- il n'attaque pas un joueur plus loin que ceci
		Stun = 2.5, -- secondes sans pouvoir frapper
		Heal = 12,
		MinDistance = 8, -- où il sort, par rapport au joueur
		MaxDistance = 16,
		BoardRoom = 12, -- il sort au moins à cette distance du panneau et du portail
		TreeRoom = 7, -- et à celle-ci des arbres et machines, quand c'est possible
		Reward = 40, -- pièces : ce que valent tant de créatures normales
		HelperShare = 0.1, -- un ami gagne, par coup, cette part d'une de ses créatures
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
		Duration = 70,
		Total = 8, -- géodes à casser
		Every = 0.4, -- secondes entre deux géodes qui sortent
		Hits = 4, -- coups de pioche pour en ouvrir une
		MinDistance = 10,
		MaxDistance = 34,
		Room = 14, -- studs entre deux géodes, quand c'est possible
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
		FindReach = 6, -- la croix apparaît quand le joueur passe aussi près
		-- Une flèche montre le chemin, et « chaud ou froid » dit à quelle distance : à moins de ces
		-- distances, de « tiède » à « brûlant ».
		Warm = { 24, 16, 10 },
		TapReach = 14,
		Value = 10,
		AllBonus = 20,
	},

	-- La marée : la mer monte, puis se retire en laissant des coquillages à ramasser avant la
	-- vague suivante.
	Tide = {
		Duration = 75,
		Total = 20, -- coquillages
		PerWave = 5,
		Rise = 3, -- secondes avant que la mer se retire la première fois
		Low = 12, -- secondes à marée basse
		High = 4, -- secondes sous la vague
		MinDistance = 6,
		MaxDistance = 22,
		Room = 6, -- studs entre deux coquillages, quand c'est possible
		TouchReach = 4,
		TapReach = 16,
		Value = 2,
		AllBonus = 20,
	},

	-- L'éruption : un volcan sort de terre et crache des pépites à ramasser, et des rochers brûlants
	-- sur le joueur (rond rouge). Pris dessous, il est assommé et ne ramasse plus un moment.
	Eruption = {
		Duration = 55,
		Total = 20, -- pépites
		Every = 1.8, -- secondes entre deux pépites
		Fall = 1.8, -- secondes de vol
		Rest = 6, -- puis au sol avant de refroidir
		MinDistance = 4,
		MaxDistance = 16,
		VolcanoMin = 14, -- où sort le volcan, par rapport au joueur
		VolcanoMax = 22,
		VolcanoRoom = 8, -- les pépites ne tombent pas dessus
		TouchReach = 4,
		TapReach = 16,
		Value = 2,
		AllBonus = 20,
		RockEvery = 4, -- secondes entre deux rochers
		RockWarn = 1.6, -- le temps de sortir du rond
		RockRadius = 5,
		Stun = 2,
	},

	-- La piñata : suspendue entre deux sucres d'orge. Tapée au bâton, elle lâche des bonbons à
	-- ramasser, puis réapparaît ailleurs ; la dernière fois, elle disparaît.
	Pinata = {
		Duration = 75,
		Total = 24, -- bonbons, lâchés en `Stages` fois
		Stages = 4,
		Hits = 8, -- coups de bâton pour faire pleuvoir les bonbons
		MinDistance = 10, -- où elle pend, par rapport au joueur
		MaxDistance = 16,
		MinCandy = 4, -- où retombent les bonbons, par rapport à elle
		MaxCandy = 11,
		Room = 3, -- studs entre deux bonbons, quand c'est possible
		Fall = 0.9, -- secondes de vol
		Rest = 12, -- puis au sol avant de disparaître
		TouchReach = 4,
		TapReach = 18, -- portée du bâton et d'un appui
		Value = 2,
		AllBonus = 20,
	},

	-- Les trampolines : des champignons rebondissants sortent du sol, une étoile au-dessus de chacun.
	-- Marcher dessus fait rebondir jusqu'à elle ; le champignon rentre ensuite sous terre.
	Trampolines = {
		Duration = 70,
		Total = 20, -- étoiles
		Every = 2, -- secondes entre deux champignons (aussitôt s'il n'en reste aucun)
		Grow = 0.4, -- le temps de sortir de terre
		Rest = 9, -- puis il rentre, l'étoile perdue
		MinDistance = 6,
		MaxDistance = 20,
		Room = 8, -- studs entre deux champignons, quand c'est possible
		TouchReach = 3,
		-- Le client fait rebondir d'un peu plus loin : il est en avance sur le serveur, le rebond
		-- ne doit pas manquer.
		BounceReach = 3.5,
		Bounce = 9, -- hauteur du rebond, en studs
		TapReach = 5, -- un ami attrape l'étoile en appuyant, une fois sur le champignon
		Value = 2,
		AllBonus = 20,
	},

	-- Les cristaux chantants : quatre cristaux en cercle jouent une mélodie, qu'il faut rejouer en
	-- appuyant sur eux dans le même ordre. Chaque manche ajoute une note ; une erreur la fait
	-- rejouer. `Total` : les notes de toutes les manches (3, 4, 5, puis 6), payées par manche réussie.
	Crystals = {
		Duration = 80,
		Total = 18,
		Rounds = 4,
		FirstLength = 3, -- notes de la première manche
		Count = 4, -- cristaux
		Radius = 7, -- studs entre le milieu du cercle et chaque cristal
		MinDistance = 8, -- où se met le cercle, par rapport au joueur
		MaxDistance = 14,
		Pause = 1.3, -- secondes avant que la mélodie commence
		NoteEvery = 0.75, -- secondes entre deux notes
		Tail = 0.6, -- après la dernière note, avant « à toi »
		TapReach = 22, -- portée d'un appui
		Pitches = { 0.8, 1, 1.26, 1.5 }, -- la hauteur du son de chaque cristal
		Value = 2,
		AllBonus = 20,
	},

	-- La course d'anneaux : des anneaux dorés flottent l'un après l'autre, à traverser dans l'ordre
	-- en courant. Seul le premier (grand, avec un rayon de lumière) compte ; le suivant s'annonce
	-- en transparence. Chaque anneau pris rajoute du temps (`TimeBonus`, jusqu'à `MaxTime`).
	Rings = {
		Duration = 35, -- secondes au départ
		TimeBonus = 2,
		MaxTime = 45,
		Total = 10, -- anneaux
		MinDistance = 22, -- entre un anneau et le suivant
		MaxDistance = 38,
		TouchReach = 4.5, -- il suffit de passer aussi près
		TapReach = 0, -- on ne les prend pas à distance
		Value = 4,
		AllBonus = 20,
	},

	-- Le train jouet : il tourne sur un rail rond et, toutes les `Every` secondes, un de ses wagons
	-- lance un jouet qui retombe à `MinThrow`..`MaxThrow` studs de lui. Il faut courir le ramasser
	-- avant qu'il disparaisse. Le rail, la vitesse et l'écart entre wagons sont les mêmes pour le
	-- serveur et le client (Game/TrainTrack).
	Train = {
		Duration = 40,
		Wagons = 4, -- la locomotive et trois wagons ; seuls les wagons lancent des jouets
		Total = 12, -- jouets en tout
		Every = 2, -- secondes entre deux jouets lancés
		Fall = 1.1, -- secondes de vol
		Rest = 6, -- puis au sol avant de disparaître
		Radius = 15, -- studs : le rond du rail
		Speed = 0.8, -- radians par seconde : 12 studs par seconde sur le rail
		Spacing = 0.5, -- radians entre deux wagons
		MinDistance = 12, -- où est le centre du rail, par rapport au joueur
		MaxDistance = 22,
		MinThrow = 7, -- où le jouet retombe, par rapport au wagon
		MaxThrow = 15,
		TouchReach = 4,
		TapReach = 0, -- on ne les prend pas à distance
		Value = 3,
		AllBonus = 20,
	},
}

return EventConfig
