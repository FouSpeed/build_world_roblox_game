--!strict
-- Le Sommaire (pastille en bas à droite) : la liste numérotée des points, puis une page par
-- point (un schéma, quelques phrases, les chances). Tous les chiffres viennent des réglages du
-- jeu : les changer là suffit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local AnimalConfig = require(Config.AnimalConfig)
local CollectionConfig = require(Config.CollectionConfig)
local CometConfig = require(Config.CometConfig)
local CreatureConfig = require(Config.CreatureConfig)
local DailyConfig = require(Config.DailyConfig)
local EventConfig = require(Config.EventConfig)
local GameConfig = require(Config.GameConfig)
local LootConfig = require(Config.LootConfig)
local PlanetCatalog = require(Config.PlanetCatalog)
local RebirthConfig = require(Config.RebirthConfig)
local RelicConfig = require(Config.RelicConfig)
local SkillConfig = require(Config.SkillConfig)
local TravelerConfig = require(Config.TravelerConfig)
local Economy = require(Shared.Game.Economy)
local Guide = require(Shared.Game.Guide)
local Loot = require(Shared.Game.Loot)
local Relics = require(Shared.Game.Relics)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

type Row = Window.Row

local GuidePage = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GREEN, BLUE, PURPLE = rgb(110, 220, 120), rgb(120, 180, 255), rgb(200, 140, 250)
local GOLD, ORANGE, CYAN = Kit.Colors.Coins, Kit.Colors.Leaves, rgb(130, 240, 235)

-- Les trois cases du schéma de chaque point : icône (voir Icons) et couleur.
local SCHEMAS: { [string]: { { any } } } = {
	trees = { { "seed", ORANGE }, { "trees", GREEN }, { "leaves", ORANGE } },
	blocks = { { "leaves", ORANGE }, { "composter", GREEN }, { "blocks", rgb(210, 160, 110) } },
	composter = { { "coins", GOLD }, { "composter", GREEN }, { "blocks", rgb(210, 160, 110) } },
	planets = { { "blocks", rgb(210, 160, 110) }, { "rebirth", ORANGE }, { "planet", BLUE } },
	eggs = { { "egg", rgb(255, 240, 210) }, { "animals", PURPLE }, { "stardust", GOLD } },
	creatures = { { "creature", BLUE }, { "coins", GOLD }, { "goldRain", GOLD } },
	skills = { { "blocks", rgb(210, 160, 110) }, { "stardust", GOLD }, { "skills", CYAN } },
	relics = { { "planet", BLUE }, { "relic", GOLD }, { "pedestal", PURPLE } },
	rebirth = { { "planet", BLUE }, { "stardust", Kit.Colors.Stardust }, { "reborn", GOLD } },
	comets = { { "comet", CYAN }, { "planet", GREEN }, { "creature", GOLD } },
	events = { { "comet", CYAN }, { "planet", GREEN }, { "coins", GOLD } },
	travelers = { { "comet", CYAN }, { "boost", GOLD }, { "coins", GOLD } },
	offline = { { "offline", BLUE }, { "animals", PURPLE }, { "coins", GOLD } },
	gifts = { { "daily", GREEN }, { "book", BLUE }, { "coins", GOLD } },
	social = { { "friends", BLUE }, { "boost", GOLD }, { "trophy", GOLD } },
	auto = { { "favorite", GOLD }, { "auto_locked", rgb(200, 196, 230) }, { "auto", GREEN } },
}

local function percent(part: number): number
	return math.floor(part * 100 + 0.5)
end

