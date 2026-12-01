--!strict
-- Mesure des premières minutes (phase 8) : les étapes de la toute première partie, envoyées aux
-- statistiques de Roblox (Creator Dashboard), plus quelques événements utiles.
--
-- Roblox compte une étape de l'entonnoir d'arrivée une seule fois par joueur, et en envoyer une
-- compte aussi toutes les précédentes comme faites. Une étape ne part donc que lorsqu'elle et
-- toutes celles d'avant sont atteintes : l'étape 5 veut dire « tout de 1 à 5 est fait ».
-- La première partie s'arrête au premier décollage (ou à un rebirth) : ensuite plus rien n'est
-- mesuré pour ce joueur. Les envois réels ne partent que d'un jeu publié (pas de Studio).

export type Step = { name: string, reached: (sim: any) -> boolean }

-- Ce que la mesure envoie, à remplacer dans les tests et dans Studio.
export type Hooks = {
	funnel: (player: Player, step: number, name: string) -> (),
	custom: (player: Player, name: string, value: number) -> (),
}

export type Tracker = {
	-- À l'arrivée puis régulièrement : envoie les étapes nouvellement atteintes.
	track: (self: Tracker, player: Player, sim: any) -> (),
	-- Le joueur attrape une comète de la pluie `shower` (numéro de la pluie sur ce serveur).
	comet: (self: Tracker, player: Player, shower: number) -> (),
	-- Nombre d'amis présents : un envoi quand le bonus s'allume.
	friends: (self: Tracker, player: Player, count: number) -> (),
	forget: (self: Tracker, player: Player) -> (),
}

local Resize = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Game.Resize)

-- Chaque planète commence avec quelques cases déjà posées : elles ne comptent pas comme blocs.
local startCounts: { [number]: number } = {}

local function built(sim: any): number
	local planet = math.max(sim.data.planet, 1)
	local start = startCounts[planet]
	if not start then
		start = #Resize.startTiles(planet)
		startCounts[planet] = start
	end
	return sim.surface.placedCount - (start :: number)
end

local function filled(sim: any): number
	local surface = sim.surface
	return if surface.totalCount > 0 then surface.placedCount / surface.totalCount else 0
end

local function tookOff(sim: any): boolean
	local data = sim.data
	return data.planet >= 2 or data.reborn > 0 or #data.history > 0
end

local function fill(share: number): (sim: any) -> boolean
	return function(sim: any): boolean
		return tookOff(sim) or filled(sim) >= share
	end
end

local Onboarding = {}

-- Dans l'ordre où un joueur les atteint d'habitude. Chacune reste vraie une fois atteinte.
Onboarding.Steps = {
	{ name = "Arrivee", reached = function(_)
		return true
	end },
	{ name = "PremiereFeuille", reached = function(sim)
		local data = sim.data
		return data.leaves + data.hopper + data.compost + data.blocks > 0 or built(sim) > 0 or tookOff(sim)
	end },
	{ name = "PremierBloc", reached = function(sim)
		return built(sim) > 0 or tookOff(sim)
	end },
	{ name = "PremiereCreature", reached = function(sim)
		-- Les créatures sont la seule source de pièces (l'œuf et les machines en coûtent).
		local data = sim.data
		return data.coins > 0 or data.starterGolden or data.eggsTotal > 0 or tookOff(sim)
	end },
	{ name = "PremierOeuf", reached = function(sim)
		return sim.data.eggsTotal > 0 or tookOff(sim)
	end },
	{ name = "Terre10", reached = fill(0.10) },
	{ name = "Terre25", reached = fill(0.25) },
	{ name = "Terre50", reached = fill(0.50) },
	{ name = "Terre100", reached = fill(1) },
	{ name = "PremierDecollage", reached = tookOff },
} :: { Step }

-- Temps de jeu de la première partie (secondes) : un événement à chaque seuil franchi.
Onboarding.Times = {
	{ seconds = 30, name = "PremierePartie30s" },
	{ seconds = 60, name = "PremierePartie1min" },
	{ seconds = 300, name = "PremierePartie5min" },
}

Onboarding.CometEvent = "PluieDeCometes"
Onboarding.FriendEvent = "BonusAmis"

type State = {
	started: boolean, -- sa partie a déjà été regardée une fois
	active: boolean, -- encore dans sa première partie
	step: number, -- dernière étape envoyée
	time: number, -- dernier seuil de temps envoyé
	shower: number, -- dernière pluie où il a attrapé une comète
	friends: number,
}

function Onboarding.new(hooks: Hooks): Tracker
	local states: { [Player]: State } = {}

	local function stateOf(player: Player): State
		local state = states[player]
		if not state then
			state = { started = false, active = false, step = 0, time = 0, shower = 0, friends = 0 }
			states[player] = state
		end
		return state :: State
	end

	-- Les étapes et les seuils de temps atteints d'affilée depuis `from`.
	local function reachedSteps(sim: any, from: number): number
		local last = from
		while last < #Onboarding.Steps and Onboarding.Steps[last + 1].reached(sim) do
			last += 1
		end
		return last
	end

	local function reachedTimes(sim: any, from: number): number
		local last = from
		while last < #Onboarding.Times and sim.data.playTime >= Onboarding.Times[last + 1].seconds do
			last += 1
		end
		return last
	end

	local tracker: Tracker = {
		track = function(_, player: Player, sim: any)
			local state = stateOf(player)
			if not state.started then
				state.started = true
				local data = sim.data
				state.active = data.reborn == 0 and #data.history == 0 and data.planet <= 1
				if state.active and data.playTime > 0 then
					-- Il revient : ce qu'il avait déjà atteint est parti à sa dernière visite.
					state.step = reachedSteps(sim, 0)
					state.time = reachedTimes(sim, 0)
				end
			end
			local known = state :: State
			if not known.active then
				return
			end
			for step = known.step + 1, reachedSteps(sim, known.step) do
				hooks.funnel(player, step, Onboarding.Steps[step].name)
				known.step = step
			end
			for index = known.time + 1, reachedTimes(sim, known.time) do
				hooks.custom(player, Onboarding.Times[index].name, 1)
				known.time = index
			end
			if known.step >= #Onboarding.Steps or tookOff(sim) then
				known.active = false -- la première partie est finie
			end
		end,

		comet = function(_, player: Player, shower: number)
			local state = stateOf(player)
			if state.shower ~= shower then
				state.shower = shower
				hooks.custom(player, Onboarding.CometEvent, 1)
			end
		end,

		friends = function(_, player: Player, count: number)
			local state = stateOf(player)
			if count > 0 and state.friends == 0 then
				hooks.custom(player, Onboarding.FriendEvent, count)
			end
			state.friends = count
		end,

		forget = function(_, player: Player)
			states[player] = nil
		end,
	}
	return tracker
end

return Onboarding
