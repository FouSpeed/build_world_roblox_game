--!strict
-- L'Index (bouton 📖), le carnet de collection : un onglet par page, la récompense de la page en
-- haut, puis une grille avec le dessin de chaque trouvaille, en silhouette noire et avec où la
-- chercher tant qu'elle n'est pas trouvée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollectionConfig = require(Shared.Config.CollectionConfig)
local GeneratedPlanetConfig = require(Shared.Config.GeneratedPlanetConfig)
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Collection = require(Shared.Game.Collection)
local Creatures = require(Shared.Game.Creatures)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local BookPage = {}

local ICONS: { [string]: string } = {}
for _, page in CollectionConfig.Pages do
	ICONS[page.Key] = page.Icon
end

local function capitalized(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

-- Le nom d'une trouvaille : « Écureuil », « Arbre épique », « ⭐ Coccinelles ».
function BookPage.name(page: string, name: string): string
	if page == "animals" then
		return Locale.text(`animal.{name}`)
	elseif page == "trees" then
		return Locale.text(`tree.{name}`)
	end
	local text = capitalized(Locale.text(`creature.{name}`))
	if page == "golden" or page == "rainbow" then
		return `{ICONS[page]} {text}`
	end
	return text
end

-- Les planètes où vit une sorte de créature : « Terre, Désert, planètes 6 à 10, Nexus ».
local function planetsOf(species: string): string
	local names: { string } = {}
	local generated = false
	for planet = 1, PlanetCatalog.Count + 1 do
		if table.find(Creatures.species(planet), species) then
			if planet > PlanetCatalog.Count then
				table.insert(names, Locale.text("planet.core"))
			elseif planet >= GeneratedPlanetConfig.First then
				if not generated then
					generated = true
					table.insert(
						names,
						Locale.text("book.generated", { from = GeneratedPlanetConfig.First, to = PlanetCatalog.Count })
					)
				end
			else
				table.insert(names, Locale.planetName(planet))
			end
		end
	end
	return table.concat(names, ", ")
end

-- Où chercher une trouvaille pas encore trouvée.
local function hint(page: string, name: string): string
	if page == "animals" then
		local rarity = string.match(name, "_(%w+)$") or name
		return Locale.text("book.hintAnimal", { rarity = Locale.text(`rarity.{rarity}`) })
	elseif page == "trees" then
		return Locale.text("book.hintTree", { rarity = Locale.text(`rarity.{name}`) })
	end
	return Locale.text(`book.hint.{page}`, { planets = planetsOf(name) })
end

-- Le bord d'une case : la couleur de la rareté (animaux, arbres) ou de la variante.
local function border(page: string, name: string): Color3
	if page == "animals" then
		return LootConfig.RarityColors[string.match(name, "_(%w+)$") or "basic"]
	elseif page == "trees" then
		return LootConfig.RarityColors[name]
	elseif page == "golden" then
		return Kit.Colors.Coins
	elseif page == "rainbow" then
		return Kit.Colors.Stardust
	end
	return Kit.Colors.Soft
end

function BookPage.page(tab: string, claim: (page: string) -> ()): Window.Page
	local data = ClientState.data
	local tabs: { Window.Tab } = {}
	for _, page in CollectionConfig.Pages do
		local count, total = Collection.progress(data, page.Key)
		table.insert(tabs, { key = page.Key, text = `{page.Icon} {count}/{total}` })
	end

	local rows: { Window.Row } = {}
	local count, total = Collection.progress(data, tab)
	local reward: Window.Row = {
		key = "reward",
		title = Locale.text("book.progress", { page = Locale.text(`book.{tab}`), n = count, total = total }),
		detail = Locale.text("book.reward", { n = math.floor(CollectionConfig.Bonus * 100 + 0.5) }),
		accent = Kit.Colors.Coins,
	}
	if data.collectionClaimed[tab] then
		reward.value = Locale.text("book.claimed")
	elseif Collection.complete(data, tab) then
		reward.buttons = {
			{
				text = Locale.text("book.take"),
				color = Kit.Colors.Green,
				run = function()
					claim(tab)
				end,
			},
		}
	end
	table.insert(rows, reward)

	local tiles: { Window.Tile } = {}
	for _, entry in Collection.entries(tab) do
		local found = Collection.found(data, entry.key)
		table.insert(tiles, {
			cell = Collection.cell(entry.key) :: number,
			title = BookPage.name(entry.page, entry.name),
			detail = if found then Locale.text("book.found") else hint(entry.page, entry.name),
			hidden = not found,
			border = border(entry.page, entry.name),
		})
	end
	table.insert(rows, { key = "tiles", title = "", tiles = tiles })
	return { title = Locale.text("book.title"), tabs = tabs, tab = tab, rows = rows }
end

return BookPage
