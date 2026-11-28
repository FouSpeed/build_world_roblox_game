--!strict
-- Tous les textes affichés au joueur. Les scripts ne manipulent que des clés.
-- Les valeurs entre accolades sont remplacées : Locale.text("hud.level", { n = 3 }).

local fr: { [string]: string } = {
	["planet.earth"] = "Terre",
	["planet.rock"] = "Roche",
	["hud.progress"] = "{planet} : {percent} %",
	["hud.level"] = "Niveau {n}",
	["hud.crystals"] = "Cristaux : {n}",
	["hud.coins"] = "Pièces",
	["hud.leaves"] = "Feuilles",
	["hud.blocks"] = "Blocs",
	["button.machines"] = "Machines",
	["button.rebirth"] = "Renaître",
	["button.place"] = "Poser ici",
	["button.cancel"] = "Annuler",
	["button.pickup"] = "Reprendre",
	["button.put"] = "Placer",
	["button.close"] = "Fermer",
	["button.buy"] = "Acheter",
	["button.upgrade"] = "Améliorer",
	["button.max"] = "Maximum",
	["button.shop"] = "Boutique",
	["button.confirm"] = "Oui, renaître",
	["button.later"] = "Pas encore",
	["price"] = "{n} pièces",
	["machine.basic.earth"] = "Composteur",
	["machine.basic.rock"] = "Broyeur à roche",
	["machine.composter.earth"] = "Composteur auto",
	["machine.composter.rock"] = "Broyeur auto",
	["machine.collector"] = "Ramasseur",
	["machine.placer"] = "Poseur de blocs",
	["machine.basic.desc"] = "Apporte-lui tes feuilles : il en fait des blocs.",
	["machine.composter.desc"] = "Transforme plus de feuilles en blocs.",
	["machine.collector.desc"] = "Ramasse les feuilles autour de lui.",
	["machine.placer.desc"] = "Pose des blocs tout seul.",
	["machine.level"] = "Niveau {n}",
	["machine.queue"] = "En attente : {n}",
	["shop.title"] = "Marchand",
	["shop.bag"] = "Sac à feuilles",
	["shop.bag.desc"] = "Capacité : {now} → {next}",
	["shop.bag.max"] = "Capacité : {now}",
	["shop.owned"] = "Possédés : {n}/{max}",
	["shop.upgrade"] = "{name} (niveau {level})",
	["shop.section.buy"] = "Nouvelles machines",
	["shop.section.upgrade"] = "Améliorations",
	["menu.title"] = "Mes machines",
	["menu.empty"] = "Achète des machines chez le marchand de l'île.",
	["menu.stored"] = "Dans ton sac à machines",
	["menu.placed"] = "Déjà placée",
	["rebirth.title"] = "Renaître ?",
	["rebirth.body"] = "Tu pars sur la planète {planet}.\nTu gardes ton niveau et gagnes 1 cristal : plus de pièces et de vitesse.\nPièces, blocs, feuilles et machines repartent à zéro.\nTon sac gagne 25 % de capacité.",
	["notice.bagFull"] = "Sac plein ! Va au composteur.",
	["notice.coins"] = "Pas assez de pièces.",
	["notice.far"] = "Trop loin.",
	["notice.tile"] = "Impossible de poser ici.",
	["notice.maxOwned"] = "Tu en as déjà le maximum.",
	["notice.bought"] = "{name} acheté ! Place-le sur ta planète.",
	["notice.upgraded"] = "Amélioration réussie !",
	["notice.planetDone"] = "Planète terminée ! Bravo !",
	["notice.comingSoon"] = "Planète suivante : bientôt disponible !",
	["notice.rebirth"] = "Bienvenue sur ta nouvelle planète !",
	["notice.loadFailed"] = "Impossible de charger ta partie. Reviens dans un instant.",
	["notice.serverFull"] = "Ce serveur est complet.",
	["tutorial.collect"] = "Marche sur les feuilles",
	["tutorial.deposit"] = "Va au composteur",
	["tutorial.build"] = "Remplis une case vide",
	["tutorial.earn"] = "Ton arbre rapporte des pièces : {coins}/{price}",
	["tree.income"] = "Pièces : +{n}/s",
	["tutorial.portal"] = "Prends le portail",
	["tutorial.buy"] = "Achète une machine",
	["tutorial.home"] = "Retourne sur ta planète",
	["tutorial.place"] = "Ouvre « Machines » et place-la",
	["sign.merchant"] = "Marchand",
	["sign.toIsland"] = "Vers l'île",
	["sign.myPlanet"] = "Ma planète",
	["sign.playerPlanet"] = "Planète de {name}",
	["sign.free"] = "Libre",
	["prompt.shop"] = "Voir les machines",
}

