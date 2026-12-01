--!strict
-- « Compétences » : trois branches, un point par niveau. Un appui dépense un point, pour
-- toujours (la page le rappelle en bas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkillConfig = require(Shared.Config.SkillConfig)
local Economy = require(Shared.Game.Economy)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.Parent.ClientState)
local Kit = require(script.Parent.Parent.Kit)
local Window = require(script.Parent.Parent.Window)

local SkillPage = {}

-- Ce que la compétence apporte en ce moment.
local function current(key: string): string
	local data = ClientState.data
	if key == "treeSlots" then
		return Locale.text("skills.trees", { n = Economy.treeLimit(data) })
	end
	return Locale.text("skills.now", { n = math.floor(Skills.bonus(data, key) * 100 + 0.5) })
end

function SkillPage.page(branch: string): Window.Page
	local data = ClientState.data
	local points = Skills.points(data)
	local rows: { Window.Row } = {
		{
			title = Locale.text("skills.points", { n = points }),
			buttons = {
				{
					text = Locale.text("button.learnAll"),
					color = if points < 1 then Kit.Colors.Grey else Kit.Colors.Green,
					run = function()
						if points >= 1 then
							ClientState.send("learnAll")
						end
					end,
				},
			},
		},
	}
	for _, skill in SkillConfig.Skills do
		if skill.Branch ~= branch then
			continue
		end
		local key = skill.Key
		local level = Skills.level(data, key)
		local limit = Skills.maxLevel(data, key)
		local full = level >= limit
		local capped = skill.Cap ~= nil and level >= skill.Cap
		local detail = `{Locale.text(`skill.{key}.desc`)}\n{current(key)}`
		if full and not capped then
			detail = `{current(key)}\n{Locale.text("skills.rebirthMore")}`
		end

		local buttons: { Window.Button }
		if full then
			buttons = { { text = Locale.text("button.max"), color = Kit.Colors.Grey, run = function() end } }
		else
			local color = if points < 1 then Kit.Colors.Grey else Kit.Colors.Green
			buttons = {
				{
					text = Locale.text("button.learn"),
					color = color,
					run = function()
						if points >= 1 then
							ClientState.send("learn", key)
						end
					end,
				},
				{
					text = Locale.text("button.learnMax"),
					color = color,
					run = function()
						if points >= 1 then
							ClientState.send("learnMax", key)
						end
					end,
				},
			}
		end
		table.insert(rows, {
			key = key,
			title = `{Locale.text(`skill.{key}`)} · {level}/{limit}`,
			detail = detail,
			buttons = buttons,
		})
	end
	table.insert(rows, { title = "", detail = Locale.text("skills.forever") })

	local tabs = {}
	for _, name in SkillConfig.Branches do
		table.insert(tabs, { key = name, text = Locale.text(`skills.branch.{name}`) })
	end
	return { title = Locale.text("skills.title"), tabs = tabs, tab = branch, rows = rows }
end

return SkillPage
