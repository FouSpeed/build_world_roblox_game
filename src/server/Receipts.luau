--!strict
-- Les achats de produits développeur (boost, graine du vide). Roblox redemande le traitement
-- d'un achat, même à la connexion suivante, tant qu'il n'est pas confirmé. Un achat n'est donc
-- confirmé qu'une fois enregistré dans la sauvegarde, et son numéro y est gardé : il survit à
-- une déconnexion et n'est jamais donné deux fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared.Game.Store)

local Receipts = {
	Kept = 200, -- derniers numéros d'achat gardés dans la sauvegarde
}

local STEP = 0.5 -- secondes entre deux vérifications
local SAVE_EVERY = 10 -- secondes avant de redemander l'enregistrement
local WAIT_LIMIT = 60 -- au-delà, on répond « pas encore » et Roblox redemandera

export type Hooks = {
	-- La partie ouverte de ce joueur (profil ProfileStore), nil tant qu'elle n'est pas prête.
	profile: (userId: number) -> any,
	-- Vrai tant que le joueur est sur le serveur.
	present: (userId: number) -> boolean,
	-- Le produit vient d'être ajouté à la partie : prévenir le joueur.
	granted: (userId: number, key: string) -> (),
	wait: ((seconds: number) -> ())?,
}

-- Donne au joueur le produit `key` de l'achat `purchaseId`. Vrai quand l'achat peut être
-- confirmé à Roblox.
function Receipts.process(userId: number, purchaseId: string, key: string, hooks: Hooks): boolean
	local pause = hooks.wait or task.wait

	local waited = 0
	local profile = hooks.profile(userId)
	while not profile do
		if not hooks.present(userId) or waited >= WAIT_LIMIT then
			return false
		end
		pause(STEP)
		waited += STEP
		profile = hooks.profile(userId)
	end
	if not profile:IsActive() then
		return false
	end

	-- Le produit et le numéro sont ajoutés ensemble, sans rendre la main : un enregistrement
	-- contient les deux ou aucun.
	local data = profile.Data
	if not table.find(data.receipts, purchaseId) then
		if not Store.grant(data, key) then
			return false
		end
		table.insert(data.receipts, purchaseId)
		while #data.receipts > Receipts.Kept do
			table.remove(data.receipts, 1)
		end
		local ok, problem = pcall(hooks.granted, userId, key)
		if not ok then
			warn(`Achat donné, annonce impossible : {problem}`)
		end
	end

	local elapsed, sinceSave = 0, SAVE_EVERY
	while true do
		local saved = profile.LastSavedData
		if saved and saved.receipts and table.find(saved.receipts, purchaseId) then
			return true
		end
		if not profile:IsActive() or elapsed >= WAIT_LIMIT then
			return false
		end
		if sinceSave >= SAVE_EVERY then
			sinceSave = 0
			profile:Save()
		end
		pause(STEP)
		elapsed += STEP
		sinceSave += STEP
	end
end

return Receipts
