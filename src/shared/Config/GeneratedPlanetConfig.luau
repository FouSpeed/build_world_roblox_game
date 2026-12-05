--!strict
-- Les planètes générées, la 6 et toutes les suivantes. Le numéro d'une planète décide de son
-- nom, de son apparence et de son atout : elle est la même pour tous les joueurs.

local GeneratedPlanetConfig = {
	First = 6, -- numéro de la première planète générée
	Family = "stardust",

	-- Durée de construction visée, en minutes : elle monte à chaque planète puis ne bouge plus.
	FirstMinutes = 85,
	MinutesPerPlanet = 5,
	MaxMinutes = 120,
	-- Feuilles par bloc : à la planète 6, puis en plus à chaque planète, d'abord vite (la durée
	-- monte et le joueur gagne en puissance), puis moins quand la durée ne bouge plus. Réglé sur
	-- des parties simulées (tests/PaceTests).
	FirstLeaves = 22,
	LeavesPerPlanet = 11,
	LeavesPerPlanetAfter = 6,

	-- L'atout : un par planète, valable sur elle seule. Voir PlanetCatalog.boost.
	PerkBonus = 0.25,
	Perks = { "coins", "recycle", "build", "seeds", "resource" },

	-- Chaque planète pioche séparément une forme dans chaque liste. La Terre et la Roche n'ont
	-- ni motifs au sol ni particules.
	Trees = { "earth", "desert", "ocean", "lava", "cosmic" },
	Grounds = { "desert", "ocean", "lava", "cosmic" },
	Machines = { "earth", "rock", "desert", "ocean", "lava", "cosmic" },
	Airs = { "desert", "ocean", "lava", "cosmic" },

	-- Teintes féériques (de 0 à 1) : violet, turquoise, rose, vert menthe, bleu, or. Le sol les
	-- parcourt dans cet ordre, pour que deux planètes qui se suivent diffèrent.
	Hues = { 0.76, 0.5, 0.92, 0.41, 0.6, 0.12 },

	-- Les planètes à thème (docs/a-ameliorer.md, point 5) : sol, arbre, particules, couleurs et
	-- créatures à elles. Le nom et l'atout restent ceux du tirage.
	Themes = {
		[6] = {
			Look = "candy",
			Colors = {
				TileLight = Color3.fromRGB(255, 236, 214),
				TileDark = Color3.fromRGB(255, 160, 196),
				Side = Color3.fromRGB(132, 82, 62),
				Core = Color3.fromRGB(214, 48, 110),
				Trunk = Color3.fromRGB(248, 244, 240),
				Foliage = Color3.fromRGB(255, 105, 168),
				Leaf = Color3.fromRGB(88, 222, 196),
				Detail = Color3.fromRGB(110, 214, 255),
				DetailAlt = Color3.fromRGB(255, 214, 70),
			},
		},
		-- Champignons géants, façon conte joyeux, sur un sol lilas (le vert rappelait la Terre).
		[7] = {
			Look = "mushroom",
			Colors = {
				TileLight = Color3.fromRGB(208, 180, 240),
				TileDark = Color3.fromRGB(180, 148, 224),
				Side = Color3.fromRGB(112, 82, 126),
				Core = Color3.fromRGB(150, 96, 178),
				Trunk = Color3.fromRGB(244, 232, 204),
				Foliage = Color3.fromRGB(222, 48, 42),
				Leaf = Color3.fromRGB(246, 150, 46),
				Detail = Color3.fromRGB(236, 218, 255),
				DetailAlt = Color3.fromRGB(255, 238, 192),
			},
		},
		-- Cristal : un glacier de gemmes, blanc nacré et turquoise pâle, fleuri de rose.
		[8] = {
			Look = "crystal",
			Colors = {
				TileLight = Color3.fromRGB(212, 246, 244),
				TileDark = Color3.fromRGB(160, 222, 226),
				Side = Color3.fromRGB(78, 146, 164),
				Core = Color3.fromRGB(48, 112, 142),
				Trunk = Color3.fromRGB(236, 236, 248),
				Foliage = Color3.fromRGB(52, 204, 206),
				Leaf = Color3.fromRGB(240, 76, 162),
				Detail = Color3.fromRGB(255, 164, 214),
				DetailAlt = Color3.fromRGB(110, 216, 226),
			},
		},
		-- Nuages au coucher du soleil : un sol abricot et pêche, des ombres mauves, des reflets
		-- d'or (plus rosé que le sable du Désert, plus chaud que la Bonbon).
		[9] = {
			Look = "cloud",
			Colors = {
				TileLight = Color3.fromRGB(255, 216, 182),
				TileDark = Color3.fromRGB(244, 180, 168),
				Side = Color3.fromRGB(190, 128, 158),
				Core = Color3.fromRGB(124, 76, 130),
				Trunk = Color3.fromRGB(146, 100, 138),
				Foliage = Color3.fromRGB(255, 244, 236),
				Leaf = Color3.fromRGB(255, 192, 56),
				Detail = Color3.fromRGB(255, 160, 122),
				DetailAlt = Color3.fromRGB(255, 226, 118),
			},
		},
		-- Jouets : un coffre à jouets, tapis de jeu en damier jaune et bleu vif, rouge et vert en
		-- touches, plastique brillant (aucune autre planète n'a ces couleurs primaires).
		[10] = {
			Look = "toy",
			Colors = {
				TileLight = Color3.fromRGB(255, 208, 62),
				TileDark = Color3.fromRGB(62, 136, 232),
				Side = Color3.fromRGB(222, 58, 54),
				Core = Color3.fromRGB(42, 62, 142),
				Trunk = Color3.fromRGB(228, 60, 56),
				Foliage = Color3.fromRGB(72, 198, 92),
				Leaf = Color3.fromRGB(255, 128, 36),
				Detail = Color3.fromRGB(232, 52, 60),
				DetailAlt = Color3.fromRGB(62, 200, 112),
			},
		},
	} :: { [number]: { Look: string, Colors: { [string]: Color3 } } },

	-- Le nom : un début, une fin et le numéro (« Zorvia 6 »), le même dans toutes les langues.
	NameStarts = {
		"Zor", "Lum", "Nov", "Kal", "Myr", "Pix", "Orb", "Vel", "Quin", "Tib",
		"Flo", "Gal", "Rub", "Sol", "Bri", "Cri", "Dor", "Elu", "Nim", "Vex",
	},
	NameEnds = { "via", "ka", "mari", "lon", "dia", "nella", "ro", "tis", "lia", "sine", "mia", "toria" },
}

return GeneratedPlanetConfig
