--!strict
-- Les reliques : tirages, niveaux, socles et bonus. Le serveur tire et décide ; le client
-- calcule les mêmes bonus pour l'affichage.

local RelicConfig = require(script.Parent.Parent.Config.RelicConfig)
local PlayerData = require(script.Parent.PlayerData)

-- Une relique reçue : son niveau après l'avoir reçue, et la planète terminée qui la donne
-- (nil pour une relique tombée du recyclage).
export type Gift = { key: string, level: number, planet: number? }

local Relics = {}

function Relics.get(key: string): RelicConfig.Relic?
	for _, relic in RelicConfig.Relics do
		if relic.Key == key then
			return relic
		end
	end
	return nil
end

-- 0 : le joueur ne l'a pas.
function Relics.level(data: PlayerData.Data, key: string): number
	return data.relics[key] or 0
end

-- Ce qu'apporte une relique de ce niveau (0,15 = 15 %).
function Relics.bonusAt(level: number): number
	if level <= 0 then
		return 0
	end
	return RelicConfig.BaseBonus + RelicConfig.BonusPerLevel * (level - 1)
end

-- Les socles : un pour chacune des premières planètes terminées et quittées par renaissance,
-- autant qu'il y a de reliques.
function Relics.hasPedestal(data: PlayerData.Data, planet: number): boolean
	if planet > RelicConfig.Pedestals then
		return false
	end
	-- Après un rebirth, les planètes sont à refaire mais les socles restent ouverts.
	if data.reborn > 0 then
		return true
	end
	for _, past in data.history do
		if past.planet == planet then
			return true
		end
	end
	return false
end

-- La relique posée sur le socle de cette planète.
function Relics.on(data: PlayerData.Data, planet: number): string?
	return data.pedestals[tostring(planet)]
end

-- La planète sur le socle de laquelle la relique est posée.
function Relics.placedOn(data: PlayerData.Data, key: string): number?
	for planet, placed in data.pedestals do
		if placed == key then
			return tonumber(planet)
		end
	end
	return nil
end

-- 1 + le bonus de la relique si elle est posée : ce par quoi multiplier ce qu'elle renforce.
function Relics.factor(data: PlayerData.Data, key: string): number
	if not Relics.placedOn(data, key) then
		return 1
	end
	return 1 + Relics.bonusAt(Relics.level(data, key))
end

-- Pose une relique que le joueur possède ; posée ailleurs, elle change de socle. Celle qui
-- était sur ce socle retourne dans la collection.
function Relics.place(data: PlayerData.Data, planet: number, key: string): boolean
	if not Relics.get(key) or Relics.level(data, key) < 1 or not Relics.hasPedestal(data, planet) then
		return false
	end
	local previous = Relics.placedOn(data, key)
	if previous then
		data.pedestals[tostring(previous)] = nil
	end
	data.pedestals[tostring(planet)] = key
	return true
end

function Relics.remove(data: PlayerData.Data, planet: number): boolean
	if not Relics.on(data, planet) then
		return false
	end
	data.pedestals[tostring(planet)] = nil
	return true
end

-- Tire au sort parmi les reliques de niveau inférieur à `below`.
local function draw(data: PlayerData.Data, below: number, random: Random): string?
	local keys = {}
	for _, relic in RelicConfig.Relics do
		if Relics.level(data, relic.Key) < below then
			table.insert(keys, relic.Key)
		end
	end
	return if #keys > 0 then keys[random:NextInteger(1, #keys)] else nil
end

local function receive(data: PlayerData.Data, key: string, planet: number?): Gift
	local level = Relics.level(data, key) + 1
	data.relics[key] = level
	return { key = key, level = level, planet = planet }
end

-- Une relique au hasard parmi celles qui peuvent encore monter ; nil si toutes sont au
-- niveau maximal.
function Relics.give(data: PlayerData.Data, random: Random): Gift?
	local key = draw(data, RelicConfig.MaxLevel, random)
	return if key then receive(data, key) else nil
end

-- Les reliques qui tombent pendant qu'on recycle `blocks` blocs.
function Relics.roll(data: PlayerData.Data, blocks: number, random: Random): { Gift }
	local gifts = {}
	for _ = 1, blocks do
		if random:NextNumber() < RelicConfig.DropChance then
			local gift = Relics.give(data, random)
			if gift then
				table.insert(gifts, gift)
			end
		end
	end
	return gifts
end

-- La relique garantie d'une planète terminée (100 %), une seule fois par planète : de
-- préférence une que le joueur n'a pas encore.
function Relics.reward(data: PlayerData.Data, planet: number, random: Random): Gift?
	local id = tostring(planet)
	if data.relicGifts[id] then
		return nil
	end
	data.relicGifts[id] = true
	local key = draw(data, 1, random) or draw(data, RelicConfig.MaxLevel, random)
	return if key then receive(data, key, planet) else nil
end

return Relics
