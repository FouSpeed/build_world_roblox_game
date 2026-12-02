--!strict
-- Le bonus d'amis à l'écran : « 👥 Amis : +20 % » sous le voyage rapide, toujours visible (« +0 % » sans
-- ami sur le serveur). Un appui montre qui est là et la règle du bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

export type FriendBadge = {
	-- `names` : les amis présents ; `percent` : le bonus qu'ils donnent.
	set: (self: FriendBadge, names: { string }, percent: number) -> (),
	-- Le haut du bouton (il suit le voyage rapide quand la colonne de gauche grandit).
	place: (self: FriendBadge, top: number) -> (),
}

local FriendBadge = {}

function FriendBadge.new(): FriendBadge
	local gui = Kit.screen("Friends", 1)
	local root = Kit.root(gui)
	local listPanel: Frame
	local button = Kit.button(root, UDim2.fromOffset(190, 42), UDim2.fromOffset(10, 356), Color3.fromRGB(225, 95, 155), function()
		listPanel.Visible = not listPanel.Visible
	end)
	button.TextSize = 21
	button.Text = Locale.text("friends.badge", { n = 0 }) -- toujours visible, « +0 % » sans ami

	listPanel = Kit.frame(root, UDim2.fromOffset(260, 150), UDim2.fromOffset(10, 404))
	listPanel.Visible = false
	local title = Kit.label(listPanel, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 6), 20)
	title.Text = Locale.text("friends.title")
	title.TextColor3 = Color3.fromRGB(255, 170, 210)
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
			button.Text = Locale.text("friends.badge", { n = percent })
			list.Text = if #names > 0 then table.concat(names, "\n") else Locale.text("friends.none")
			-- Une ligne par ami (jusqu'à 7 sur un serveur de 8), puis la règle.
			local lines = math.max(1, #names) * 22
			list.Size = UDim2.new(1, -16, 0, lines)
			rule.Position = UDim2.fromOffset(8, 40 + lines)
			listPanel.Size = UDim2.fromOffset(260, 88 + lines)
		end,
		place = function(_, top: number)
			button.Position = UDim2.fromOffset(10, top)
			listPanel.Position = UDim2.fromOffset(10, top + 48)
		end,
	}
end

return FriendBadge
