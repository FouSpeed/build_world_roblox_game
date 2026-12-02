--!strict
-- Les records de la semaine (chantier 4) : la plus grosse créature de chaque sorte attrapée par
-- un joueur lui-même, montrée sur les statues de l'île. Un magasin trié de Roblox par sorte et
-- par semaine (la taille × 1000, en nombre entier). Les tailles des joueurs présents comptent
-- tout de suite sur ce serveur ; le magasin est relu une sorte à la fois (Roblox limite les
-- lectures). Les clients reçoivent le tableau dans l'attribut « Records ».

local CreatureConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.CreatureConfig)

local SCALE = 1000 -- tailles gardées au millième

export type Record = { id: number, name: string, size: number }
export type Board = { week: number, records: { [string]: Record } }

-- Ce dont les records ont besoin, à remplacer dans les tests.
export type Hooks = {
	open: (name: string) -> any, -- un OrderedDataStore
	nameOf: (userId: number) -> string, -- peut attendre (une question à Roblox)
	publish: (board: Board) -> (),
}

export type SizeRecords = {
	-- Les plus grosses d'un joueur pour la semaine ``week`` ; seules les plus grosses que ce qui
	-- est déjà connu sont gardées (et publiées tout de suite si elles battent le record).
	submit: (self: SizeRecords, userId: number, name: string, week: number, sizes: { [string]: number }) -> (),
	-- Envoie ce qui attend, relit une sorte (la suivante à chaque appel) et publie si ça change.
	step: (self: SizeRecords, week: number) -> (),
	-- Envoie seulement ce qui attend (fermeture du serveur).
	flush: (self: SizeRecords) -> (),
	board: (self: SizeRecords) -> Board,
}

local SizeRecords = {}

function SizeRecords.storeName(species: string, week: number): string
	return `{CreatureConfig.Records.Store}_{species}_W{week}`
end

function SizeRecords.new(hooks: Hooks): SizeRecords
	local week = -1
	local records: { [string]: Record } = {}
	local pending: { [string]: { [number]: number } } = {} -- sorte → joueur → taille
	local sent: { [string]: { [number]: number } } = {}
	local names: { [number]: string } = {}
	local stores: { [string]: any } = {}
	local turn = 0

	local function publish()
		hooks.publish({ week = week, records = table.clone(records) })
	end

	-- Nouvelle semaine : tout repart à zéro.
	local function setWeek(now: number): boolean
		if now == week then
			return false
		end
		week = now
		table.clear(records)
		table.clear(pending)
		table.clear(sent)
		table.clear(stores)
		return true
	end

	local function storeOf(species: string): any
		local store = stores[species]
		if store == nil then
			store = hooks.open(SizeRecords.storeName(species, week))
			stores[species] = store
		end
		return store
	end

	local function nameOf(userId: number): string
		local known = names[userId]
		if known then
			return known
		end
		local ok, name = pcall(hooks.nameOf, userId)
		local found = if ok and type(name) == "string" then name else `#{userId}`
		names[userId] = found
		return found
	end

	local function flush()
		for species, waiting in pending do
			for userId, size in waiting do
				local ok = pcall(function()
					storeOf(species):UpdateAsync(tostring(userId), function(old: number?)
						return math.max(old or 0, math.floor(size * SCALE))
					end)
				end)
				if ok then
					waiting[userId] = nil
					sent[species] = sent[species] or {}
					sent[species][userId] = size
				end
			end
		end
	end

	local sizeRecords: SizeRecords = {
		submit = function(_, userId: number, name: string, playerWeek: number, sizes: { [string]: number })
			if playerWeek ~= week then
				return -- tailles d'une autre semaine (ou avant le premier pas)
			end
			names[userId] = name
			local changed = false
			for species, size in sizes do
				local known = math.max(
					if sent[species] then sent[species][userId] or 0 else 0,
					if pending[species] then pending[species][userId] or 0 else 0
				)
				if size > known then
					pending[species] = pending[species] or {}
					pending[species][userId] = size
				end
				local record = records[species]
				if not record or size > record.size then
					records[species] = { id = userId, name = name, size = size }
					changed = true
				end
			end
			if changed then
				publish()
			end
		end,

		step = function(_, now: number)
			local fresh = setWeek(now)
			flush()
			turn = turn % #CreatureConfig.All + 1
			local species = CreatureConfig.All[turn]
			local ok, top = pcall(function()
				local page = storeOf(species):GetSortedAsync(false, 1):GetCurrentPage()
				return page[1]
			end)
			local changed = fresh
			local userId = ok and top and tonumber(top.key)
			if userId then
				local size = top.value / SCALE
				local record = records[species]
				if not record or size > record.size then
					records[species] = { id = userId, name = nameOf(userId), size = size }
					changed = true
				end
			end
			if changed then
				publish()
			end
		end,

		flush = function(_)
			flush()
		end,

		board = function(_): Board
			return { week = week, records = table.clone(records) }
		end,
	}
	return sizeRecords
end

return SizeRecords
