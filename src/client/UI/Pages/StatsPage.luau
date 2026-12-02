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

-- Ce que le serveur a envoyé à la demande (temps de jeu, captures, plus grosses) ; nil tant que la
-- réponse n'est pas arrivée.
local received: { playTime: number, catches: { [string]: number }, biggest: { [string]: number } }? = nil

function StatsPage.set(stats: any?)
	received = stats
end

local function capitalized(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

function StatsPage.page(): Window.Page
	local data = ClientState.data
	local stats = received
	local rows: { Window.Row } = {}
	local waiting = Locale.text("stats.loading")
	local function line(key: string, value: string)
		table.insert(rows, { key = key, title = Locale.text(`stats.{key}`), value = value })
	end

	table.insert(rows, { key = "gameTitle", title = Locale.text("stats.game") })
	line("planet", Locale.planetName(data.planet))
	line("bestPlanet", Locale.planetName(math.max(data.bestPlanet, data.planet)))
	line("level", Locale.number((Economy.level(data.xp))))
	line("launches", Locale.number(data.rebirths))
	line("reborn", Locale.number(data.reborn))
	line("playTime", if stats then Locale.duration(stats.playTime) else waiting)
	line("eggs", Locale.number(data.eggsTotal))
	line("stardust", Locale.number(data.stardust))

	-- Les créatures : total, rares, puis sorte par sorte.
	local catches = if stats then stats.catches else {}
	local biggestOf = if stats then stats.biggest else {}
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
	line("caught", if stats then Locale.number(total) else waiting)
	line("golden", if stats then Locale.number(golden) else waiting)
	line("rainbow", if stats then Locale.number(rainbow) else waiting)
	for _, species in CreatureConfig.All do
		local count = catches[species] or 0
		local biggest = biggestOf[species]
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
