--!strict
-- Invente la planète d'un numéro donné : nom, couleurs, formes, atout et coût d'un bloc. Le
-- même numéro donne toujours la même planète, au serveur comme au client.

local Config = require(script.Parent.Parent.Config.GeneratedPlanetConfig)

export type Look = { Tree: string, Ground: string, Machine: string, Air: string }

export type Traits = {
	name: string,
	perk: string,
	look: Look,
	colors: { [string]: Color3 },
	leavesPerBlock: number,
}

local PlanetGenerator = {}

-- Durée de construction visée, en minutes.
function PlanetGenerator.minutes(index: number): number
	local rising = Config.FirstMinutes + Config.MinutesPerPlanet * (index - Config.First)
	return math.min(rising, Config.MaxMinutes)
end

function PlanetGenerator.leavesPerBlock(index: number): number
	-- La planète à partir de laquelle la durée visée ne monte plus.
	local steady = Config.First + (Config.MaxMinutes - Config.FirstMinutes) // Config.MinutesPerPlanet
	local rising = math.min(index, steady) - Config.First
	local after = math.max(0, index - steady)
	return Config.FirstLeaves + Config.LeavesPerPlanet * rising + Config.LeavesPerPlanetAfter * after
end

local function palette(index: number, random: Random): { [string]: Color3 }
	local hues = Config.Hues
	local first = (index - Config.First) % #hues
	-- Les arbres et les feuilles prennent deux autres teintes, bien distinctes du sol.
	local second = (first + random:NextInteger(2, 4)) % #hues
	local others = {}
	for offset = 0, #hues - 1 do
		if offset ~= first and offset ~= second then
			table.insert(others, offset)
		end
	end
	local third = others[random:NextInteger(1, #others)]
	local function color(offset: number, shift: number, saturation: number, value: number): Color3
		return Color3.fromHSV((hues[offset + 1] + shift) % 1, saturation, value)
	end
	return {
		TileLight = color(first, 0, 0.42, 0.95),
		TileDark = color(first, 0, 0.55, 0.78),
		Side = color(first, 0.04, 0.65, 0.5),
		Core = color(second, 0, 0.9, 0.7),
		Trunk = color(first, 0.5, 0.35, 0.34),
		Foliage = color(second, 0, 0.68, 0.84),
		Leaf = color(third, 0, 0.78, 1),
		Detail = color(second, 0, 0.18, 1),
		DetailAlt = color(third, 0, 0.5, 1),
	}
end

function PlanetGenerator.traits(index: number): Traits
	local random = Random.new(index * 7907 + 131)
	local function pick(list: { string }): string
		return list[random:NextInteger(1, #list)]
	end
	local name = `{pick(Config.NameStarts)}{pick(Config.NameEnds)} {index}`
	local perk = pick(Config.Perks)
	local look = {
		Tree = pick(Config.Trees),
		Ground = pick(Config.Grounds),
		Machine = pick(Config.Machines),
		Air = pick(Config.Airs),
	}
	local colors = palette(index, random)
	local theme = Config.Themes[index]
	if theme then
		look.Tree, look.Ground, look.Air = theme.Look, theme.Look, theme.Look
		colors = theme.Colors
	end
	return {
		name = name,
		perk = perk,
		look = look,
		colors = colors,
		leavesPerBlock = PlanetGenerator.leavesPerBlock(index),
	}
end

return PlanetGenerator
