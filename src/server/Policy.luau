--!strict
-- Règles Roblox sur les objets aléatoires payants : certains joueurs ne peuvent pas acheter
-- d'œufs ni de graines au hasard. Si la vérification échoue, on les considère concernés.

local PolicyService = game:GetService("PolicyService")

local ATTEMPTS = 3
local RETRY_DELAY = 1

local Policy = {}

-- `ok` et `info` : résultat de GetPolicyInfoForPlayerAsync.
function Policy.restricted(ok: boolean, info: any): boolean
	return not ok or type(info) ~= "table" or info.ArePaidRandomItemsRestricted ~= false
end

-- Interroge Roblox pour ce joueur (attend la réponse).
function Policy.check(player: Player): boolean
	for attempt = 1, ATTEMPTS do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok then
			return Policy.restricted(ok, info)
		end
		warn(`Règles du joueur indisponibles : {info}`)
		if attempt < ATTEMPTS then
			task.wait(RETRY_DELAY)
		end
	end
	return true
end

return Policy
