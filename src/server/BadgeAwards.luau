--!strict
-- Remet les badges Roblox mérités (voir BadgeRules). Appelé régulièrement pour chaque joueur :
-- les demandes à Roblox partent en tâche de fond, une série à la fois par joueur. Un badge remis
-- (ou que le joueur a déjà) est noté dans la sauvegarde ; un refus n'est pas redemandé avant
-- la prochaine connexion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BadgeRules = require(Shared.Game.BadgeRules)
local PlayerData = require(Shared.Game.PlayerData)

-- Ce qu'il faut de BadgeService (remplaçable dans les tests).
export type Service = {
	AwardBadgeAsync: (self: any, userId: number, badgeId: number) -> boolean,
	UserHasBadgeAsync: (self: any, userId: number, badgeId: number) -> boolean,
}

export type Awards = {
	-- Demande à Roblox les badges mérités pas encore remis. `done` (tests) : appelé à la fin.
	check: (self: Awards, userId: number, data: PlayerData.Data, done: (() -> ())?) -> (),
	forget: (self: Awards, userId: number) -> (),
}

local BadgeAwards = {}

function BadgeAwards.new(service: Service?): Awards
	local badgeService: Service = service or (game:GetService("BadgeService") :: any)
	local busy: { [number]: boolean } = {}
	local refused: { [number]: { [string]: boolean } } = {}

	local function give(userId: number, data: PlayerData.Data, badge: { Key: string, Id: number })
		local ok, awarded = pcall(badgeService.AwardBadgeAsync, badgeService, userId, badge.Id)
		if ok and awarded then
			data.badges[badge.Key] = true
			return
		end
		-- Refusé : peut-être déjà possédé (un badge remis avant que la sauvegarde le note).
		local checked, has = pcall(badgeService.UserHasBadgeAsync, badgeService, userId, badge.Id)
		if checked and has then
			data.badges[badge.Key] = true
		else
			refused[userId] = refused[userId] or {}
			refused[userId][badge.Key] = true
			if not ok then
				warn(`Badge {badge.Key} pas remis : {awarded}`)
			end
		end
	end

	return {
		check = function(_, userId: number, data: PlayerData.Data, done: (() -> ())?)
			if busy[userId] then
				return
			end
			local list = {}
			for _, badge in BadgeRules.due(data) do
				if not (refused[userId] and refused[userId][badge.Key]) then
					table.insert(list, badge)
				end
			end
			if #list == 0 then
				if done then
					done()
				end
				return
			end
			busy[userId] = true
			task.spawn(function()
				for _, badge in list do
					give(userId, data, badge)
				end
				busy[userId] = nil
				if done then
					done()
				end
			end)
		end,
		forget = function(_, userId: number)
			busy[userId] = nil
			refused[userId] = nil
		end,
	}
end

return BadgeAwards
