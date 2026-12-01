--!strict
-- L'arbre de rebirth (lot 2, chantier 9) : quelles cases sont prises, lesquelles s'achètent, ce
-- qu'elles ajoutent, et le niveau de Nexus à remplir pour le prochain rebirth. Utilisé par le
-- serveur, l'interface et `PlayerData` (d'où le type de partie réduit, sans boucle de `require`).

local RebirthConfig = require(script.Parent.Parent.Config.RebirthConfig)

-- Ce que l'arbre lit d'une partie.
type Owner = {
	rebirthTree: { [string]: boolean },
	rebirthPoints: number,
}

local RebirthTree = {}

local byKey: { [string]: RebirthConfig.Node } = {}
for _, node in RebirthConfig.Tree do
	byKey[node.Key] = node
end

function RebirthTree.get(key: string): RebirthConfig.Node?
	return byKey[key]
end

function RebirthTree.owns(data: Owner, key: string): boolean
	return data.rebirthTree[key] == true
end

-- Vrai si toutes les cases sont prises.
function RebirthTree.complete(data: Owner): boolean
	for _, node in RebirthConfig.Tree do
		if not data.rebirthTree[node.Key] then
			return false
		end
	end
	return true
end

-- "owned" (prise), "open" (sa case parente est prise) ou "locked".
function RebirthTree.state(data: Owner, key: string): string
	local node = byKey[key]
	if not node then
		return "locked"
	end
	if data.rebirthTree[key] then
		return "owned"
	end
	if node.Parent == nil or data.rebirthTree[node.Parent] then
		return "open"
	end
	return "locked"
end

-- Vrai si la case peut être achetée tout de suite (ouverte et assez de points).
function RebirthTree.canBuy(data: Owner, key: string): boolean
	return RebirthTree.state(data, key) == "open" and data.rebirthPoints >= RebirthConfig.NodePrice
end

-- Ce que les cases prises ajoutent pour un effet (places, studs, ou 0,1 = 10 %). Pour la
-- vitesse, l'arbre complet compte aussi les points gardés.
function RebirthTree.bonus(data: Owner, effect: string): number
	local total = 0
	for _, node in RebirthConfig.Tree do
		if node.Effect == effect and data.rebirthTree[node.Key] then
			total += node.Value
		end
	end
	if effect == "speed" and RebirthTree.complete(data) then
		total += data.rebirthPoints * RebirthConfig.SpeedPerSparePoint
	end
	return total
end

-- Le niveau de Nexus à remplir pour le rebirth numéro `n` (1, 5, 10, 15…).
function RebirthTree.requirement(n: number): number
	if n <= 1 then
		return RebirthConfig.FirstLevel
	end
	return RebirthConfig.LevelsPerRebirth * (n - 1)
end

return RebirthTree
