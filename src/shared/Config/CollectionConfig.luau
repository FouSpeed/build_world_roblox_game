--!strict
-- Le carnet de collection (chantier 5 de la sortie, bouton 📖) : une page par sorte de
-- trouvaille. Une page complète se « prend » une fois et donne `Bonus` de pièces en plus, pour
-- toujours (gardé au rebirth, comme le carnet lui-même).

local CollectionConfig = {
	-- Dans l'ordre des onglets. `Icon` : l'image de l'onglet.
	Pages = {
		{ Key = "animals", Icon = "🐾" }, -- les 12 animaux (rôle × rareté), sortis d'un œuf ou achetés
		{ Key = "trees", Icon = "🌳" }, -- les arbres de commun à céleste, plantés ou rangés
		{ Key = "creatures", Icon = "🦋" }, -- les 12 sortes de créatures attrapées
		{ Key = "golden", Icon = "⭐" }, -- chaque sorte attrapée dorée
		{ Key = "rainbow", Icon = "🌈" }, -- chaque sorte attrapée arc-en-ciel
	},
	Bonus = 0.1, -- +10 % de pièces par page prise
	-- Secondes entre deux relevés du carnet pendant la partie.
	CheckSeconds = 1,
}

return CollectionConfig