local en: { [string]: string } = {
	["planet.earth"] = "Earth",
	["planet.rock"] = "Rock",
	["hud.progress"] = "{planet}: {percent}%",
	["hud.level"] = "Level {n}",
	["hud.crystals"] = "Crystals: {n}",
	["hud.coins"] = "Coins",
	["hud.leaves"] = "Leaves",
	["hud.blocks"] = "Blocks",
	["button.machines"] = "Machines",
	["button.rebirth"] = "Rebirth",
	["button.place"] = "Place here",
	["button.cancel"] = "Cancel",
	["button.pickup"] = "Pick up",
	["button.put"] = "Place",
	["button.close"] = "Close",
	["button.buy"] = "Buy",
	["button.upgrade"] = "Upgrade",
	["button.max"] = "Max",
	["button.shop"] = "Shop",
	["button.confirm"] = "Yes, rebirth",
	["button.later"] = "Not yet",
	["price"] = "{n} coins",
	["machine.basic.earth"] = "Composter",
	["machine.basic.rock"] = "Rock crusher",
	["machine.composter.earth"] = "Auto composter",
	["machine.composter.rock"] = "Auto crusher",
	["machine.collector"] = "Collector",
	["machine.placer"] = "Block placer",
	["machine.basic.desc"] = "Bring it your leaves: it makes blocks.",
	["machine.composter.desc"] = "Turns more leaves into blocks.",
	["machine.collector.desc"] = "Collects nearby leaves.",
	["machine.placer.desc"] = "Places blocks by itself.",
	["machine.level"] = "Level {n}",
	["machine.queue"] = "Waiting: {n}",
	["shop.title"] = "Merchant",
	["shop.bag"] = "Leaf bag",
	["shop.bag.desc"] = "Capacity: {now} → {next}",
	["shop.bag.max"] = "Capacity: {now}",
	["shop.owned"] = "Owned: {n}/{max}",
	["shop.upgrade"] = "{name} (level {level})",
	["shop.section.buy"] = "New machines",
	["shop.section.upgrade"] = "Upgrades",
	["menu.title"] = "My machines",
	["menu.empty"] = "Buy machines from the merchant on the island.",
	["menu.stored"] = "In your machine bag",
	["menu.placed"] = "Already placed",
	["rebirth.title"] = "Rebirth?",
	["rebirth.body"] = "You are going to the {planet} planet.\nYou keep your level and earn 1 crystal: more coins and speed.\nCoins, blocks, leaves and machines start over.\nYour bag gets 25% more room.",
	["notice.bagFull"] = "Bag full! Go to the composter.",
	["notice.coins"] = "Not enough coins.",
	["notice.far"] = "Too far.",
	["notice.tile"] = "You can't place it here.",
	["notice.maxOwned"] = "You already have the maximum.",
	["notice.bought"] = "{name} bought! Place it on your planet.",
	["notice.upgraded"] = "Upgrade done!",
	["notice.planetDone"] = "Planet complete! Well done!",
	["notice.comingSoon"] = "Next planet: coming soon!",
	["notice.rebirth"] = "Welcome to your new planet!",
	["notice.loadFailed"] = "Your game could not be loaded. Please come back in a moment.",
	["notice.serverFull"] = "This server is full.",
	["tutorial.collect"] = "Walk over the leaves",
	["tutorial.deposit"] = "Go to the composter",
	["tutorial.build"] = "Fill an empty tile",
	["tutorial.earn"] = "Your tree earns coins: {coins}/{price}",
	["tree.income"] = "Coins: +{n}/s",
	["tutorial.portal"] = "Take the portal",
	["tutorial.buy"] = "Buy a machine",
	["tutorial.home"] = "Go back to your planet",
	["tutorial.place"] = "Open “Machines” and place it",
	["sign.merchant"] = "Merchant",
	["sign.toIsland"] = "To the island",
	["sign.myPlanet"] = "My planet",
	["sign.playerPlanet"] = "{name}'s planet",
	["sign.free"] = "Free",
	["prompt.shop"] = "See machines",
}

local tables = { fr = fr, en = en }

local Locale = {
	tables = tables,
	language = "en",
}

-- `localeId` est celui du joueur, par exemple "fr-fr" ou "en-us".
function Locale.setLanguage(localeId: string)
	Locale.language = if string.sub(string.lower(localeId), 1, 2) == "fr" then "fr" else "en"
end

function Locale.text(key: string, values: { [string]: any }?): string
	local template = (tables :: any)[Locale.language][key] or en[key] or key
	if not values then
		return template
	end
	local result = string.gsub(template, "{(%w+)}", function(name)
		local value = (values :: { [string]: any })[name]
		return if value == nil then `\{{name}}` else tostring(value)
	end)
	return result
end

-- Pour le serveur, qui parle à des joueurs de langues différentes.
function Locale.textFor(localeId: string, key: string): string
	local language = if string.sub(string.lower(localeId), 1, 2) == "fr" then fr else en
	return language[key] or key
end

-- Nom d'une machine, qui peut dépendre de la planète (composteur ou broyeur).
function Locale.machineName(kind: string, planetKey: string): string
	local specific = `machine.{kind}.{planetKey}`
	if en[specific] then
		return Locale.text(specific)
	end
	return Locale.text(`machine.{kind}`)
end

return Locale
