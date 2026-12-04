--!strict
-- Affichage permanent : ressources, progression de la planète, niveau, boutons d'action,
-- bouton de la boutique Robux, consigne du tutoriel et messages courts ; les bonus en cours
-- (boost, pluie dorée, pass) dans la barre du bas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Economy = require(Shared.Game.Economy)
local Skills = require(Shared.Game.Skills)
local Store = require(Shared.Game.Store)
local Unlocks = require(Shared.Game.Unlocks)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)
local BonusBar = require(script.Parent.BonusBar)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local TravelBar = require(script.Parent.TravelBar)
local StorePage = require(script.Parent.Pages.StorePage)

local NOTICE_SECONDS = 2.6
local ROUND_SIZE = 56 -- tous les boutons ronds à nom, à gauche comme à droite
local ROW_GAP = 26 -- entre deux rangées : la place du nom
-- La grille sous les ressources (3 + 2 boutons, aussi large que le panneau), nom compris.
local QUICK_HEIGHT = ROUND_SIZE * 2 + ROW_GAP + 28
local SETTINGS_SIZE = 42 -- les paramètres : petit bouton sans nom, à côté des ressources

-- Les pass, dans la barre des bonus quand le joueur les possède : icône et couleur.
local PASS_CHIPS = {
	{ key = "coins", icon = "coins", color = Color3.fromRGB(255, 205, 50) },
	{ key = "animals", icon = "animals", color = Color3.fromRGB(200, 140, 250) },
	{ key = "bigCreatures", icon = "bigCreatures", color = Color3.fromRGB(120, 215, 130) },
	{ key = "pickup", icon = "pickup", color = Color3.fromRGB(255, 160, 60) },
	{ key = "auto", icon = "auto", color = Color3.fromRGB(90, 210, 150) },
}

-- La lune du gain hors ligne : une seule pastille, avec ou sans le pass.
local OFFLINE_COLOR = Color3.fromRGB(150, 190, 255)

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
	offline: () -> (), -- l'explication du gain hors ligne (pastille lune)
	auto: () -> (), -- le mode Auto : la fenêtre qui le débloque, puis marche / arrêt
	travel: (place: string) -> (), -- une destination choisie dans la bulle « Voyage »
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
	-- Le bouton « Voyage » et sa bulle (voir TravelBar.update).
	travel: (self: Hud, here: string, visible: boolean, observatory: boolean) -> (),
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

