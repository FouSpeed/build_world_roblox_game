--!strict
-- Les planètes générées, la 6 et toutes les suivantes. Le numéro d'une planète décide de son
-- nom, de son apparence et de son atout : elle est la même pour tous les joueurs.

local GeneratedPlanetConfig = {
	First = 6, -- numéro de la première planète générée
	Resource = "stardust",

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
	ResourceColor = Color3.fromRGB(255, 232, 130), -- sacs de Poussière d'étoile

	-- Le nom : un début, une fin et le numéro (« Zorvia 6 »), le même dans toutes les langues.
	NameStarts = {
		"Zor", "Lum", "Nov", "Kal", "Myr", "Pix", "Orb", "Vel", "Quin", "Tib",
		"Flo", "Gal", "Rub", "Sol", "Bri", "Cri", "Dor", "Elu", "Nim", "Vex",
	},
	NameEnds = { "via", "ka", "mari", "lon", "dia", "nella", "ro", "tis", "lia", "sine", "mia", "toria" },
}

return GeneratedPlanetConfig
