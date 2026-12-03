--!strict
-- Sauvegarde avec verrouillage de session (ProfileStore) : une partie n'est ouverte que
-- sur un serveur à la fois, et elle est enregistrée régulièrement puis au départ.
-- Dans Studio sans accès aux API, ProfileStore travaille en mémoire : rien n'est conservé
-- après l'arrêt de la partie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local PlayerData = require(Shared.Game.PlayerData)
local ProfileStore = require(script.Parent.Vendor.ProfileStore) :: any

local store = ProfileStore.New(GameConfig.DataStoreName, PlayerData.template())

local DataService = {}

-- Dans Studio, l'attribut TestMock de ServerStorage (posé avant de lancer la partie) donne une
-- partie neuve en mémoire : la vraie sauvegarde n'est ni lue ni modifiée (tournage, essais).
local function source(): any
	local ServerStorage = game:GetService("ServerStorage")
	if game:GetService("RunService"):IsStudio() and ServerStorage:GetAttribute("TestMock") == true then
		return store.Mock
	end
	return store
end

-- Attend la partie du joueur. Renvoie nil si elle ne peut pas être ouverte.
function DataService.load(player: Player): any
	local ok, profile = pcall(function()
		return source():StartSessionAsync(`player_{player.UserId}`, {
			Cancel = function()
				return player.Parent ~= Players
			end,
		})
	end)
	if not ok then
		warn(`Chargement impossible : {profile}`)
		return nil
	end
	if profile then
		profile:AddUserId(player.UserId)
		profile:Reconcile()
	end
	return profile
end

return DataService
