--!strict
-- Les voyageurs du ciel, côté serveur : chaque joueur a les siens. Le serveur décide quand il en
-- passe un, lequel, et ce qu'un appui rapporte ; le client ne fait que le montrer. Rien ici ne
-- dépend de Roblox, sauf `Random` : les joueurs sont des « membres », comme pour la pluie de
-- comètes.

local TravelerConfig = require(script.Parent.Parent.Config.TravelerConfig)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)

export type Member = {
	sim: SimCore.Sim,
	-- Fait apparaître une créature près du joueur ; faux s'il n'est pas sur sa planète.
	spawnRare: (self: any, variant: string) -> boolean,
}

-- Ce qu'un voyageur a donné.
export type Given = { coins: number?, boost: number?, creature: string?, leaves: number?, blocks: number? }

export type Hooks = {
	send: (member: any, message: { [string]: any }) -> (),
	paid: (member: any) -> (), -- sa partie a changé
}

type Own = {
	wait: number, -- secondes avant le prochain
	id: number?, -- celui qui passe
	kind: string,
	age: number,
}

export type Travelers = {
	-- `busy` : un autre événement occupe le ciel, les départs attendent.
	step: (self: Travelers, dt: number, members: { any }, busy: boolean) -> (),
	-- Le joueur appuie sur le voyageur qui passe : vrai s'il reçoit le bonus.
	tap: (self: Travelers, member: any, id: number) -> boolean,
	forget: (self: Travelers, member: any) -> (),
	-- Studio : fait passer tout de suite celui-ci (au hasard si absent).
	start: (self: Travelers, member: any, kind: string?) -> (),
}

local Travelers = {}

-- Donne le bonus de ce voyageur.
function Travelers.reward(member: any, kind: string): Given
	local sim = member.sim :: SimCore.Sim
	local data = sim.data
	if kind == "ship" then
		local coins = math.floor(
			math.max(
				Economy.income(data) * TravelerConfig.CoinSeconds,
				Economy.creatureValue(data) * TravelerConfig.CoinCatches
			) + 0.5
		)
		data.coins += coins
		return { coins = coins }
	elseif kind == "rocket" then
		data.boost += TravelerConfig.BoostSeconds
		return { boost = TravelerConfig.BoostSeconds }
	elseif kind == "saucer" then
		if member:spawnRare("golden") then
			return { creature = "golden" }
		end
		-- Pas sur sa planète : ce que la créature dorée aurait rapporté.
		local coins = Economy.creatureValue(data, "golden")
		data.coins += coins
		return { coins = coins }
	elseif kind == "satellite" then
		local room = Economy.bagCapacity(data) - data.leaves
		if room >= 1 then
			local leaves = math.floor(room)
			data.leaves += leaves
			return { leaves = leaves }
		end
		local coins = Economy.creatureValue(data) * TravelerConfig.FullBagCatches
		data.coins += coins
		return { coins = coins }
	end
	local blocks = math.max(TravelerConfig.BlockMin, math.floor(sim.surface.totalCount * TravelerConfig.BlockShare))
	data.blocks += blocks
	return { blocks = blocks }
end

function Travelers.new(hooks: Hooks, random: Random?): Travelers
	local rng = random or Random.new()
	local own: { [any]: Own } = {}
	local nextId = 1

	local function delay(): number
		return rng:NextNumber(TravelerConfig.IntervalMin, TravelerConfig.IntervalMax)
	end

	local function ownOf(member: any): Own
		local found = own[member]
		if not found then
			found = { wait = delay(), id = nil, kind = "", age = 0 }
			own[member] = found
		end
		return found
	end

	local function depart(member: any, kind: string?)
		local mine = ownOf(member)
		local kinds = TravelerConfig.Kinds
		local chosen = kind
		if not chosen then
			repeat
				chosen = kinds[rng:NextInteger(1, #kinds)]
			until chosen ~= mine.kind -- jamais deux fois le même d'affilée
		end
		mine.id, mine.kind, mine.age = nextId, chosen :: string, 0
		nextId += 1
		hooks.send(member, { id = mine.id, kind = mine.kind, mirrored = rng:NextNumber() < 0.5 })
	end

	local function finish(mine: Own)
		mine.id = nil
		mine.wait = delay()
	end

	return {
		step = function(_, dt: number, members: { any }, busy: boolean)
			for _, member in members do
				local mine = ownOf(member)
				if mine.id then
					mine.age += dt
					if mine.age > TravelerConfig.Duration + TravelerConfig.Grace then
						finish(mine)
					end
				else
					mine.wait = math.max(0, mine.wait - dt)
					if mine.wait == 0 and not busy then
						depart(member)
					end
				end
			end
		end,

		tap = function(_, member: any, id: number): boolean
			local mine = own[member]
			if not mine or mine.id ~= id then
				return false
			end
			local kind = mine.kind
			finish(mine)
			local given = Travelers.reward(member, kind)
			hooks.send(member, { gone = id, kind = kind, given = given })
			hooks.paid(member)
			return true
		end,

		forget = function(_, member: any)
			own[member] = nil
		end,

		start = function(_, member: any, kind: string?)
			depart(member, kind)
		end,
	}
end

return Travelers
