--!strict
-- « Autel du rebirth » : où en est le prochain rebirth, et ce que les points de rebirth
-- achètent (places d'animaux, places d'arbres, vitesse). Le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local Altar = require(Shared.Game.Altar)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local AltarPage = {}

function AltarPage.page(): Window.Page
	local data = ClientState.data
	local rows: { Window.Row } = {}
	local level = PlanetCatalog.coreLevel(data.planet)
	local filled = if level then level - 1 else 0
	local required = Altar.requirement(data.reborn + 1)

	table.insert(rows, {
		title = Locale.text("altar.points", { n = data.rebirthPoints }),
		detail = Locale.text("altar.count", {
			n = data.reborn,
			bonus = math.floor(data.reborn * RebirthConfig.SpeedBonus * 100 + 0.5),
		}),
	})
	table.insert(rows, {
		title = Locale.text("altar.next", { level = required }),
		detail = Locale.text("altar.progress", { n = filled }),
	})

	for _, upgrade in RebirthConfig.Altar do
		local key = upgrade.Key
		local price = Altar.price(data, key)
		local buttons: { Window.Button }
		if price then
			local color = if data.rebirthPoints >= price then Kit.Colors.Green else Kit.Colors.Grey
			buttons = {
				{
					text = Locale.text("altar.price", { n = price }),
					color = color,
					run = function()
						ClientState.send("buyAltar", key)
					end,
				},
				{
					text = Locale.text("button.buyMax"),
					color = color,
					run = function()
						ClientState.send("buyMax", "buyAltar", key)
					end,
				},
			}
		else
			buttons = { { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end } }
		end
		local current = Altar.level(data, key)
		local progress = if upgrade.MaxLevel then `{current}/{upgrade.MaxLevel}` else Locale.text("planetShop.level", { n = current })
		table.insert(rows, {
			key = key,
			title = `{Locale.text(`altar.{key}`)} · {progress}`,
			detail = Locale.text(`altar.{key}.desc`, {
				n = if upgrade.Effect == "speed"
					then math.floor(Altar.bonus(data, "speed") * 100 + 0.5)
					else Altar.bonus(data, upgrade.Effect),
			}),
			buttons = buttons,
		})
	end
	return { title = Locale.text("altar.title"), rows = rows }
end

return AltarPage
