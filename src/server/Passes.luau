--!strict
-- Les pass d'un joueur, demandés à Roblox. Un événement d'achat seul n'est jamais cru (il peut
-- être falsifié) : la possession est vérifiée auprès de Roblox.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoreConfig = require(Shared.Config.StoreConfig)

local ATTEMPTS = 3
local RETRY_DELAY = 1
-- Après un achat, Roblox peut mettre un moment à l'annoncer.
local CONFIRM_DELAYS = { 0, 2, 4, 8, 16, 30 }

export type Ask = (userId: number, passId: number) -> boolean

local Passes = {}

function Passes.ask(userId: number, passId: number): boolean
	return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
end

-- Les pass possédés par le joueur. `cached` : ceux de sa dernière connexion, gardés pour les
-- pass dont Roblox ne répond pas, afin qu'une panne ne retire rien à un acheteur.
function Passes.check(
	userId: number,
	cached: { [string]: boolean },
	ask: Ask,
	items: { StoreConfig.Item }?,
	wait: ((seconds: number) -> ())?
): { [string]: boolean }
	local pause = wait or task.wait
	local owned: { [string]: boolean } = {}
	for _, item in items or StoreConfig.Items do
		if not item.Pass or item.Id <= 0 then
			continue
		end
		local answered, result = false, nil :: any
		for attempt = 1, ATTEMPTS do
			answered, result = pcall(ask, userId, item.Id)
			if answered then
				break
			end
			warn(`Pass {item.Key} impossible à vérifier : {result}`)
			if attempt < ATTEMPTS then
				pause(RETRY_DELAY)
			end
		end
		if answered then
			owned[item.Key] = if result == true then true else nil
		else
			owned[item.Key] = cached[item.Key]
		end
	end
	return owned
end

-- Après un achat annoncé : vrai dès que Roblox confirme que le joueur possède le pass.
-- `present` : faux quand le joueur est parti, il est alors inutile d'attendre.
function Passes.confirm(
	userId: number,
	passId: number,
	ask: Ask,
	present: () -> boolean,
	wait: ((seconds: number) -> ())?
): boolean
	local pause = wait or task.wait
	for _, delay in CONFIRM_DELAYS do
		if delay > 0 then
			pause(delay)
		end
		if not present() then
			return false
		end
		local ok, owns = pcall(ask, userId, passId)
		if ok and owns == true then
			return true
		end
	end
	return false
end

return Passes
