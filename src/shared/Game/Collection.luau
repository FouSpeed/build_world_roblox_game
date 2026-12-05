--!strict
-- L'Index, le carnet de collection (voir CollectionConfig). Une trouvaille est une clé « page:nom »
-- (« animals:collector_rare », « trees:epic », « golden:ladybug ») ; une fois trouvée, elle reste
-- dans `data.collected`, même si l'animal est fusionné ou l'arbre retiré. Le relevé lit la
-- partie (animaux, arbres, captures) : rien à ajouter là où l'on gagne quelque chose.

local AnimalConfig = require(script.Parent.Parent.Config.AnimalConfig)
local CollectionConfig = require(script.Parent.Parent.Config.CollectionConfig)
local CreatureConfig = require(script.Parent.Parent.Config.CreatureConfig)
local LootConfig = require(script.Parent.Parent.Config.LootConfig)
local PlayerData = require(script.Parent.PlayerData)

type Data = PlayerData.Data

-- Une ligne du carnet : `name` est l'animal, l'arbre ou la sorte de créature.
export type Entry = { key: string, page: string, name: string }

local Collection = {}

local pages: { [string]: { Entry } } = {}
local function add(page: string, name: string)
	pages[page] = pages[page] or {}
	table.insert(pages[page], { key = `{page}:{name}`, page = page, name = name })
end
-- Les animaux par rareté : ramasseur, puis poseur.
for _, rarity in LootConfig.Rarities do
	for _, role in AnimalConfig.Roles do
		add("animals", `{role}_{rarity}`)
	end
end
-- Les arbres qui sortent des graines (ni le basique, offert, ni l'unique, payant).
for _, rarity in LootConfig.Rarities do
	add("trees", rarity)
end
for _, species in CreatureConfig.All do
	add("creatures", species)
	add("golden", species)
	add("rainbow", species)
end

-- La case de chaque ligne sur la planche des dessins (à partir de 0), dans l'ordre des onglets :
-- le même que celui de assets/icons/make_index.py.
local cells: { [string]: number } = {}
local nextCell = 0
-- Les créatures pas encore dessinées sur la planche empruntent la case d'une autre.
local standIns: { [string]: string } = {
	gummy = "frog",
	sugarmouse = "snail",
	cupcake = "jelly",
	shroomling = "ladybug",
	hedgehog = "beetle",
	moth = "butterfly",
	gemmouse = "ladybug",
	geodeturtle = "snail",
	crystalfox = "salamander",
	cloudsheep = "beetle",
	swallow = "butterfly",
	skywhale = "fish",
	teddy = "frog",
	windupbot = "beetle",
	paperplane = "butterfly",
}
for _, page in CollectionConfig.Pages do
	for _, entry in pages[page.Key] do
		if not standIns[entry.name] then
			cells[entry.key] = nextCell
			nextCell += 1
		end
	end
end

function Collection.cell(key: string): number?
	local page, name = string.match(key, "^(%a+):(.+)$")
	local standIn = name and standIns[name]
	return cells[if standIn then `{page}:{standIn}` else key]
end

-- Les lignes d'une page, dans l'ordre du carnet.
function Collection.entries(page: string): { Entry }
	return pages[page] or {}
end

function Collection.found(data: Data, key: string): boolean
	return data.collected[key] == true
end

-- Trouvailles d'une page, et combien elle en compte.
function Collection.progress(data: Data, page: string): (number, number)
	local list = Collection.entries(page)
	local count = 0
	for _, entry in list do
		if data.collected[entry.key] then
			count += 1
		end
	end
	return count, #list
end

function Collection.complete(data: Data, page: string): boolean
	local count, total = Collection.progress(data, page)
	return total > 0 and count == total
end

-- Vrai si la page est complète et sa récompense pas encore prise.
function Collection.claimable(data: Data, page: string): boolean
	return Collection.complete(data, page) and not data.collectionClaimed[page]
end

-- Une page au moins attend qu'on prenne sa récompense.
function Collection.anyClaimable(data: Data): boolean
	for _, page in CollectionConfig.Pages do
		if Collection.claimable(data, page.Key) then
			return true
		end
	end
	return false
end

-- Prend la récompense d'une page complète. Faux si elle n'est pas complète ou déjà prise.
function Collection.claim(data: Data, page: string): boolean
	if not Collection.claimable(data, page) then
		return false
	end
	data.collectionClaimed[page] = true
	return true
end

-- Par quoi les pages prises multiplient les pièces.
function Collection.factor(data: Data): number
	local claimed = 0
	for _, page in CollectionConfig.Pages do
		if data.collectionClaimed[page.Key] then
			claimed += 1
		end
	end
	return 1 + claimed * CollectionConfig.Bonus
end

-- Relève ce que le joueur possède ou a attrapé et l'ajoute au carnet. Renvoie les nouvelles
-- trouvailles, dans l'ordre du carnet.
function Collection.update(data: Data): { Entry }
	local seen: { [string]: boolean } = {}
	for key in data.animals do
		seen[`animals:{PlayerData.parseAnimal(key)}`] = true
	end
	for _, key in data.active do
		seen[`animals:{PlayerData.parseAnimal(key)}`] = true
	end
	local function trees(list: { { kind: string } })
		for _, tree in list do
			seen[`trees:{tree.kind}`] = true
		end
	end
	trees(data.trees)
	trees(data.storedTrees)
	for _, past in data.history do
		trees(past.trees)
	end
	for key, count in data.creatureCatches do
		if count > 0 then
			local species, variant = string.match(key, "^(.-)/(%w+)$")
			if species and variant then
				seen[`{variant}:{species}`] = true
			else
				seen[`creatures:{key}`] = true
			end
		end
	end
	local news: { Entry } = {}
	for _, page in CollectionConfig.Pages do
		for _, entry in Collection.entries(page.Key) do
			if seen[entry.key] and not data.collected[entry.key] then
				data.collected[entry.key] = true
				table.insert(news, entry)
			end
		end
	end
	return news
end

return Collection
