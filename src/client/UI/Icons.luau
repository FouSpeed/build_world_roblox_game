--!strict
-- Les icônes de l'interface : des images blanches avec une légère ombre (fabriquées par
-- assets/icons/make_icons.py, envoyées sur Roblox), teintées au besoin par ImageColor3.
-- Tant qu'une image n'a pas de numéro (0), son emoji la remplace.

local Icons = {}

-- Numéros des images sur Roblox (Creator Store, type Image).
-- Envoyées le 02/12/2026, toutes acceptées.
Icons.ids = {
	store = 71973889071473,
	auto = 117672773943754,
	auto_locked = 103955690719928,
	daily = 80910744485375,
	book = 133241319907856,
	stats = 81922309932962,
	machines = 134127460431345,
	trees = 98074691194939,
	animals = 115196120572177,
	skills = 134930565394960,
	rebirth = 108062286690639,
	reborn = 111999542891599,
	settings = 127358522834758,
	coins = 118923806262415,
	leaves = 103094300898958,
	blocks = 132961256079939,
	stardust = 97296855769443,
	-- La barre des bonus.
	friends = 112827513273388,
	boost = 88767142796984,
	goldRain = 109836160804337,
	pickup = 86046185996873,
	offline = 117982310432308,
	bigCreatures = 125130742420396,
	-- Le Sommaire (envoyées le 04/12/2026).
	guide = 129815414269372,
	seed = 115383542275518,
	composter = 110339856340684,
	planet = 136734561894704,
	egg = 71560465412045,
	creature = 107855367029216,
	relic = 132604898208462,
	pedestal = 139349603833259,
	comet = 127643083307414,
	trophy = 74754829637313,
	favorite = 72814122912942,
	-- Le bouton Voyage (envoyée le 04/12/2026).
	travel = 131092684278755,
} :: { [string]: number }

Icons.emoji = {
	store = "🛒",
	auto = "🤖",
	auto_locked = "🔒",
	daily = "🎁",
	book = "📖",
	stats = "📊",
	machines = "🏭",
	trees = "🌳",
	animals = "🐾",
	skills = "⭐",
	rebirth = "🚀",
	reborn = "♻️",
	settings = "⚙️",
	coins = "🪙",
	leaves = "🍂",
	blocks = "🧱",
	stardust = "✨",
	friends = "👥",
	boost = "⚡",
	goldRain = "🌟",
	pickup = "✋",
	offline = "🌙",
	bigCreatures = "🦖",
	guide = "📋",
	seed = "🌰",
	composter = "♻️",
	planet = "🪐",
	egg = "🥚",
	creature = "🦋",
	relic = "🏺",
	pedestal = "🏛️",
	comet = "☄️",
	trophy = "🏆",
	favorite = "👍",
	travel = "🌀",
} :: { [string]: string }

-- La planche des dessins de l'Index (assets/icons/make_index.py), envoyée le 04/12/2026 :
-- 8 cases de 128 par ligne, dans l'ordre de `Collection.cell`.
local SHEET = "rbxassetid://135589507787236"
local SHEET_COLUMNS, SHEET_CELL = 8, 128

-- Montre dans `image` la case `cell` de la planche.
function Icons.drawing(image: ImageLabel, cell: number)
	image.Image = SHEET
	image.ImageRectOffset = Vector2.new(cell % SHEET_COLUMNS, math.floor(cell / SHEET_COLUMNS)) * SHEET_CELL
	image.ImageRectSize = Vector2.one * SHEET_CELL
end

-- Les trois destinations du voyage (assets/icons/make_travel.py) : une planche de cases de 128,
-- dans cet ordre, envoyée le 04/12/2026.
local TRAVEL_SHEET = "rbxassetid://88837788412225"
local TRAVEL_CELLS: { [string]: number } = { island = 0, observatory = 1, planet = 2 }

-- Montre le dessin de la destination `place`.
function Icons.destination(image: ImageLabel, text: TextLabel, place: string)
	image.Image = TRAVEL_SHEET
	image.ImageRectOffset = Vector2.new(TRAVEL_CELLS[place] * SHEET_CELL, 0)
	image.ImageRectSize = Vector2.one * SHEET_CELL
	image.Size = UDim2.fromScale(0.92, 0.92)
	image.Visible = true
	text.Visible = false
end

-- Les cinq compétences (assets/icons/make_skills.py) : une planche de cases de 128, dans cet
-- ordre, envoyée le 04/12/2026. Vide, un emoji la remplace.
local SKILL_SHEET = "rbxassetid://87318736201665"
local SKILL_CELLS: { [string]: number } =
	{ treeSlots = 0, greenHands = 1, bigBag = 2, fastComposters = 3, fastPlacers = 4 }
local SKILL_EMOJI: { [string]: string } =
	{ treeSlots = "🌳", greenHands = "🖐️", bigBag = "🎒", fastComposters = "♻️", fastPlacers = "🧱" }

-- Montre le dessin de la compétence ; fermée, il devient une silhouette grise.
function Icons.skill(image: ImageLabel, text: TextLabel, key: string, locked: boolean)
	image.Visible = SKILL_SHEET ~= ""
	text.Visible = SKILL_SHEET == ""
	if SKILL_SHEET == "" then
		text.Text = SKILL_EMOJI[key]
		text.TextTransparency = if locked then 0.7 else 0
		return
	end
	image.Image = SKILL_SHEET
	image.ImageRectOffset = Vector2.new(SKILL_CELLS[key] * SHEET_CELL, 0)
	image.ImageRectSize = Vector2.one * SHEET_CELL
	image.ImageColor3 = if locked then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
	image.ImageTransparency = if locked then 0.5 else 0
end

-- L'image de l'icône, ou nil si elle n'est pas encore envoyée.
function Icons.image(name: string): string?
	local id = Icons.ids[name]
	return if id and id > 0 then `rbxassetid://{id}` else nil
end

-- Montre l'icône `name` : l'image si elle existe, sinon l'emoji dans `text`.
function Icons.show(image: ImageLabel, text: TextLabel, name: string)
	local found = Icons.image(name)
	image.Visible = found ~= nil
	image.Image = found or ""
	text.Visible = found == nil
	text.Text = if found then "" else (Icons.emoji[name] or "")
end

return Icons
