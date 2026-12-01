--!strict
-- La pluie de comètes sur l'île commune (phase 8). Le serveur en a une seule : elle annonce la
-- pluie à tous, fait tomber pour chaque joueur ses propres comètes (des créatures rares que lui
-- seul voit et attrape) et vérifie chaque capture. Rien ici ne dépend de Roblox, sauf `Random` :
-- les joueurs sont des « membres » et la façon de les joindre est donnée à `new`.

local CometConfig = require(script.Parent.Parent.Config.CometConfig)
local WorldConfig = require(script.Parent.Parent.Config.WorldConfig)
local Economy = require(script.Parent.Economy)
local SimCore = require(script.Parent.SimCore)

-- Ce que la pluie sait d'un joueur : sa partie et la zone où il est ("island" pour attraper).
export type Member = {
	sim: SimCore.Sim,
	zone: string,
}

export type Comet = {
	id: number,
	variant: string, -- "golden" ou "rainbow"
	position: Vector3, -- au sol, sur l'île
	landsAt: number, -- secondes de pluie après lesquelles on peut l'attraper
}

export type Hooks = {
	position: (member: any) -> Vector3?, -- le personnage, s'il en a un
	send: (member: any, message: { [string]: any }) -> (),
	paid: (member: any) -> (), -- ses pièces ont changé
}

type Own = {
	comets: { [number]: Comet },
	spawned: number,
	lastTap: number,
}

export type Shower = {
	phase: string, -- "idle", "warning" ou "shower"
	left: number, -- secondes avant la fin de cette phase
	clock: number, -- secondes écoulées depuis le début de la pluie
	step: (self: Shower, dt: number, members: { any }) -> (),
	-- Le joueur appuie sur une de ses comètes : vrai si elle est attrapée.
	tap: (self: Shower, member: any, id: number) -> boolean,
	-- Vrai pendant l'annonce et la pluie : le bouton « Aller sur l'île » marche.
	inviting: (self: Shower) -> boolean,
	-- Un joueur prêt : on lui dit où en est la pluie, avec ses comètes.
	join: (self: Shower, member: any) -> (),
	forget: (self: Shower, member: any) -> (),
	-- Studio : annonce tout de suite, la pluie dans `warning` secondes.
	start: (self: Shower, warning: number?) -> (),
	comets: (self: Shower, member: any) -> { [number]: Comet },
}

local CometShower = {}

-- Les endroits de l'île à laisser libres, et à quelle distance.
local function obstacles(): { { at: Vector3, clear: number } }
	local island = WorldConfig.Island
	local list = {
		{ at = island.SpawnPosition, clear = CometConfig.Clearance },
		{ at = island.PlanetMerchantPosition, clear = CometConfig.Clearance + 8 },
		{ at = island.AltarPosition, clear = CometConfig.Clearance + 8 },
		{ at = island.ObservatoryPortal, clear = CometConfig.Clearance },
		{ at = island.LeaderboardPosition, clear = CometConfig.Clearance + 10 },
	}
	for index in island.Stands do
		table.insert(list, { at = WorldConfig.standCFrame(index).Position, clear = CometConfig.Clearance })
	end
	for slot = 1, WorldConfig.SlotCount do
		table.insert(list, { at = WorldConfig.portalCFrame(slot).Position, clear = CometConfig.Clearance })
	end
	return list
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Un endroit libre de l'île, loin des structures et des comètes déjà posées.
function CometShower.landing(random: Random, taken: { Vector3 }): Vector3
	local blocked = obstacles()
	local best, bestRoom = Vector3.zero, -math.huge
	for _ = 1, 40 do
		local angle = random:NextNumber(0, 2 * math.pi)
		-- La racine carrée répartit les points sur toute la surface, pas seulement au centre.
		local inner, outer = CometConfig.InnerRadius, CometConfig.OuterRadius
		local distance = math.sqrt(random:NextNumber(inner * inner, outer * outer))
		local point = Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
		local room = math.huge -- la plus petite marge restante
		for _, obstacle in blocked do
			room = math.min(room, flat(point, obstacle.at) - obstacle.clear)
		end
		for _, other in taken do
			room = math.min(room, flat(point, other) - CometConfig.Spacing)
		end
		if room >= 0 then
			return point
		end
		if room > bestRoom then
			best, bestRoom = point, room
		end
	end
	return best
end

