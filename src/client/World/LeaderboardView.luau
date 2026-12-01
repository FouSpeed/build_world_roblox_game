--!strict
-- Le grand panneau du classement sur l'île (phase 8) : le top 10 de tous les joueurs du jeu, en
-- deux colonnes (rebirths, plus haut niveau du Nexus), avec avatar, nom et score. Le serveur
-- publie les scores dans l'attribut « Leaderboard » ; on les dessine sur les deux faces.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Kit = require(script.Parent.Parent.UI.Kit)

local PIXELS_PER_STUD = 40
local ROW = 46
local MEDALS = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(210, 215, 225), Color3.fromRGB(215, 140, 80) }

local LeaderboardView = {}

-- Une colonne : son titre puis une ligne par joueur.
local function column(parent: Instance, x: number, title: string, entries: { any }, me: number)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0.5, -12, 1, -86)
	frame.Position = UDim2.new(x, 6, 0, 80)
	frame.BackgroundTransparency = 1
	frame.Parent = parent
	local heading = Kit.label(frame, UDim2.new(1, 0, 0, 40), UDim2.new(), 30)
	heading.Text = title
	heading.TextColor3 = Kit.Colors.Soft
	if #entries == 0 then
		local empty = Kit.label(frame, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 60), 24)
		empty.Text = Locale.text("leaderboard.empty")
		empty.TextColor3 = Kit.Colors.Soft
		return
	end
	for rank, entry in entries do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, ROW - 4)
		row.Position = UDim2.fromOffset(0, 44 + (rank - 1) * ROW)
		row.BackgroundColor3 = if entry.id == me then Color3.fromRGB(90, 70, 150) else Kit.Colors.PanelLight
		row.BackgroundTransparency = 0.3
		row.BorderSizePixel = 0
		row.Parent = frame
		Kit.corner(row, 10)
		local place = Kit.label(row, UDim2.fromOffset(44, ROW - 4), UDim2.fromOffset(4, 0), 26)
		place.Text = tostring(rank)
		place.TextColor3 = MEDALS[rank] or Kit.Colors.Text
		local avatar = Instance.new("ImageLabel")
		avatar.Size = UDim2.fromOffset(ROW - 8, ROW - 8)
		avatar.Position = UDim2.fromOffset(50, 2)
		avatar.BackgroundColor3 = Kit.Colors.Panel
		avatar.Image = `rbxthumb://type=AvatarHeadShot&id={entry.id}&w=48&h=48`
		avatar.Parent = row
		Kit.corner(avatar, 18)
		local name = Kit.label(row, UDim2.new(1, -190, 1, 0), UDim2.fromOffset(98, 0), 24)
		name.Text = tostring(entry.name)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextWrapped = false
		local score = Kit.label(row, UDim2.fromOffset(84, ROW - 4), UDim2.new(1, -90, 0, 0), 26)
		score.Text = Locale.number(tonumber(entry.score) or 0)
		score.TextColor3 = Kit.Colors.Coins
		score.TextXAlignment = Enum.TextXAlignment.Right
	end
end

-- Dessine le panneau sur la face avant de `part` ; renvoie de quoi le redessiner.
local function face(part: BasePart): (board: any) -> ()
	local gui = Instance.new("SurfaceGui")
	gui.Name = `Leaderboard{part.Name}`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = part
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Kit.Colors.Panel
	background.BackgroundTransparency = 0.05
	background.BorderSizePixel = 0
	background.Parent = gui
	Kit.corner(background, 24)
	local title = Kit.label(background, UDim2.new(1, -24, 0, 64), UDim2.fromOffset(12, 10), 46)
	title.Text = Locale.text("leaderboard.title")
	title.TextColor3 = Kit.Colors.Coins

	local content: Frame? = nil
	return function(board: any)
		if content then
			content:Destroy()
		end
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundTransparency = 1
		frame.Parent = background
		content = frame
		if not board or not board.ok then
			local waiting = Kit.label(frame, UDim2.new(1, -40, 0, 80), UDim2.new(0, 20, 0.45, 0), 30)
			waiting.Text = Locale.text(if board then "leaderboard.unavailable" else "leaderboard.loading")
			waiting.TextColor3 = Kit.Colors.Soft
			return
		end
		local me = Players.LocalPlayer.UserId
		column(frame, 0, Locale.text("leaderboard.rebirths"), board.rebirths or {}, me)
		column(frame, 0.5, Locale.text("leaderboard.nexus"), board.nexus or {}, me)
	end
end

function LeaderboardView.start()
	local island = workspace:WaitForChild("Island")
	local model = island:WaitForChild("Leaderboard")
	local draws = {
		face(model:WaitForChild("Screen") :: BasePart),
		face(model:WaitForChild("ScreenBack") :: BasePart),
	}
	local function redraw()
		local raw = ReplicatedStorage:GetAttribute("Leaderboard")
		local board = nil
		if type(raw) == "string" then
			local ok, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			board = if ok then decoded else nil
		end
		for _, draw in draws do
			draw(board)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Leaderboard"):Connect(redraw)
	redraw()
end

return LeaderboardView
