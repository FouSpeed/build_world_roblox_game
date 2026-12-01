--!strict
-- La fenêtre qui débloque le mode Auto : « Tu aimes le jeu ? Oui » puis « Mettre le jeu en
-- favori ? Oui ». Le favori passe par la vraie fenêtre de Roblox et n'est compté que s'il est
-- accepté. Le « J'aime » ne peut pas être donné ni vérifié par un script : on croit le joueur.

local AvatarEditorService = game:GetService("AvatarEditorService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Kit)

local CLOSE_DELAY = 1.6
local FAVORITE_TIMEOUT = 60

export type AutoUnlock = {
	open: (self: AutoUnlock) -> (),
	close: (self: AutoUnlock) -> (),
}

local AutoUnlock = {}

-- Demande le favori à Roblox ; `done(ok, studio)` : accepté, ou fait semblant dans Studio
-- (le lieu n'y est souvent pas publié, la fenêtre de Roblox ne peut alors pas réussir).
local function askFavorite(done: (boolean, boolean) -> ())
	local studio = RunService:IsStudio()
	local placeId = game.PlaceId
	if placeId == 0 then
		done(studio, true)
		return
	end
	local finished = false
	local function finish(ok: boolean, simulated: boolean)
		if not finished then
			finished = true
			done(ok, simulated)
		end
	end
	local connection: RBXScriptConnection
	connection = AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(result: Enum.AvatarPromptResult)
		connection:Disconnect()
		if result == Enum.AvatarPromptResult.Success then
			finish(true, false)
		else
			finish(studio, true)
		end
	end)
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(placeId, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		connection:Disconnect()
		finish(studio, true)
		return
	end
	task.delay(FAVORITE_TIMEOUT, function()
		connection:Disconnect()
		finish(false, false)
	end)
end

function AutoUnlock.new(onUnlocked: () -> ()): AutoUnlock
	local gui = Kit.screen("AutoUnlock", 4)
	local root = Kit.root(gui)
	local panel = Kit.frame(root, UDim2.fromOffset(470, 340), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.BackgroundTransparency = 0.02
	panel.Visible = false

	local title = Kit.label(panel, UDim2.new(1, -80, 0, 36), UDim2.fromOffset(20, 12), 28)
	title.Text = Locale.text("auto.title")
	title.TextColor3 = Kit.Colors.Coins
	local explain = Kit.label(panel, UDim2.new(1, -40, 0, 44), UDim2.fromOffset(20, 50), 18)
	explain.Text = Locale.text("auto.explain")
	explain.TextColor3 = Kit.Colors.Soft

	local liked, favorited, asking, unlocked = false, false, false, false
	local status = Kit.label(panel, UDim2.new(1, -40, 0, 40), UDim2.fromOffset(20, 290), 20)

	local function close()
		panel.Visible = false
	end
	local closeButton = Kit.button(panel, UDim2.fromOffset(46, 46), UDim2.new(1, -56, 0, 10), Kit.Colors.Red, close)
	closeButton.Text = "✕"

	-- Une ligne : la question, une aide plus petite et le bouton « Oui ».
	local function row(y: number, question: string, hint: string, run: () -> ()): TextButton
		local box = Kit.frame(panel, UDim2.new(1, -40, 0, 84), UDim2.fromOffset(20, y))
		box.BackgroundColor3 = Kit.Colors.PanelLight
		local text = Kit.label(box, UDim2.new(1, -150, 0, 34), UDim2.fromOffset(14, 8), 23)
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Text = Locale.text(question)
		local small = Kit.label(box, UDim2.new(1, -150, 0, 30), UDim2.fromOffset(14, 44), 16)
		small.TextXAlignment = Enum.TextXAlignment.Left
		small.TextColor3 = Kit.Colors.Soft
		small.Text = Locale.text(hint)
		local button = Kit.button(box, UDim2.fromOffset(116, 60), UDim2.new(1, -128, 0, 12), Kit.Colors.Green, run)
		button.Text = Locale.text("auto.yes")
		button.TextSize = 28
		return button
	end

	local likeButton: TextButton
	local favoriteButton: TextButton

	local function refresh()
		likeButton.Text = Locale.text(if liked then "auto.done" else "auto.yes")
		likeButton.BackgroundColor3 = if liked then Kit.Colors.Grey else Kit.Colors.Green
		favoriteButton.Text = if favorited then Locale.text("auto.done") elseif asking then "…" else Locale.text("auto.yes")
		favoriteButton.BackgroundColor3 = if favorited or asking then Kit.Colors.Grey else Kit.Colors.Green
	end

	local function check()
		refresh()
		if liked and favorited and not unlocked then
			unlocked = true
			status.Text = Locale.text("auto.unlocked")
			status.TextColor3 = Kit.Colors.Green
			onUnlocked()
			task.delay(CLOSE_DELAY, close)
		end
	end

	likeButton = row(104, "auto.like", "auto.likeHint", function()
		liked = true
		check()
	end)
	favoriteButton = row(196, "auto.favorite", "auto.favoriteHint", function()
		if favorited or asking then
			return
		end
		asking = true
		status.Text = ""
		refresh()
		askFavorite(function(ok: boolean, simulated: boolean)
			asking = false
			favorited = ok
			if ok and simulated then
				status.Text = Locale.text("auto.favoriteStudio")
				status.TextColor3 = Kit.Colors.Soft
			elseif not ok then
				status.Text = Locale.text("auto.favoriteFailed")
				status.TextColor3 = Kit.Colors.Red
			end
			check()
		end)
	end)
	refresh()

	return {
		open = function(_)
			if unlocked then
				return
			end
			panel.Visible = true
		end,
		close = function(_)
			close()
		end,
	}
end

return AutoUnlock