function CometShower.new(hooks: Hooks, random: Random?): Shower
	local rng = random or Random.new()
	local own: { [any]: Own } = {}
	local nextId = 1
	local pending = false -- une annonce forcée (Studio) reste à envoyer
	local shower: Shower

	local function ownOf(member: any): Own
		local found = own[member]
		if not found then
			found = { comets = {}, spawned = 0, lastTap = -math.huge }
			own[member] = found
		end
		return found
	end

	local function describe(comet: Comet): { [string]: any }
		return {
			id = comet.id,
			variant = comet.variant,
			position = comet.position,
			fall = math.max(0, comet.landsAt - shower.clock),
		}
	end

	local function status(member: any): { [string]: any }
		local list = {}
		if shower.phase == "shower" then
			for _, comet in ownOf(member).comets do
				table.insert(list, describe(comet))
			end
		end
		return { phase = shower.phase, left = shower.left, add = list }
	end

	local function announce(members: { any })
		for _, member in members do
			hooks.send(member, { comets = status(member) })
		end
	end

	local function spawn(member: any)
		local mine = ownOf(member)
		local taken = {}
		for _, comet in mine.comets do
			table.insert(taken, comet.position)
		end
		local comet: Comet = {
			id = nextId,
			variant = if rng:NextNumber() < CometConfig.RainbowChance then "rainbow" else "golden",
			position = CometShower.landing(rng, taken),
			landsAt = shower.clock + CometConfig.FallSeconds,
		}
		nextId += 1
		mine.comets[comet.id] = comet
		mine.spawned += 1
		hooks.send(member, { comets = { add = { describe(comet) } } })
	end

	-- La comète attrapée : ses pièces, selon la planète en cours (ou le niveau du Nexus).
	local function caught(member: any, comet: Comet)
		local mine = ownOf(member)
		mine.comets[comet.id] = nil
		local value = Economy.creatureValue(member.sim.data, comet.variant)
		member.sim.data.coins += value
		hooks.send(member, { comets = { gone = { id = comet.id, value = value, variant = comet.variant } } })
		hooks.paid(member)
	end

	local function canCatch(member: any, comet: Comet, reach: number): boolean
		if member.zone ~= "island" or shower.phase ~= "shower" or shower.clock < comet.landsAt then
			return false
		end
		local position = hooks.position(member)
		return position ~= nil and flat(position, comet.position) <= reach and math.abs(position.Y - comet.position.Y) < 12
	end

	local function enter(phase: string, left: number, members: { any })
		shower.phase, shower.left = phase, left
		if phase == "shower" then
			shower.clock = 0
			table.clear(own)
		elseif phase == "idle" then
			table.clear(own)
		end
		announce(members)
	end

	shower = {
		phase = "idle",
		left = rng:NextNumber(CometConfig.IntervalMin, CometConfig.IntervalMax),
		clock = 0,

		step = function(self: Shower, dt: number, members: { any })
			if pending then
				pending = false
				announce(members)
			end
			self.left -= dt
			if self.phase == "shower" then
				self.clock += dt
				-- Chacun reçoit ses comètes l'une après l'autre.
				local gap = CometConfig.SpawnWindow / CometConfig.PerPlayer
				local due = math.min(CometConfig.PerPlayer, math.floor(self.clock / gap) + 1)
				for _, member in members do
					local mine = ownOf(member)
					while mine.spawned < due do
						spawn(member)
					end
					for _, comet in mine.comets do
						if canCatch(member, comet, CometConfig.TouchReach) then
							caught(member, comet)
						end
					end
				end
			end
			if self.left > 0 then
				return
			end
			if self.phase == "idle" then
				enter("warning", CometConfig.Warning, members)
			elseif self.phase == "warning" then
				enter("shower", CometConfig.Duration, members)
			else
				enter("idle", rng:NextNumber(CometConfig.IntervalMin, CometConfig.IntervalMax), members)
			end
		end,

		tap = function(self: Shower, member: any, id: number): boolean
			local mine = own[member]
			local comet = mine and mine.comets[id]
			if not mine or not comet or self.clock - mine.lastTap < CometConfig.TapCooldown then
				return false
			end
			mine.lastTap = self.clock
			if not canCatch(member, comet, CometConfig.TapReach) then
				return false
			end
			caught(member, comet)
			return true
		end,

		inviting = function(self: Shower): boolean
			return self.phase ~= "idle"
		end,

		join = function(_, member: any)
			hooks.send(member, { comets = status(member) })
		end,

		forget = function(_, member: any)
			own[member] = nil
		end,

		start = function(self: Shower, warning: number?)
			if self.phase == "idle" then
				self.phase, self.left = "warning", warning or CometConfig.Warning
				pending = true -- annoncée à tous au prochain pas
			end
		end,

		comets = function(_, member: any): { [number]: Comet }
			return ownOf(member).comets
		end,
	}
	return shower
end

return CometShower
