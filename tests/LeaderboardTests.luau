--!strict
-- Le classement de tous les joueurs (phase 8), avec de faux magasins triés à la place de Roblox.

local ServerScriptService = game:GetService("ServerScriptService")

local Leaderboards = require((ServerScriptService :: any).Server.Leaderboards)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Classements")

-- Un faux OrderedDataStore : UpdateAsync et GetSortedAsync, avec une panne à la demande.
local function fakeStore(): any
	local values: { [string]: number } = {}
	local store = { values = values, broken = false, writes = 0 }
	function store.UpdateAsync(self: any, key: string, transform: (number?) -> number)
		if self.broken then
			error("panne")
		end
		self.writes += 1
		values[key] = transform(values[key])
	end
	function store.GetSortedAsync(self: any, ascending: boolean, size: number)
		if self.broken then
			error("panne")
		end
		local list = {}
		for key, value in values do
			table.insert(list, { key = key, value = value })
		end
		table.sort(list, function(a, b)
			return if ascending then a.value < b.value else a.value > b.value
		end)
		local page = {}
		for index = 1, math.min(size, #list) do
			page[index] = list[index]
		end
		return {
			GetCurrentPage = function()
				return page
			end,
		}
	end
	return store
end

local function newBoards(): (any, { [string]: any }, { any })
	local stores: { [string]: any } = {}
	local published = {}
	local boards = Leaderboards.new({
		open = function(name: string)
			local store = stores[name] or fakeStore()
			stores[name] = store
			return store
		end,
		nameOf = function(userId: number): string
			return `Joueur{userId}`
		end,
		publish = function(board)
			table.insert(published, board)
		end,
	})
	return boards, stores, published
end

suite:test("le top 10 des rebirths et du Nexus, du meilleur au moins bon", function()
	local boards, stores = newBoards()
	for userId = 1, 14 do
		boards:submit(userId, "rebirths", userId * 2)
		boards:submit(userId, "nexus", 20 - userId)
	end
	local board = boards:refresh()
	check(board.ok, "classement indisponible")
	check(#board.rebirths == 10 and #board.nexus == 10, `{#board.rebirths} et {#board.nexus} lignes`)
	check(board.rebirths[1].id == 14 and board.rebirths[1].score == 28, "premier des rebirths")
	check(board.nexus[1].id == 1 and board.nexus[1].name == "Joueur1", "premier du Nexus")
	for rank = 2, 10 do
		check(board.rebirths[rank].score <= board.rebirths[rank - 1].score, "pas dans l'ordre")
	end
	-- Rien à renvoyer s'il n'a pas progressé ; seul un meilleur score part.
	local store = stores.TopRebirths_v1
	local writes = store.writes
	boards:submit(14, "rebirths", 28)
	boards:submit(14, "rebirths", 3)
	boards:refresh()
	check(store.writes == writes, "score envoyé sans progrès")
	boards:submit(14, "rebirths", 30)
	boards:refresh()
	check(store.writes == writes + 1 and store.values["14"] == 30, "progrès pas envoyé")
	check(boards:refresh().rebirths[1].score == 30, "classement pas relu")
	return `{store.writes} envois pour 14 joueurs`
end)

suite:test("une panne de Roblox ne perd aucun score", function()
	local boards, stores, published = newBoards()
	boards:submit(7, "rebirths", 5)
	boards:refresh() -- crée les magasins
	local store = stores.TopRebirths_v1
	store.broken = true
	boards:submit(7, "rebirths", 9)
	local board = boards:refresh()
	check(not board.ok and published[#published] == board, "panne non signalée aux clients")
	store.broken = false
	board = boards:refresh()
	check(board.ok and store.values["7"] == 9, "score perdu pendant la panne")
	-- Jamais plus bas que le meilleur score enregistré (un autre serveur a pu l'envoyer).
	store.values["8"] = 50
	boards:submit(8, "rebirths", 12)
	boards:refresh()
	check(store.values["8"] == 50, "score baissé")
	return nil
end)

return suite