function Hud.new(bonus: BonusBar.BonusBar, menus: Menus): Hud
	local gui = Kit.screen("Hud", 1)
	local root = Kit.root(gui)

	-- Ressources, en haut à gauche : une icône et un chiffre par ligne, plus gros sur ordinateur.
	local big = GraphicsQuality.device() == "computer"
	local panelWidth = if big then 220 else 190
	local rowHeight = if big then 50 else 40
	local iconSize = if big then 44 else 36
	local valueSize = if big then 36 else 26
	local resources = Kit.frame(root, UDim2.fromOffset(panelWidth, 0), UDim2.fromOffset(10, 8))
	local function resourceRow(index: number, color: Color3, icon: string): TextLabel
		local middle = 6 + (index - 0.5) * rowHeight
		local dot: GuiObject
		local image = Icons.image(icon)
		if image then
			-- L'icône blanche, teinte de la couleur de la ressource.
			local picture = Instance.new("ImageLabel")
			picture.Size = UDim2.fromOffset(iconSize, iconSize)
			picture.BackgroundTransparency = 1
			picture.Image = image
			picture.ImageColor3 = color
			dot = picture
		else
			-- En attendant l'image : un rond, un carré ou un losange de couleur.
			local side = math.floor(iconSize * (if index == 4 then 0.6 else 0.72))
			local shape = Instance.new("Frame")
			shape.Size = UDim2.fromOffset(side, side)
			shape.BackgroundColor3 = color
			shape.BorderSizePixel = 0
			shape.Rotation = if index == 4 then 45 else 0
			Kit.corner(shape, if index >= 3 then 5 else side // 2)
			dot = shape
		end
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromOffset(7 + iconSize / 2, middle)
		dot.Parent = resources
		local left = iconSize + 15
		local value = Kit.label(
			resources,
			UDim2.fromOffset(panelWidth - left - 6, valueSize + 4),
			UDim2.fromOffset(left, middle),
			valueSize
		)
		value.AnchorPoint = Vector2.new(0, 0.5)
		value.TextXAlignment = Enum.TextXAlignment.Left
		value.TextScaled = true -- « 1,2 M / 1,5 M » rétrécit au lieu de déborder
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = valueSize
		limit.Parent = value
		for _, part in { dot, value } :: { GuiObject } do
			part:SetAttribute("Row", index)
		end
		return value
	end
	local coins = resourceRow(1, Kit.Colors.Coins, "coins")
	local leaves = resourceRow(2, Kit.Colors.Leaves, "leaves")
	local blocks = resourceRow(3, Kit.Colors.Blocks, "blocks")
	-- La Poussière d'étoile : une quatrième ligne, dès qu'on en a gagné.
	local stardust = resourceRow(4, Kit.Colors.Stardust, "stardust")
	local stardustShown = false

	-- Sous les ressources, une grille de boutons ronds (3 puis 2), aussi large que le panneau :
	-- boutique, mode Auto, cadeau du jour, carnet et statistiques. Un bouton caché ne laisse pas
	-- de trou ; un bouton bat tant que quelque chose y attend le joueur.
	local quick = Instance.new("Frame")
	quick.Size = UDim2.fromOffset(panelWidth, QUICK_HEIGHT) -- placée par placeStardust
	quick.BackgroundTransparency = 1
	quick.ZIndex = 5 -- la bulle « Voyage » passe devant le reste
	quick.Parent = root
	local quickLayout = Instance.new("UIGridLayout")
	quickLayout.CellSize = UDim2.fromOffset(ROUND_SIZE, ROUND_SIZE)
	quickLayout.CellPadding = UDim2.fromOffset((panelWidth - ROUND_SIZE * 3) / 2, ROW_GAP)
	quickLayout.FillDirectionMaxCells = 3
	quickLayout.SortOrder = Enum.SortOrder.LayoutOrder
	quickLayout.Parent = quick
	local function quickButton(order: number, icon: string, nameKey: string, color: Color3, run: () -> ()): Kit.RoundButton
		local made = Kit.roundButton(quick, ROUND_SIZE, icon, Locale.text(nameKey), color, run)
		made.button.LayoutOrder = order
		return made
	end
	quickButton(1, "store", "store.button", Color3.fromRGB(225, 160, 30), menus.store)
	local autoButton = quickButton(2, "auto_locked", "button.auto", Kit.Colors.Grey, menus.auto)
	local dailyButton = quickButton(3, "daily", "button.daily", Kit.Colors.Green, menus.daily)
	local bookButton = quickButton(4, "book", "button.book", Kit.Colors.Blue, menus.book)
	quickButton(5, "stats", "button.stats", Kit.Colors.Blue, menus.stats)
	local travel: TravelBar.TravelBar
	local travelButton = quickButton(6, "travel", "button.travel", Color3.fromRGB(150, 90, 220), function()
		travel:toggle()
	end)
	travel = TravelBar.new(travelButton.button, menus.travel)
	local dailyPulse = Kit.pulse(dailyButton.button, 1.15)
	local bookPulse = Kit.pulse(bookButton.button, 1.15)

	-- Les bonus en cours vont dans la barre du bas : le boost, la pluie dorée du serveur, puis
	-- les pass achetés (plus bas) ; le bonus d'amis y est déjà (voir FriendBadge).
	bonus:add("boost", 2, "boost", Kit.Colors.Coins)
	bonus:add("goldRain", 3, "goldRain", Color3.fromRGB(255, 205, 50))

	-- Sous les boutons, la créature recherchée.
	local wantedPanel = Kit.frame(root, UDim2.fromOffset(panelWidth, 36), UDim2.new())
	wantedPanel.BackgroundColor3 = Color3.fromRGB(60, 120, 70)
	wantedPanel.Visible = false
	local wantedText = Kit.label(wantedPanel, UDim2.new(1, -12, 1, -4), UDim2.fromOffset(6, 2), 20)
	wantedText.TextScaled = true
	local wantedLimit = Instance.new("UITextSizeConstraint")
	wantedLimit.MaxTextSize = 20
	wantedLimit.Parent = wantedText
	local wantedTop = 0
	local function placeWanted()
		wantedPanel.Position = UDim2.fromOffset(10, wantedTop)
	end
	local function placeStardust(shown: boolean)
		stardustShown = shown
		local height = 12 + (if shown then 4 else 3) * rowHeight
		resources.Size = UDim2.fromOffset(panelWidth, height)
		quick.Position = UDim2.fromOffset(10, height + 16)
		wantedTop = height + 16 + QUICK_HEIGHT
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

	-- La consigne du tutoriel : un bandeau compact, pour laisser voir la planète ; un texte long
	-- rétrécit.
	local hintPanel = Kit.frame(root, UDim2.fromOffset(310, 40), UDim2.new(0.5, 0, 0, 102), Vector2.new(0.5, 0))
	hintPanel.BackgroundColor3 = Kit.Colors.Orange
	hintPanel.BackgroundTransparency = 0.08
	hintPanel.Visible = false
	local hintCorner = hintPanel:FindFirstChildOfClass("UICorner") :: UICorner
	hintCorner.CornerRadius = UDim.new(0.5, 0)
	local hintText = Kit.label(hintPanel, UDim2.new(1, -20, 1, -6), UDim2.fromOffset(10, 3), 19)
	hintText.TextScaled = true
	local hintLimit = Instance.new("UITextSizeConstraint")
	hintLimit.MaxTextSize = 19
	hintLimit.Parent = hintText

	local noticeText = Kit.label(root, UDim2.fromOffset(520, 60), UDim2.new(0.5, -260, 0.33, 0), 28)
	local noticeStroke = Instance.new("UIStroke")
	noticeStroke.Thickness = 2.5
	noticeStroke.Color = Kit.Colors.Panel
	noticeStroke.Parent = noticeText
	local noticeToken = 0
	local function showNotice(text: string)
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
	end

	-- Les pass, dans la barre des bonus : leur seule icône ; un appui rappelle leur nom.
	for index, pass in PASS_CHIPS do
		bonus:add(pass.key, 3 + index, pass.icon, pass.color, function()
			showNotice(Locale.text(`bonus.{pass.key}`))
		end)
	end
	bonus:add("offline", 4 + #PASS_CHIPS, "offline", OFFLINE_COLOR, menus.offline)

	-- Les menus du jeu, à droite : des boutons ronds sur deux colonnes, centrés en hauteur (sous
	-- la liste des joueurs de Roblox, au-dessus du bouton de saut). Ceux qui sont cachés ne
	-- laissent pas de trou.
	local side = Instance.new("Frame")
	side.Size = UDim2.fromOffset(ROUND_SIZE * 2 + 18, ROUND_SIZE * 3 + 3 * ROW_GAP)
	side.AnchorPoint = Vector2.new(1, 0.5)
	side.Position = UDim2.new(1, -14, 0.5, -24)
	side.BackgroundTransparency = 1
	side.Parent = root
	local sideLayout = Instance.new("UIGridLayout")
	sideLayout.CellSize = UDim2.fromOffset(ROUND_SIZE, ROUND_SIZE)
	sideLayout.CellPadding = UDim2.fromOffset(18, ROW_GAP)
	sideLayout.FillDirectionMaxCells = 2
	sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	sideLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sideLayout.Parent = side

	local sideButtonList: { [string]: Kit.RoundButton } = {}
	local pulses: { [string]: (on: boolean) -> () } = {}
	local function sideButton(order: number, name: string, icon: string, color: Color3, run: () -> ()): Kit.RoundButton
		local made = Kit.roundButton(side, ROUND_SIZE, icon, Locale.text(`button.{name}`), color, run)
		made.button.LayoutOrder = order
		made.button.Visible = false
		sideButtonList[name] = made
		pulses[name] = Kit.pulse(made.button, 1.12)
		return made
	end
	sideButton(1, "machines", "machines", Kit.Colors.Blue, menus.machines)
	sideButton(2, "trees", "trees", Kit.Colors.Green, menus.trees)
	sideButton(3, "animals", "animals", Color3.fromRGB(170, 100, 220), menus.animals)
	sideButton(4, "skills", "skills", Color3.fromRGB(35, 170, 175), menus.skills)
	sideButton(5, "rebirth", "rebirth", Kit.Colors.Orange, menus.rebirth)
	sideButton(6, "reborn", "reborn", Color3.fromRGB(235, 180, 30), menus.reborn)
	-- Les paramètres servent rarement : un petit bouton sans nom, en haut à côté des ressources.
	local settings = sideButton(7, "settings", "settings", Kit.Colors.PanelLight, menus.settings)
	settings.button.Parent = root
	settings.button.Size = UDim2.fromOffset(SETTINGS_SIZE, SETTINGS_SIZE)
	settings.button.Position = UDim2.fromOffset(panelWidth + 16, 8)
	settings.icon.TextSize = 24
	settings.name.Visible = false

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
			-- Les bonus en cours, dans la barre du bas : le temps qui reste au boost du joueur et
			-- à la pluie dorée du serveur, puis les pass qu'il possède.
			local rain = StorePage.rainLeft()
			bonus:set("boost", if data.boost > 0
				then Locale.text("store.boost.hud", { time = StorePage.boostTime(data.boost) })
				else nil)
			bonus:set("goldRain", if rain > 0
				then Locale.text("store.goldRain.hud", { time = StorePage.boostTime(rain) })
				else nil)
			for _, pass in PASS_CHIPS do
				bonus:set(pass.key, if Store.owns(data, pass.key) then "" else nil)
			end
			-- Dès le premier animal : avant, partir ne rapporte presque rien.
			bonus:set("offline", if Unlocks.animals(data) then "" else nil)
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
			hintPanel.Position = UDim2.new(0.5, 0, 0, if perk then 128 else 102)
			local level, current, needed = Economy.level(data.xp)
			levelText.Text = Locale.text("hud.level", { n = level })
			setXp(current / needed)
			-- Les cristaux restent un bonus caché : seul le nombre de rebirths se voit.
			crystalText.Text = if data.reborn > 0 then Locale.text("hud.reborn", { n = data.reborn }) else ""
			-- Le nombre de points à dépenser reste visible : une pastille sur le bouton.
			local points = Skills.points(data)
			local badge = sideButtonList.skills.badge
			badge.Visible = points > 0
			badge.Text = if points > 99 then "99+" else tostring(points)
			badge.Size = UDim2.fromOffset(if points > 9 then 34 else 24, 24)
		end,

		notice = function(_, text: string)
			showNotice(text)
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
					button.Position = UDim2.new(0.5, offset, 1, -46) -- au-dessus de la barre des bonus
				end
			end
		end,

		rebirthLabel = function(_, text: string)
			sideButtonList.rebirth.name.Text = text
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
			-- Verrouillé : un cadenas sur fond gris ; en marche : le robot sur fond vert.
			autoButton.button.Visible = state ~= nil
			if state then
				autoButton.setIcon(if state == "locked" then "auto_locked" else "auto")
				autoButton.button.BackgroundColor3 = if state == "on" then Kit.Colors.Green
					elseif state == "off" then Kit.Colors.Blue
					else Kit.Colors.Grey
			end
		end,

		daily = function(_, state: string?)
			dailyButton.button.Visible = state ~= nil
			dailyButton.button.BackgroundColor3 = if state == "ready" then Kit.Colors.Green else Kit.Colors.Blue
			dailyPulse(state == "ready")
		end,

		book = function(_, ready: boolean)
			bookButton.button.BackgroundColor3 = if ready then Kit.Colors.Green else Kit.Colors.Blue
			bookPulse(ready)
		end,

		travel = function(_, here: string, visible: boolean, observatory: boolean)
			travel:update(here, visible, observatory)
		end,

		sideButtons = function(_, shown: SideButtons)
			local visible: { [string]: boolean } = {
				machines = shown.planet and shown.machines,
				trees = shown.planet,
				animals = shown.animals,
				skills = shown.skills,
				rebirth = shown.rebirth,
				reborn = shown.reborn,
				settings = shown.settings,
			}
			for name, made in sideButtonList do
				made.button.Visible = visible[name] == true
				pulses[name](shown.highlight == name and made.button.Visible)
			end
		end,
	}
end

return Hud
