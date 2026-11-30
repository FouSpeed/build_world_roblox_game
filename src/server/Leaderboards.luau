--!strict
-- Le classement de tous les joueurs du jeu (phase 8) : deux magasins triés de Roblox
-- (OrderedDataStore), un pour les rebirths, un pour le plus haut niveau du Nexus. Les scores
-- sont gardés ici puis envoyés d'un coup à chaque mise à jour ; le top 10 est alors relu et
-- publié pour les clients, qui dessinent le panneau de l'île dans leur langue.

local LeaderboardConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.LeaderboardConfig)

export type Entry = { id: number, name: string, score: number }
-- Ce que voient les clients : `ok` faux si Roblox n'a pas répondu (Studio sans accès, panne).
export type Board = { ok: boolean, rebirths: { Entry }, nexus: { Entry } }

-- Ce dont le classement a besoin, à remplacer dans les tests.
export type Hooks = {
	open: (name: string) -> any, -- un OrderedDataStore
	nameOf: (userId: number) -> string, -- peut attendre (une question à Roblox)
	publish: (board: Board) -> (),
}

export type Leaderboards = {
	-- Le meilleur score connu d'un joueur ; seul un score plus haut est envoyé.
	submit: (self: Leaderboards, userId: number, key: string, score: number) -> (),
	-- Envoie les scores en attente, relit le top et le publie (attend Roblox).
	refresh: (self: Leaderboards) -> Board,
	-- Envoie les scores en attente seulement (fermeture du serveur).
	flush: (self: Leaderboards) -> (),
}

local Leaderboards = {}

function Leaderboards.new(hooks: Hooks): Leaderboards
	local pending: { [string]: { [number]: number } } = {}
	local sent: { [string]: { [number]: number } } = {}
	local names: { [number]: string } = {}
	local stores: { [string]: any } = {}
	for _, board in LeaderboardConfig.Boards do
		pending[board.Key] = {}
		sent[board.Key] = {}
	end

	local function storeOf(key: string, name: string): any
		local store = stores[key]
		if store == nil then
			store = hooks.open(name)
			stores[key] = store
		end
		return store
	end

	local function nameOf(userId: number): string
		local known = names[userId]
		if known then
			return known
		end
		local ok, name = pcall(hooks.nameOf, userId)
		local found = if ok and type(name) == "string" then name else `#{userId}`
		names[userId] = found
		return found
	end

	-- Envoie les scores en attente ; vrai si tout est parti.
	local function flush(): boolean
		local fine = true
		for _, board in LeaderboardConfig.Boards do
			local waiting = pending[board.Key]
			for userId, score in waiting do
				local ok = pcall(function()
					storeOf(board.Key, board.Store):UpdateAsync(tostring(userId), function(old: number?)
						-- Jamais plus bas que le meilleur score déjà enregistré.
						return math.max(old or 0, score)
					end)
				end)
				if ok then
					waiting[userId] = nil
					sent[board.Key][userId] = score
				else
					fine = false
				end
			end
		end
		return fine
	end

	local leaderboards: Leaderboards = {
		submit = function(_, userId: number, key: string, score: number)
			local waiting = pending[key]
			if not waiting or score <= 0 then
				return
			end
			local best = math.max(sent[key][userId] or 0, waiting[userId] or 0)
			if score > best then
				waiting[userId] = math.floor(score)
			end
		end,

		refresh = function(_): Board
			flush() -- ce qui n'est pas parti attend la prochaine fois
			local result: Board = { ok = true, rebirths = {}, nexus = {} }
			for _, board in LeaderboardConfig.Boards do
				local ok, entries = pcall(function()
					local pages = storeOf(board.Key, board.Store):GetSortedAsync(false, LeaderboardConfig.Size)
					local list: { Entry } = {}
					for _, item in pages:GetCurrentPage() do
						local userId = tonumber(item.key)
						if userId then
							table.insert(list, { id = userId, name = nameOf(userId), score = item.value })
						end
					end
					return list
				end)
				if ok then
					(result :: any)[board.Key] = entries
				else
					result.ok = false
				end
			end
			hooks.publish(result)
			return result
		end,

		flush = function(_)
			flush()
		end,
	}
	return leaderboards
end

return Leaderboards
