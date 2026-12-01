--!strict
-- « Max » : refait un achat tant qu'il réussit (pièces, ressource ou niveau maximal), au plus
-- `Limit` fois. Les messages sont regroupés : pas de « pas assez de pièces » après des achats
-- réussis, un seul message par sorte, un seul œuf qui éclate (le plus rare) et une seule graine
-- qui germe, plus un message qui dit combien d'achats ont été faits.

local Loot = require(script.Parent.Loot)
local SimCore = require(script.Parent.SimCore)

type Sim = SimCore.Sim

local BuyMax = {
	Limit = 100,
}

-- Rareté d'un animal éclos, pour garder le plus rare.
local function hatchRank(event: any): number
	local _, rarity = Loot.parseSpecies(event.species)
	return if rarity then Loot.rank(rarity) else 0
end

-- Regroupe les événements produits depuis `start` par `count` achats.
local function compact(sim: Sim, start: number, count: number)
	local produced = {}
	for index = start + 1, #sim.events do
		table.insert(produced, sim.events[index])
	end
	local lastNotice: { [string]: number } = {}
	local best: number? = nil
	local sprout: number? = nil
	local inventory: number? = nil
	for index, event: any in produced do
		if event.type == "notice" then
			lastNotice[event.key] = index
		elseif event.type == "hatched" then
			if not best or hatchRank(event) > hatchRank(produced[best]) then
				best = index
			end
		elseif event.type == "seedBought" then
			sprout = index
		elseif event.type == "inventory" then
			inventory = index
		end
	end
	local kept = {}
	for index, event: any in produced do
		local keep = true
		if event.type == "notice" then
			keep = lastNotice[event.key] == index
		elseif event.type == "hatched" then
			keep = best == index
		elseif event.type == "seedBought" then
			keep = sprout == index
		elseif event.type == "inventory" then
			keep = inventory == index
		end
		if keep then
			table.insert(kept, event)
		end
	end
	for index = #sim.events, start + 1, -1 do
		sim.events[index] = nil
	end
	for _, event in kept do
		table.insert(sim.events, event)
	end
	SimCore.notice(sim, "notice.boughtMany", { n = count })
end

-- Lance `once` (un achat, vrai s'il a réussi) autant de fois que possible. Renvoie le nombre
-- d'achats faits.
function BuyMax.run(sim: Sim, once: () -> boolean): number
	local start = #sim.events
	local count = 0
	while count < BuyMax.Limit do
		local mark = #sim.events
		if not once() then
			if count > 0 then
				-- L'achat refusé (pièces manquantes, maximum) ne dit rien après des achats réussis.
				for index = #sim.events, mark + 1, -1 do
					sim.events[index] = nil
				end
			end
			break
		end
		count += 1
	end
	if count > 1 then
		compact(sim, start, count)
	end
	return count
end

return BuyMax
