--!strict
-- Le tutoriel guide la première boucle avec une consigne courte et une flèche. L'étape
-- est décidée par le serveur ; ici on choisit quoi dire et quoi montrer selon l'endroit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)

-- "leaf", "composter", "ghost", "portal" : sur la planète. "islandPortal", "merchant" : sur l'île.
export type Advice = { text: string?, target: string?, highlightMachines: boolean }

local Tutorial = {}

function Tutorial.advice(): Advice
	local data = ClientState.data
	local onIsland = ClientState.zone == "island"
	local step = data.tutorial

	local function advise(key: string?, target: string?, values: { [string]: any }?, highlight: boolean?): Advice
		return {
			text = if key then Locale.text(key, values) else nil,
			target = target,
			highlightMachines = highlight == true,
		}
	end

	if step >= 6 then
		return advise(nil, nil)
	end
	if step <= 3 and onIsland then
		return advise("tutorial.home", "islandPortal")
	end
	if step == 1 then
		return advise("tutorial.collect", "leaf")
	elseif step == 2 then
		return advise("tutorial.deposit", "composter")
	elseif step == 3 then
		-- Tant qu'aucun bloc n'est prêt, il faut continuer à nourrir le composteur.
		if data.blocks < 1 and data.hopper == 0 then
			return advise("tutorial.collect", "leaf")
		end
		return advise("tutorial.build", "ghost")
	elseif step == 4 then
		local price = Economy.machinePrice(data, GameConfig.ShopOrder[1]) or 0
		if onIsland then
			if data.coins >= price then
				return advise("tutorial.buy", "merchant")
			end
			return advise("tutorial.home", "islandPortal")
		end
		if data.coins >= price then
			return advise("tutorial.portal", "portal")
		end
		local target = if data.blocks >= 1 then "ghost" elseif data.leaves >= 10 then "composter" else "leaf"
		return advise("tutorial.earn", target, { coins = data.coins, price = price })
	end
	if onIsland then
		return advise("tutorial.home", "islandPortal")
	end
	return advise("tutorial.place", nil, nil, true)
end

return Tutorial
