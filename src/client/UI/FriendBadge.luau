--!strict
-- Le bonus d'amis : une petite pastille « Amis +20 % » dans la barre des bonus, en bas de
-- l'écran, toujours visible (« +0 % » sans ami sur le serveur). Un appui montre au-dessus
-- qui est là et la règle du bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Locale = require(Shared.Locale)

local BonusBar = require(script.Parent.BonusBar)
local Kit = require(script.Parent.Kit)

local PINK = Color3.fromRGB(255, 130, 190)

export type FriendBadge = {
	-- `names` : les amis présents ; `percent` : le bonus qu'ils donnent.
	set: (self: FriendBadge, names: { string }, percent: number) -> (),
}

local FriendBadge = {}

function FriendBadge.new(bar: BonusBar.BonusBar): FriendBadge
	-- Au-dessus de la barre et des boutons du bas, au milieu.
	local listPanel = Kit.frame(bar.root, UDim2.fromOffset(260, 150), UDim2.new(0.5, 0, 1, -46), Vector2.new(0.5, 1))
	listPanel.Visible = false
	bar:add("friends", 1, "friends", PINK, function()
		listPanel.Visible = not listPanel.Visible
	end)
	bar:set("friends", Locale.text("friends.badge", { n = 0 }))

	local title = Kit.label(listPanel, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 6), 20)
	title.Text = Locale.text("friends.title")
	title.TextColor3 = PINK
	local list = Kit.label(listPanel, UDim2.new(1, -16, 0, 70), UDim2.fromOffset(8, 34), 20)
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = Locale.text("friends.none")
	local rule = Kit.label(listPanel, UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 104), 16)
	rule.TextColor3 = Kit.Colors.Soft
	rule.Text = Locale.text("friends.rule", {
		n = math.round(GameConfig.Friends.PerFriend * 100),
		max = GameConfig.Friends.Max,
	})

	return {
		set = function(_, names: { string }, percent: number)
			bar:set("friends", Locale.text("friends.badge", { n = percent }))
			list.Text = if #names > 0 then table.concat(names, "\n") else Locale.text("friends.none")
			-- Une ligne par ami (jusqu'à 7 sur un serveur de 8), puis la règle.
			local lines = math.max(1, #names) * 22
			list.Size = UDim2.new(1, -16, 0, lines)
			rule.Position = UDim2.fromOffset(8, 40 + lines)
			listPanel.Size = UDim2.fromOffset(260, 88 + lines)
		end,
	}
end

return FriendBadge
