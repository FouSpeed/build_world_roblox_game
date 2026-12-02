--!strict
-- Le menu « Statistiques » (bouton 📊) : la partie en chiffres, puis chaque sorte de créature
-- avec le nombre attrapé et la plus grande attrapée par le joueur lui-même.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local StatsPage = {}

local function capitalized(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

function StatsPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}
	local function line(key: string, value: string)
		table.insert(rows, { key = key, title = Locale.text(`stats.{key}`), value = value })
	end

	table.insert(rows, { key = "gameTitle", title = Locale.text("stats.game") })
	line("planet", Locale.planetName(data.planet))
	line("bestPlanet", Locale.planetName(math.max(data.bestPlanet, data.planet)))
	line("level", Locale.number((Economy.level(data.xp))))
	line("launches", Locale.number(data.rebirths))
	line("reborn", Locale.number(data.reborn))
	line("playTime", Locale.duration(data.playTime))
	line("eggs", Locale.number(data.eggsTotal))
	line("stardust", Locale.number(data.stardust))

	-- Les créatures : total, rares, puis sorte par sorte.
	local catches = data.creatureCatches
	local total, golden, rainbow = 0, 0, 0
	for key, count in catches do
		local variant = string.match(key, "/(%w+)$")
		if not variant then
			total += count
		elseif variant == "golden" then
			golden += count
		elseif variant == "rainbow" then
			rainbow += count
		end
	end
	table.insert(rows, { key = "creaturesTitle", title = Locale.text("stats.creatures") })
	line("caught", Locale.number(total))
	line("golden", Locale.number(golden))
	line("rainbow", Locale.number(rainbow))
	for _, species in CreatureConfig.All do
		local count = catches[species] or 0
		local biggest = data.creatureBiggest[species]
		table.insert(rows, {
			key = `species.{species}`,
			title = capitalized(Locale.text(`creature.{species}`)),
			detail = if count > 0
				then Locale.text("stats.speciesCaught", { n = Locale.number(count) })
				else Locale.text("stats.speciesNone"),
			value = if biggest then `📏 {Locale.length(species, biggest)}` else "—",
			accent = if count > 0 then nil else Kit.Colors.Soft,
		})
	end
	table.insert(rows, { key = "biggestHow", title = "", detail = Locale.text("stats.biggestHow") })
	return { title = Locale.text("stats.title"), rows = rows }
end

return StatsPage
