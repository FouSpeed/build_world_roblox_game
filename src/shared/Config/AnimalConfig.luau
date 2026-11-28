--!strict
-- Les animaux : 18 espèces (une par rôle et par rareté), leur puissance et leur apparence.
-- Une espèce s'appelle "rôle_rareté", par exemple "collector_common".

export type Look = {
	Body: Color3,
	Accent: Color3,
	Size: number,
	Ears: string?, -- "round", "pointed", "long" ou "antenna"
	Extra: string?, -- "shell", "wings", "horn", "tail" ou "crest"
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local looks: { [string]: Look } = {
	-- Ramasseurs : hamster, écureuil, raton laveur, renard, griffon, phénix
	collector_common = { Body = rgb(235, 180, 110), Accent = rgb(255, 240, 220), Size = 1, Ears = "round" },
	collector_rare = { Body = rgb(205, 100, 45), Accent = rgb(245, 205, 150), Size = 1, Ears = "pointed", Extra = "tail" },
	collector_epic = { Body = rgb(125, 125, 140), Accent = rgb(45, 40, 55), Size = 1.1, Ears = "round", Extra = "tail" },
	collector_legendary = { Body = rgb(255, 135, 35), Accent = rgb(255, 255, 255), Size = 1.15, Ears = "pointed", Extra = "tail" },
	collector_mythic = { Body = rgb(225, 170, 70), Accent = rgb(255, 250, 230), Size = 1.25, Ears = "pointed", Extra = "wings" },
	collector_celestial = { Body = rgb(255, 90, 60), Accent = rgb(255, 225, 80), Size = 1.3, Ears = "antenna", Extra = "wings" },
	-- Poseurs : fourmi, castor, taupe, ours, golem, titan
	placer_common = { Body = rgb(165, 60, 50), Accent = rgb(60, 30, 30), Size = 0.9, Ears = "antenna" },
	placer_rare = { Body = rgb(150, 100, 65), Accent = rgb(80, 55, 40), Size = 1, Ears = "round", Extra = "tail" },
	placer_epic = { Body = rgb(95, 75, 95), Accent = rgb(255, 160, 175), Size = 1.1, Ears = "round" },
	placer_legendary = { Body = rgb(120, 80, 50), Accent = rgb(230, 200, 160), Size = 1.35, Ears = "round" },
	placer_mythic = { Body = rgb(150, 155, 170), Accent = rgb(255, 90, 110), Size = 1.35, Extra = "crest" },
	placer_celestial = { Body = rgb(60, 80, 150), Accent = rgb(110, 245, 235), Size = 1.45, Extra = "horn" },
	-- Recycleurs : escargot, grenouille, chèvre, panda, licorne, baleine des étoiles
	recycler_common = { Body = rgb(170, 210, 140), Accent = rgb(180, 120, 80), Size = 0.9, Ears = "antenna", Extra = "shell" },
	recycler_rare = { Body = rgb(80, 190, 80), Accent = rgb(230, 245, 150), Size = 1, Ears = "round" },
	recycler_epic = { Body = rgb(235, 230, 215), Accent = rgb(150, 120, 90), Size = 1.1, Ears = "long", Extra = "horn" },
	recycler_legendary = { Body = rgb(245, 245, 245), Accent = rgb(35, 35, 40), Size = 1.3, Ears = "round" },
	recycler_mythic = { Body = rgb(250, 235, 255), Accent = rgb(255, 120, 200), Size = 1.3, Ears = "pointed", Extra = "horn" },
	recycler_celestial = { Body = rgb(70, 120, 235), Accent = rgb(200, 240, 255), Size = 1.5, Extra = "wings" },
}

local AnimalConfig = {
	Roles = { "collector", "placer", "recycler" },
	MaxActive = 3,
	MaxStars = 3,
	FusionCount = 3, -- animaux identiques nécessaires pour gagner une étoile

	-- Actions par seconde sans étoile : feuilles ramassées, blocs posés ou feuilles recyclées.
	Rates = {
		common = 0.1,
		rare = 0.15,
		epic = 0.22,
		legendary = 0.32,
		mythic = 0.46,
		celestial = 0.65,
	} :: { [string]: number },
	StarBonus = 0.5, -- chaque étoile ajoute 50 % de la puissance de départ

	WalkSpeed = 12, -- studs par seconde
	WanderRadius = 14,
	WanderPause = 1.5, -- secondes d'arrêt entre deux promenades

	Looks = looks,
}

return AnimalConfig
