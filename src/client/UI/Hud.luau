--!strict
-- Affichage permanent : ressources, progression de la planète, niveau, boutons d'action,
-- consigne du tutoriel et messages courts.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Kit = require(script.Parent.Kit)

local NOTICE_SECONDS = 2.6

export type ContextButton = { text: string, color: Color3, run: () -> () }

export type Hud = {
	refresh: (self: Hud) -> (),
	notice: (self: Hud, text: string) -> (),
	hint: (self: Hud, text: string?) -> (),
	-- Jusqu'à deux boutons au bas de l'écran.
	context: (self: Hud, buttons: { ContextButton }) -> (),
	sideButtons: (self: Hud, machines: boolean, rebirth: boolean, highlightMachines: boolean) -> (),
}

local Hud = {}

function Hud.new(openMachines: () -> (), openRebirth: () -> ()): Hud
	local gui = Kit.screen("Hud", 1)
	local root = Kit.root(gui)

	-- Ressources, en haut à gauche
	local resources = Kit.frame(root, UDim2.fromOffset(190, 156), UDim2.fromOffset(10, 8))
	local function resourceRow(index: number, color: Color3, nameKey: string): TextLabel
		local y = 10 + (index - 1) * 48
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(26, 26)
		dot.Position = UDim2.fromOffset(12, y + 8)
		dot.BackgroundColor3 = color
		dot.BorderSizePixel = 0
		dot.Parent = resources
		Kit.corner(dot, if index == 3 then 5 else 13)
		local name = Kit.label(resources, UDim2.fromOffset(130, 17), UDim2.fromOffset(48, y), 16)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Kit.Colors.Soft
		name.Text = Locale.text(nameKey)
		local value = Kit.label(resources, UDim2.fromOffset(130, 28), UDim2.fromOffset(48, y + 15), 26)
		value.TextXAlignment = Enum.TextXAlignment.Left
		return value
	end
	local coins = resourceRow(1, Kit.Colors.Coins, "hud.coins")
	local leaves = resourceRow(2, Kit.Colors.Leaves, "hud.leaves")
	local blocks = resourceRow(3, Kit.Colors.Blocks, "hud.blocks")

	-- Progression de la planète et niveau, en haut au centre
	local progressPanel = Kit.frame(root, UDim2.fromOffset(330, 88), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	local progressText = Kit.label(progressPanel, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 6), 22)
	local _, setProgress = Kit.bar(progressPanel, UDim2.new(1, -28, 0, 16), UDim2.fromOffset(14, 36), Kit.Colors.Green)
	local levelText = Kit.label(progressPanel, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 55), 19)
	levelText.TextXAlignment = Enum.TextXAlignment.Left
	local crystalText = Kit.label(progressPanel, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 55), 19)
	crystalText.TextXAlignment = Enum.TextXAlignment.Right
	crystalText.TextColor3 = Color3.fromRGB(150, 230, 255)
	local _, setXp = Kit.bar(progressPanel, UDim2.new(1, -28, 0, 5), UDim2.fromOffset(14, 78), Kit.Colors.Blue)

	local hintPanel = Kit.frame(root, UDim2.fromOffset(380, 50), UDim2.new(0.5, 0, 0, 104), Vector2.new(0.5, 0))
	hintPanel.BackgroundColor3 = Kit.Colors.Orange
	hintPanel.Visible = false
	local hintText = Kit.label(hintPanel, UDim2.new(1, -16, 1, -4), UDim2.fromOffset(8, 2), 21)

	local noticeText = Kit.label(root, UDim2.fromOffset(520, 60), UDim2.new(0.5, -260, 0.33, 0), 28)
	local noticeStroke = Instance.new("UIStroke")
	noticeStroke.Thickness = 2.5
	noticeStroke.Color = Kit.Colors.Panel
	noticeStroke.Parent = noticeText
	local noticeToken = 0

	-- Boutons à droite, au-dessus du bouton de saut
	local machinesButton =
		Kit.button(root, UDim2.fromOffset(150, 64), UDim2.new(1, -160, 0.28, 0), Kit.Colors.Blue, openMachines)
	machinesButton.Text = Locale.text("button.machines")
	local pulse = Instance.new("UIScale")
	pulse.Parent = machinesButton
	local pulsing = TweenService:Create(
		pulse,
		TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.14 }
	)
	local rebirthButton =
		Kit.button(root, UDim2.fromOffset(150, 64), UDim2.new(1, -160, 0.28, 76), Kit.Colors.Orange, openRebirth)
	rebirthButton.Text = Locale.text("button.rebirth")
	machinesButton.Visible = false
	rebirthButton.Visible = false

	-- Boutons contextuels, en bas au centre, entre le joystick et le saut
	local actions: { () -> () } = {}
	local contextButtons: { TextButton } = {}
	for index = 1, 2 do
		local button = Kit.button(root, UDim2.fromOffset(210, 66), UDim2.new(), Kit.Colors.Green, function()
			if actions[index] then
				actions[index]()
			end
		end)
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Visible = false
		contextButtons[index] = button
	end

	return {
		refresh = function(_)
			local data = ClientState.data
			local kind = PlanetCatalog.Planets[data.planet]
			if not kind then
				return
			end
			coins.Text = tostring(data.coins)
			leaves.Text = `{data.leaves} / {Economy.bagCapacity(data)}`
			leaves.TextColor3 = if data.leaves >= Economy.bagCapacity(data) then Kit.Colors.Red else Kit.Colors.Text
			blocks.Text = tostring(data.blocks)

			local total = CubeSphere.tileCount(kind.TilesPerEdge)
			local ratio = ClientState.placed / total
			-- Arrondi vers le bas : 100 % seulement quand la planète est vraiment finie.
			progressText.Text = Locale.text("hud.progress", {
				planet = Locale.text(`planet.{kind.Key}`),
				percent = math.floor(ratio * 100),
			})
			setProgress(ratio)
			local level, current, needed = Economy.level(data.xp)
			levelText.Text = Locale.text("hud.level", { n = level })
			setXp(current / needed)
			crystalText.Text = if data.crystals > 0 then Locale.text("hud.crystals", { n = data.crystals }) else ""
		end,

		notice = function(_, text: string)
			noticeToken += 1
			local mine = noticeToken
			noticeText.Text = text
			noticeText.TextTransparency = 0
			noticeStroke.Transparency = 0
			task.delay(NOTICE_SECONDS, function()
				if mine == noticeToken then
					noticeText.Text = ""
				end
			end)
		end,

		hint = function(_, text: string?)
			hintPanel.Visible = text ~= nil
			hintText.Text = text or ""
		end,

		context = function(_, buttons: { ContextButton })
			for index, button in contextButtons do
				local entry = buttons[index]
				button.Visible = entry ~= nil
				if entry then
					button.Text = entry.text
					button.BackgroundColor3 = entry.color
					actions[index] = entry.run
					local offset = if #buttons > 1 then (index - 1.5) * 222 else 0
					button.Position = UDim2.new(0.5, offset, 1, -14)
				end
			end
		end,

		sideButtons = function(_, machines: boolean, rebirth: boolean, highlight: boolean)
			machinesButton.Visible = machines
			rebirthButton.Visible = rebirth
			if highlight and machines then
				if pulsing.PlaybackState ~= Enum.PlaybackState.Playing then
					pulsing:Play()
				end
			else
				pulsing:Cancel()
				pulse.Scale = 1
			end
		end,
	}
end

return Hud
