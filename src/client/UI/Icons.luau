--!strict
-- Les icônes de l'interface : des images blanches avec une légère ombre (fabriquées par
-- assets/icons/make_icons.py, envoyées sur Roblox), teintées au besoin par ImageColor3.
-- Tant qu'une image n'a pas de numéro (0), son emoji la remplace.

local Icons = {}

-- Numéros des images sur Roblox (Creator Store, type Image).
Icons.ids = {
	store = 0,
	auto = 0,
	auto_locked = 0,
	daily = 0,
	book = 0,
	stats = 0,
	machines = 0,
	trees = 0,
	animals = 0,
	skills = 0,
	rebirth = 0,
	reborn = 0,
	settings = 0,
	coins = 0,
	leaves = 0,
	blocks = 0,
	stardust = 0,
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
