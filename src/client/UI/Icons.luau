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
	-- Le Sommaire (à envoyer).
	guide = 0,
	seed = 0,
	composter = 0,
	planet = 0,
	egg = 0,
	creature = 0,
	relic = 0,
	pedestal = 0,
	comet = 0,
	trophy = 0,
	favorite = 0,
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
} :: { [string]: string }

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
