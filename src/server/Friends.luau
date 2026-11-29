--!strict
-- Qui est ami avec qui sur Roblox. La question prend du temps : la réponse est gardée en
-- mémoire et reposée de temps en temps. Tant qu'il n'y en a pas, on n'est pas amis.

local REFRESH = 60 -- secondes avant de reposer la question
local RETRY = 10 -- après un échec

type Entry = { friend: boolean, expires: number, pending: boolean }

local Friends = {}

-- La question posée à Roblox (attend la réponse).
function Friends.ask(first: Player, second: Player): boolean
	return (first :: any):IsFriendsWithAsync(second.UserId)
end

-- Renvoie une fonction qui répond tout de suite avec ce qu'elle sait. `ask` interroge
-- Roblox et `now` donne l'heure en secondes.
function Friends.cache(
	ask: (first: Player, second: Player) -> boolean,
	now: () -> number
): (first: Player, second: Player) -> boolean
	local entries: { [string]: Entry } = {}
	return function(first: Player, second: Player): boolean
		local a, b = first.UserId, second.UserId
		local key = `{math.min(a, b)}:{math.max(a, b)}`
		local entry = entries[key]
		if not entry then
			entry = { friend = false, expires = -math.huge, pending = false }
			entries[key] = entry
		end
		local known = entry :: Entry
		if not known.pending and now() >= known.expires then
			known.pending = true
			task.spawn(function()
				local ok, result = pcall(ask, first, second)
				if ok then
					known.friend = result == true
					known.expires = now() + REFRESH
				else
					-- Une panne passagère ne change pas la réponse connue.
					warn(`Amitié inconnue : {result}`)
					known.expires = now() + RETRY
				end
				known.pending = false
			end)
		end
		return known.friend
	end
end

return Friends
