--!strict
-- Affichage permanent : ressources, progression de la planète, niveau, boutons d'action,
-- bouton de la boutique Robux et temps du boost, consigne du tutoriel et messages courts.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local Skills = require(Shared.Game.Skills)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Kit = require(script.Parent.Kit)
local StorePage = require(script.Parent.Pages.StorePage)

local NOTICE_SECONDS = 2.6

export type ContextButton = { text: string, color: Color3, run: () -> () }

export type Menus = {
	machines: () -> (),
	trees: () -> (),
	animals: () -> (),
	skills: () -> (),
	rebirth: () -> (),
	reborn: () -> (), -- le rebirth (retour à la planète 1)
	settings: () -> (),
	stats: () -> (), -- les statistiques du joueur (bouton 📊)
	daily: () -> (), -- le cadeau du jour (bouton 🎁)
	book: () -> (), -- le carnet de collection (bouton 📖)
	store: () -> (),
	auto: () -> (), -- le mode Auto : la fenêtre qui le débloque, puis marche / arrêt
	-- La colonne de gauche a changé de hauteur : `bottom` est le premier pixel libre dessous
	-- (le panneau « Aller à » s'y place).
	leftColumn: (bottom: number) -> (),
}

-- Quels boutons de menu montrer, et lequel faire clignoter ("machines", "trees" ou "skills").
export type SideButtons = {
	planet: boolean, -- machines et arbres
	machines: boolean, -- faux sur une planète terminée
	animals: boolean, -- accessibles de partout, dès le premier œuf
	skills: boolean, -- accessibles de partout, dès le premier niveau gagné
	rebirth: boolean,
	reborn: boolean,
	settings: boolean, -- les paramètres (visites, échange automatique)
	highlight: string?,
}

export type Hud = {
	refresh: (self: Hud) -> (),
	notice: (self: Hud, text: string) -> (),
	hint: (self: Hud, text: string?) -> (),
	-- Jusqu'à deux boutons au bas de l'écran.
	context: (self: Hud, buttons: { ContextButton }) -> (),
	sideButtons: (self: Hud, shown: SideButtons) -> (),
	-- Le texte du bouton de décollage (« Niveau suivant » sur la planète 11).
	rebirthLabel: (self: Hud, text: string) -> (),
	-- Le bouton Auto : "locked", "off" ou "on" ; nil le cache.
	auto: (self: Hud, state: string?) -> (),
	-- La créature recherchée (« 🎯 Coccinelle 2/5 ») ; nil cache le panneau.
	wanted: (self: Hud, text: string?) -> (),
	-- Le bouton 🎁 : "ready" (cadeau à prendre, il bat), "done" (pris aujourd'hui) ; nil le cache.
	daily: (self: Hud, state: string?) -> (),
	-- Le bouton 📖 : vrai le fait battre (une page complète attend sa récompense).
	book: (self: Hud, ready: boolean) -> (),
}

local Hud = {}

function Hud.new(menus: Menus): Hud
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
		Kit.corner(dot, if index >= 3 then 5 else 13)
		if index == 4 then
			-- Un losange, pour la Poussière d'étoile.
			dot.Size = UDim2.fromOffset(21, 21)
			dot.Position = UDim2.fromOffset(15, y + 10)
			dot.Rotation = 45
		end
		local name = Kit.label(resources, UDim2.fromOffset(130, 17), UDim2.fromOffset(48, y), 16)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Kit.Colors.Soft
		name.Text = Locale.text(nameKey)
		local value = Kit.label(resources, UDim2.fromOffset(130, 28), UDim2.fromOffset(48, y + 15), 26)
		value.TextXAlignment = Enum.TextXAlignment.Left
		for _, part in { dot, name, value } :: { GuiObject } do
			part:SetAttribute("Row", index)
		end
		return value
	end
	local coins = resourceRow(1, Kit.Colors.Coins, "hud.coins")
	local leaves = resourceRow(2, Kit.Colors.Leaves, "hud.leaves")
	local blocks = resourceRow(3, Kit.Colors.Blocks, "hud.blocks")
	-- La Poussière d'étoile : une quatrième ligne, dès qu'on en a gagné.
	local stardust = resourceRow(4, Kit.Colors.Stardust, "hud.stardust")
	-- Les statistiques : un petit bouton à droite des ressources.
	local statsButton = Kit.button(root, UDim2.fromOffset(46, 46), UDim2.fromOffset(206, 8), Kit.Colors.Blue, menus.stats)
	statsButton.Text = "📊"
	statsButton.TextSize = 24
	-- Le cadeau du jour, puis le carnet, sous les statistiques : un bouton bat tant que quelque
	-- chose y attend le joueur.
	local function smallButton(y: number, text: string, color: Color3, run: () -> ()): (TextButton, (on: boolean) -> ())
		local button = Kit.button(root, UDim2.fromOffset(46, 46), UDim2.fromOffset(206, y), color, run)
		button.Text = text
		button.TextSize = 24
		local scale = button:FindFirstChild("Press") :: UIScale -- voir Kit.button
		local pulse = TweenService:Create(
			scale,
			TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.15 }
		)
		return button, function(on: boolean)
			if on then
				if pulse.PlaybackState ~= Enum.PlaybackState.Playing then
					pulse:Play()
				end
			else
				pulse:Cancel()
				scale.Scale = 1
			end
		end
	end
	local dailyButton, dailyPulse = smallButton(60, "🎁", Kit.Colors.Green, menus.daily)
	local bookButton, bookPulse = smallButton(112, "📖", Kit.Colors.Blue, menus.book)
	local stardustShown = false

	-- La boutique Robux, sous les ressources, et à côté le bouton du mode Auto ; dessous, le
	-- temps de boost qui reste.
	local store = Kit.button(root, UDim2.fromOffset(104, 46), UDim2.fromOffset(10, 172), Color3.fromRGB(225, 160, 30), menus.store)
	store.Text = Locale.text("store.button")
	store.TextSize = 20
	local autoButton = Kit.button(root, UDim2.fromOffset(80, 46), UDim2.fromOffset(120, 172), Kit.Colors.Grey, menus.auto)
	autoButton.TextSize = 19
	autoButton.Text = Locale.text("auto.locked")
	local boostPanel = Kit.frame(root, UDim2.fromOffset(190, 36), UDim2.fromOffset(10, 224))
	-- La créature recherchée, sous le boost.
	local wantedPanel = Kit.frame(root, UDim2.fromOffset(190, 36), UDim2.fromOffset(10, 224))
	wantedPanel.BackgroundColor3 = Color3.fromRGB(60, 120, 70)
	wantedPanel.Visible = false
	local wantedText = Kit.label(wantedPanel, UDim2.new(1, -12, 1, -4), UDim2.fromOffset(6, 2), 20)
	wantedText.TextScaled = true
	local wantedLimit = Instance.new("UITextSizeConstraint")
	wantedLimit.MaxTextSize = 20
	wantedLimit.Parent = wantedText
	-- Boost et créature recherchée s'empilent sous la boutique ; ce qui suit se range dessous.
	local lastBottom = -1
	local function placeWanted()
		local y = boostPanel.Position.Y.Offset
		if boostPanel.Visible then
			y += 42
		end
		wantedPanel.Position = UDim2.fromOffset(10, y)
		if wantedPanel.Visible then
			y += 42
		end
		if y ~= lastBottom then
			lastBottom = y
			menus.leftColumn(y)
		end
	end
	local function placeStardust(shown: boolean)
		stardustShown = shown
		local extra = if shown then 48 else 0
		resources.Size = UDim2.fromOffset(190, 156 + extra)
		store.Position = UDim2.fromOffset(10, 172 + extra)
		autoButton.Position = UDim2.fromOffset(120, 172 + extra)
		boostPanel.Position = UDim2.fromOffset(10, 224 + extra)
		placeWanted()
		for _, child in resources:GetChildren() do
			if child:GetAttribute("Row") == 4 then
				(child :: GuiObject).Visible = shown
			end
		end
	end
	placeStardust(false)

	-- Les compteurs qui montent « sautent » (pas plus d'une fois par moment).
	local JUMP_GAP = 0.5
	local lastValues: { [TextLabel]: number } = {}
	local lastJump: { [TextLabel]: number } = {}
	local function count(label: TextLabel, value: number)
		local before = lastValues[label]
		lastValues[label] = value
		if before and value > before and os.clock() - (lastJump[label] or 0) >= JUMP_GAP then
			lastJump[label] = os.clock()
			Kit.jump(label)
		end
	end
	boostPanel.Visible = false
	local boostText = Kit.label(boostPanel, UDim2.new(1, -12, 1, -4), UDim2.fromOffset(6, 2), 22)
	boostText.TextColor3 = Kit.Colors.Coins

	-- Progression de la planète et niveau, en haut au centre
	local progressPanel = Kit.frame(root, UDim2.fromOffset(330, 88), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	local progressText = Kit.label(progressPanel, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 6), 22)
	progressText.TextScaled = true -- le texte d'une planète terminée est plus long
	local progressLimit = Instance.new("UITextSizeConstraint")
	progressLimit.MaxTextSize = 22
	progressLimit.Parent = progressText
	local _, setProgress = Kit.bar(progressPanel, UDim2.new(1, -28, 0, 16), UDim2.fromOffset(14, 36), Kit.Colors.Green)
	local levelText = Kit.label(progressPanel, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 55), 19)
	levelText.TextXAlignment = Enum.TextXAlignment.Left
	local crystalText = Kit.label(progressPanel, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 55), 19)
	crystalText.TextXAlignment = Enum.TextXAlignment.Right
	crystalText.TextColor3 = Color3.fromRGB(150, 230, 255)
	local _, setXp = Kit.bar(progressPanel, UDim2.new(1, -28, 0, 5), UDim2.fromOffset(14, 78), Kit.Colors.Blue)
	-- L'atout d'une planète générée, sous le reste.
	local perkText = Kit.label(progressPanel, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 88), 18)
	perkText.TextColor3 = Kit.Colors.Coins
	perkText.TextScaled = true
	local perkLimit = Instance.new("UITextSizeConstraint")
	perkLimit.MaxTextSize = 18
	perkLimit.Parent = perkText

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

	-- Boutons à droite, au-dessus du bouton de saut ; ceux qui sont cachés ne laissent pas
	-- de trou.
	local side = Instance.new("Frame")
	side.Size = UDim2.fromOffset(150, 256)
	-- Même avec quatre boutons, un petit téléphone les garde au-dessus du saut.
	side.Position = UDim2.new(1, -160, 0, 56)
	side.BackgroundTransparency = 1
	side.Parent = root
	local sideLayout = Instance.new("UIListLayout")
	sideLayout.Padding = UDim.new(0, 6)
	sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sideLayout.Parent = side

	local sideButtonList: { [string]: TextButton } = {}
	local pulses: { [string]: { scale: UIScale, tween: Tween } } = {}
	local function sideButton(order: number, name: string, color: Color3, run: () -> ())
		local button = Kit.button(side, UDim2.fromOffset(150, 46), UDim2.new(), color, run)
		button.LayoutOrder = order
		button.Text = Locale.text(`button.{name}`)
		button.TextSize = 22
		button.Visible = false
		local scale = button:FindFirstChild("Press") :: UIScale -- voir Kit.button
		local tween = TweenService:Create(
			scale,
			TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		)
		sideButtonList[name] = button
		pulses[name] = { scale = scale, tween = tween }
	end
	sideButton(1, "machines", Kit.Colors.Blue, menus.machines)
	sideButton(2, "trees", Kit.Colors.Green, menus.trees)
	sideButton(3, "animals", Color3.fromRGB(170, 100, 220), menus.animals)
	sideButton(4, "skills", Color3.fromRGB(35, 170, 175), menus.skills)
	sideButton(5, "rebirth", Kit.Colors.Orange, menus.rebirth)
	sideButton(6, "settings", Color3.fromRGB(225, 95, 155), menus.settings)
	sideButton(7, "reborn", Color3.fromRGB(235, 180, 30), menus.reborn)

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
			local kind = PlanetCatalog.get(data.planet)
			if not kind then
				return
			end
			-- Le boost du joueur et la pluie dorée du serveur partagent le même panneau.
			local rain = StorePage.rainLeft()
			boostPanel.Visible = data.boost > 0 or rain > 0
			placeWanted()
			local parts = {}
			if data.boost > 0 then
				table.insert(parts, Locale.text("store.boost.hud", { time = StorePage.boostTime(data.boost) }))
			end
			if rain > 0 then
				table.insert(parts, Locale.text("store.goldRain.hud", { time = StorePage.boostTime(rain) }))
			end
			if #parts > 0 then
				boostText.Text = table.concat(parts, "  ")
			end
			coins.Text = Locale.number(data.coins)
			count(coins, data.coins)
			leaves.Text = `{Locale.number(data.leaves)} / {Locale.number(Economy.bagCapacity(data))}`
			leaves.TextColor3 = if data.leaves >= Economy.bagCapacity(data) then Kit.Colors.Red else Kit.Colors.Text
			blocks.Text = Locale.number(data.blocks)
			local hasStardust = data.stardust > 0 or #data.history > 0
			if hasStardust ~= stardustShown then
				placeStardust(hasStardust)
			end
			stardust.Text = Locale.number(data.stardust)
			count(stardust, data.stardust)

			local visit = ClientState.visit
			local guest = ClientState.guest
			if guest then
				-- En visite : chez qui l'on est et, pour sa planète en cours, son avancement.
				local theirs = guest.visit
				local planet = if theirs then theirs.planet else guest.data.planet
				local ratio = if theirs
					then 1
					else guest.placed / CubeSphere.tileCount(PlanetCatalog.get(planet).TilesPerEdge)
				progressText.Text = Locale.text(if theirs then "hud.guestVisit" else "hud.guest", {
					name = guest.owner,
					planet = Locale.planetName(planet),
					percent = math.floor(ratio * 100),
				})
				setProgress(ratio)
			elseif visit then
				-- Sur une planète terminée : la Poussière d'étoile à la place de la progression.
				progressText.Text = Locale.text("hud.visit", {
					planet = Locale.planetName(visit.planet),
					n = Locale.number(data.stardust),
				})
				setProgress(1)
			else
				local total = CubeSphere.tileCount(kind.TilesPerEdge)
				local ratio = ClientState.placed / total
				-- Arrondi vers le bas : 100 % seulement quand la planète est vraiment finie.
				progressText.Text = Locale.text("hud.progress", {
					planet = Locale.planetName(data.planet),
					percent = math.floor(ratio * 100),
				})
				setProgress(ratio)
			end
			-- L'atout ne concerne que le propriétaire de la planète.
			local perk = if guest then nil else Locale.perkLine(if visit then visit.planet else data.planet)
			perkText.Text = perk or ""
			progressPanel.Size = UDim2.fromOffset(330, if perk then 114 else 88)
			hintPanel.Position = UDim2.new(0.5, 0, 0, if perk then 130 else 104)
			local level, current, needed = Economy.level(data.xp)
			levelText.Text = Locale.text("hud.level", { n = level })
			setXp(current / needed)
			-- Les cristaux restent un bonus caché : seul le nombre de rebirths se voit.
			crystalText.Text = if data.reborn > 0 then Locale.text("hud.reborn", { n = data.reborn }) else ""
			-- Le nombre de points à dépenser reste visible sur le bouton.
			local points = Skills.points(data)
			sideButtonList.skills.Text = if points > 0
				then `{Locale.text("button.skills")} ({points})`
				else Locale.text("button.skills")
			sideButtonList.skills.TextSize = if points > 0 then 18 else 20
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

		rebirthLabel = function(_, text: string)
			sideButtonList.rebirth.Text = text
		end,

		wanted = function(_, text: string?)
			local before = wantedText.Text
			wantedPanel.Visible = text ~= nil
			placeWanted()
			wantedText.Text = text or ""
			if text and text ~= before then
				Kit.jump(wantedText)
			end
		end,

		auto = function(_, state: string?)
			autoButton.Visible = state ~= nil
			if state then
				autoButton.Text = Locale.text(`auto.{state}`)
				autoButton.BackgroundColor3 = if state == "on" then Kit.Colors.Green
					elseif state == "off" then Kit.Colors.Blue
					else Kit.Colors.Grey
			end
		end,

		daily = function(_, state: string?)
			dailyButton.Visible = state ~= nil
			dailyButton.BackgroundColor3 = if state == "ready" then Kit.Colors.Green else Kit.Colors.Blue
			dailyPulse(state == "ready")
		end,

		book = function(_, ready: boolean)
			bookButton.BackgroundColor3 = if ready then Kit.Colors.Green else Kit.Colors.Blue
			bookPulse(ready)
		end,

		sideButtons = function(_, shown: SideButtons)
			sideButtonList.machines.Visible = shown.planet and shown.machines
			sideButtonList.trees.Visible = shown.planet
			sideButtonList.animals.Visible = shown.animals
			sideButtonList.skills.Visible = shown.skills
			sideButtonList.rebirth.Visible = shown.rebirth
			sideButtonList.reborn.Visible = shown.reborn
			sideButtonList.settings.Visible = shown.settings
			for name, pulse in pulses do
				if shown.highlight == name and sideButtonList[name].Visible then
					if pulse.tween.PlaybackState ~= Enum.PlaybackState.Playing then
						pulse.tween:Play()
					end
				else
					pulse.tween:Cancel()
					pulse.scale.Scale = 1
				end
			end
		end,
	}
end

return Hud