-- Les chiffres des textes de chaque point.
local function values(key: string): { [string]: any }
	local data = ClientState.data
	if key == "trees" then
		return {
			bonus = percent(GameConfig.Tree.BonusPerLevel),
			n = GameConfig.Tree.Limit,
			max = RebirthConfig.MaxTrees,
			chance = Locale.percent(LootConfig.Drop.Chance * 100),
		}
	elseif key == "blocks" then
		return { n = Locale.number(PlanetCatalog.get(data.planet).LeavesPerBlock) }
	elseif key == "composter" then
		return {
			max = GameConfig.Machines.basic.MaxLevel,
			bag = GameConfig.Bag.BaseCapacity,
			step = GameConfig.Bag.CapacityPerLevel,
		}
	elseif key == "planets" then
		return {
			n = PlanetCatalog.Count,
			coins = percent(GameConfig.Rebirth.CoinBonusPerCrystal),
			speed = percent(GameConfig.Rebirth.SpeedBonusPerCrystal),
		}
	elseif key == "eggs" then
		return {
			active = AnimalConfig.MaxActive,
			fusion = AnimalConfig.FusionCount,
			stars = AnimalConfig.MaxStars,
			bonus = percent(AnimalConfig.StarBonus),
		}
	elseif key == "creatures" then
		return {
			golden = CreatureConfig.Flee.golden,
			rainbow = CreatureConfig.Flee.rainbow,
			pity = CreatureConfig.GoldenPity,
			window = CreatureConfig.Combo.Window,
			combo = percent(CreatureConfig.Combo.Step * CreatureConfig.Combo.Max),
			reward = CreatureConfig.Wanted.Reward,
		}
	elseif key == "skills" then
		return { n = SkillConfig.BaseMaxLevel, step = SkillConfig.LevelsPerRebirth }
	elseif key == "relics" then
		return {
			chance = Locale.percent(RelicConfig.DropChance * 100),
			max = RelicConfig.MaxLevel,
			base = percent(RelicConfig.BaseBonus),
			step = percent(RelicConfig.BonusPerLevel),
			pedestals = RelicConfig.Pedestals,
		}
	elseif key == "rebirth" then
		return {
			first = RebirthConfig.FirstLevel,
			step = RebirthConfig.LevelsPerRebirth,
			step2 = RebirthConfig.LevelsPerRebirth * 2,
			speed = percent(RebirthConfig.SpeedBonus),
			coins = percent(RebirthConfig.CoinBonus),
		}
	elseif key == "comets" then
		return {
			min = CometConfig.IntervalMin // 60,
			max = CometConfig.IntervalMax // 60,
			warning = CometConfig.Warning,
			duration = CometConfig.Duration,
			n = CometConfig.PerPlayer,
		}
	elseif key == "events" then
		return {
			min = EventConfig.IntervalMin // 60,
			max = EventConfig.IntervalMax // 60,
			arrive = EventConfig.Arrive,
		}
	elseif key == "travelers" then
		return {
			min = TravelerConfig.IntervalMin // 60,
			max = TravelerConfig.IntervalMax // 60,
			duration = TravelerConfig.Duration,
			boost = TravelerConfig.BoostSeconds // 60,
		}
	elseif key == "offline" then
		return { n = percent(Economy.offlineEfficiency(data)), h = Store.offlineSeconds(data) // 3600 }
	elseif key == "gifts" then
		return {
			days = #DailyConfig.Gifts,
			pages = #CollectionConfig.Pages,
			bonus = percent(CollectionConfig.Bonus),
		}
	elseif key == "social" then
		return {
			n = percent(GameConfig.Friends.PerFriend),
			max = GameConfig.Friends.Max,
			share = percent(CreatureConfig.HelperShare),
		}
	end
	return {}
end

local function heading(key: string, title: string, color: Color3?): Row
	return { key = key, title = title, accent = color or GOLD }
end

local function chanceRow(key: string, title: string, chance: number, color: Color3?): Row
	return { key = key, title = title, value = Locale.percent(chance), accent = color }
end

-- Ce qui suit le texte : les chances et les listes du point.
local TABLES: { [string]: (rows: { Row }) -> () } = {
	trees = function(rows)
		table.insert(rows, heading("drop", Locale.text("guide.seedDrop")))
		table.insert(rows, { key = "dropNote", title = "", text = Locale.text("guide.seedDropNote") })
		for _, outcome in Loot.dropOutcomes("basic", 1) do
			table.insert(rows, chanceRow(`drop{outcome.key}`, Locale.text(`seed.{outcome.key}`), outcome.chance))
		end
	end,
	eggs = function(rows)
		for _, tier in LootConfig.Tiers do
			table.insert(rows, heading(tier.Key, Locale.text("guide.eggTier", {
				name = Locale.text(`egg.{tier.Key}`),
				price = Locale.number(tier.EggPrice),
				planet = tier.Planet,
			})))
			for _, outcome in Loot.rarityOutcomes(tier.Key) do
				table.insert(rows, chanceRow(
					`{tier.Key}{outcome.rarity}`,
					Locale.text(`rarity.{outcome.rarity}`),
					outcome.chance,
					LootConfig.RarityColors[outcome.rarity]
				))
			end
			table.insert(rows, {
				key = `{tier.Key}Guarantee`,
				title = "",
				text = Locale.text("guide.eggGuarantee", {
					n = LootConfig.GuaranteeEvery,
					rarity = Locale.text(`rarity.{tier.Guarantee}`),
				}),
			})
		end
	end,
	creatures = function(rows)
		table.insert(rows, heading("spawn", Locale.text("guide.spawn")))
		for _, variant in CreatureConfig.Variants do
			table.insert(rows, chanceRow(
				variant.Key,
				Locale.text(`guide.{variant.Key}`, { n = variant.Multiplier }),
				variant.Chance * 100,
				if variant.Key == "golden" then GOLD else CYAN
			))
		end
	end,
	skills = function(rows)
		table.insert(rows, heading("list", Locale.text("guide.skillList")))
		for _, skill in SkillConfig.Skills do
			table.insert(rows, {
				key = skill.Key,
				title = Locale.text(`skill.{skill.Key}`),
				detail = Locale.text(`skill.{skill.Key}.desc`),
			})
		end
	end,
	relics = function(rows)
		table.insert(rows, heading("list", Locale.text("guide.relicList")))
		for _, relic in RelicConfig.Relics do
			table.insert(rows, {
				key = relic.Key,
				title = Locale.text(`relic.{relic.Key}`),
				detail = Locale.relicBonus(relic.Key, Relics.bonusAt(1)),
				value = Locale.percent(100 / #RelicConfig.Relics),
				accent = relic.Color,
			})
		end
	end,
	comets = function(rows)
		table.insert(rows, heading("comet", Locale.text("guide.cometOdds")))
		for _, variant in CreatureConfig.Variants do
			local chance = if variant.Key == "rainbow"
				then CometConfig.RainbowChance
				else 1 - CometConfig.RainbowChance
			table.insert(rows, chanceRow(
				variant.Key,
				Locale.text(`guide.{variant.Key}`, { n = variant.Multiplier }),
				chance * 100,
				if variant.Key == "golden" then GOLD else CYAN
			))
		end
	end,
	gifts = function(rows)
		for day, gift in DailyConfig.Gifts do
			local parts = {}
			if gift.Coins then
				table.insert(parts, Locale.text("guide.dayCoins", { n = gift.Coins }))
			end
			if gift.Boost then
				table.insert(parts, Locale.text("guide.dayBoost", { n = gift.Boost // 60 }))
			end
			table.insert(rows, {
				key = `day{day}`,
				title = Locale.text("guide.day", { n = day }),
				detail = table.concat(parts, " + "),
			})
		end
	end,
}

local function title(number: number, key: string): string
	return `{number}. {Locale.text(`guide.{key}.name`)}`
end

local function list(open: (key: string) -> ()): { Row }
	local rows: { Row } = {}
	for number, entry in Guide.entries do
		if Guide.isOpen(ClientState.data, entry) then
			table.insert(rows, {
				key = entry.key,
				title = title(number, entry.key),
				detail = Locale.text(`guide.{entry.key}.sum`),
				buttons = {
					{
						text = "?",
						color = Kit.Colors.Blue,
						run = function()
							open(entry.key)
						end,
					},
				},
			})
		else
			table.insert(rows, {
				key = entry.key,
				title = title(number, entry.key),
				detail = Locale.text(`guide.{entry.key}.locked`),
				value = "🔒",
				accent = Kit.Colors.Soft,
			})
		end
	end
	return rows
end

-- `shown` : le point ouvert, ou nil pour la liste.
function GuidePage.page(shown: string?, open: (key: string) -> (), back: () -> ()): Window.Page
	local entry, number = Guide.get(shown or "")
	if not entry or not Guide.isOpen(ClientState.data, entry) then
		return { title = Locale.text("guide.title"), rows = list(open) }
	end
	local key = entry.key
	local steps = {}
	for index, step in SCHEMAS[key] do
		table.insert(steps, { icon = step[1], color = step[2], text = Locale.text(`guide.{key}.s{index}`) })
	end
	local rows: { Row } = {
		{
			key = "back",
			title = title(number, key),
			buttons = { { text = Locale.text("button.back"), color = Kit.Colors.Grey, run = back } },
		},
		{ key = "schema", title = "", schema = steps },
		{ key = "body", title = "", text = Locale.text(`guide.{key}.body`, values(key)) },
	}
	local fill = TABLES[key]
	if fill then
		fill(rows)
	end
	return { title = Locale.text("guide.title"), rows = rows }
end

return GuidePage
