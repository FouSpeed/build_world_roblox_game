--!strict
-- Les structures des œufs et des graines sur l'île (phase 7) : leur nom et leur prix de loin,
-- le panneau de près (StandPanel : chances, garantie, boutons), les touches E / R / T / F
-- (invites sans bulle quand le panneau est là), et les animations : l'œuf tourne, tremble puis
-- éclate à la couleur de la rareté ; la graine germe.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local Loot = require(Shared.Game.Loot)
local Store = require(Shared.Game.Store)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Shapes = require(script.Parent.Shapes)
local StandPanel = require(script.Parent.StandPanel)

export type StandView = {
	-- Remet à jour les panneaux (prix, garantie, planète, joueur concerné ou non).
	refresh: (self: StandView) -> (),
	update: (self: StandView, dt: number) -> (),
	-- L'œuf de ce tirage tremble puis éclate ; `done` est appelé après l'éclat, `finished` quand
	-- l'œuf est revenu à sa place (on peut en ouvrir un autre).
	hatch: (self: StandView, tier: string, color: Color3, done: () -> (), finished: (() -> ())?) -> (),
	-- Vrai pendant qu'un œuf de cette structure éclot.
	hatching: (self: StandView, tier: string) -> boolean,
	-- La structure d'œufs en ouverture automatique (nil : aucune).
	setAuto: (self: StandView, tier: string?) -> (),
	-- La graine de ce tirage germe.
	sprout: (self: StandView, tier: string) -> (),
}

type Stand = {
	kind: string,
	tier: string,
	model: Model,
	label: TextLabel?,
	egg: BasePart?,
	eggBase: CFrame?,
	seed: BasePart?,
	ring: BasePart?,
	ringBase: CFrame?,
	board: BillboardGui?, -- le nom et le prix, vus de loin
	panel: StandPanel.StandPanel?,
	panelMode: boolean, -- le panneau remplace les bulles des invites
	near: boolean, -- l'invite principale est montrée : le joueur est devant
	prompts: { ProximityPrompt },
	primary: ProximityPrompt?,
	odds: ProximityPrompt?,
	batch: ProximityPrompt?,
	third: ProximityPrompt?, -- Auto (œufs) ou Max (graines)
	busy: boolean,
}

-- Ce que font les boutons et les touches : `open` (E) ouvrir ou acheter 1 ; `odds` (F, « ? »)
-- toutes les chances ; `batch` (R) en ouvrir ou acheter `LootConfig.Batch` ; `buyMax`
-- (T, graines) autant que possible ; `auto` (T, œufs) ouvrir en automatique ; `left` : le
-- joueur s'est éloigné de la structure.
export type Handlers = {
	open: (kind: string, tier: string) -> (),
	odds: (kind: string, tier: string) -> (),
	buyMax: (kind: string, tier: string) -> (),
	batch: (kind: string, tier: string) -> (),
	auto: (tier: string) -> (),
	left: (kind: string, tier: string) -> (),
}

local StandView = {}

local function addPrompt(parent: Instance, key: Enum.KeyCode, pad: Enum.KeyCode, row: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.MaxActivationDistance = GameConfig.Reach.Merchant
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = pad
	prompt.UIOffset = Vector2.new(0, 70 * row)
	prompt.Parent = parent
	return prompt
end

-- Devant la structure, son panneau remplace le nom et le prix vus de loin.
function StandView.showPanel(stand: Stand)
	local shown = stand.panelMode and stand.near
	if stand.panel then
		stand.panel:setVisible(shown)
	end
	if stand.board then
		stand.board.Enabled = not shown
	end
end

function StandView.setup(handlers: Handlers): StandView
	local island = workspace:WaitForChild("Island")
	local stands: { Stand } = {}
	local clock = 0

	for index, config in WorldConfig.Island.Stands do
		local model = island:WaitForChild(`Stand{index}`) :: Model
		local stand: Stand = {
			kind = config.Kind,
			tier = config.Tier,
			model = model,
			panelMode = false,
			near = false,
			prompts = {},
			busy = false,
		}
		local sign = model:WaitForChild("Sign") :: BasePart
		local label = Shapes.sign(sign, "", 9, 90)
		stand.label = label
		stand.board = label.Parent :: BillboardGui
		local egg = model:FindFirstChild("Egg")
		if egg and egg:IsA("BasePart") then
			stand.egg, stand.eggBase = egg, egg.CFrame
		end
		local seed = model:FindFirstChild("Seed")
		if seed and seed:IsA("BasePart") then
			stand.seed = seed
		end
		local ring = model:FindFirstChild("Ring")
		if ring and ring:IsA("BasePart") then
			stand.ring, stand.ringBase = ring, ring.CFrame
		end

		local counter = model:WaitForChild("Counter")
		local primary = addPrompt(counter, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0)
		local function open()
			handlers.open(stand.kind, stand.tier)
		end
		primary.Triggered:Connect(open)
		-- Le panneau suit l'invite principale : il apparaît devant la structure la plus proche.
		primary.PromptShown:Connect(function()
			stand.near = true
			StandView.showPanel(stand)
		end)
		primary.PromptHidden:Connect(function()
			stand.near = false
			StandView.showPanel(stand)
			handlers.left(stand.kind, stand.tier)
		end)
		stand.primary = primary
		table.insert(stand.prompts, primary)
		if config.Kind ~= "void" then
			-- F : toutes les chances (le « ? » du panneau).
			local function odds()
				handlers.odds(stand.kind, stand.tier)
			end
			local more = addPrompt(counter, Enum.KeyCode.F, Enum.KeyCode.ButtonR1, 1)
			more.ActionText = Locale.text("prompt.odds")
			more.Triggered:Connect(odds)
			stand.odds = more
			-- R : `LootConfig.Batch` œufs ouverts ou graines achetées d'un coup.
			local function batch()
				handlers.batch(stand.kind, stand.tier)
			end
			local batchPrompt = addPrompt(counter, Enum.KeyCode.R, Enum.KeyCode.ButtonY, 2)
			batchPrompt.ActionText = Locale.text(
				if config.Kind == "egg" then "prompt.openBatch" else "prompt.buyBatch",
				{ n = LootConfig.Batch }
			)
			batchPrompt.Triggered:Connect(batch)
			stand.batch = batchPrompt
			-- T : œufs, un œuf, il éclot, le suivant... (T de nouveau : arrêt) ; graines, le max.
			local function third()
				if config.Kind == "egg" then
					handlers.auto(stand.tier)
				else
					handlers.buyMax(stand.kind, stand.tier)
				end
			end
			local thirdPrompt = addPrompt(counter, Enum.KeyCode.T, Enum.KeyCode.ButtonL1, 3)
			thirdPrompt.ActionText = Locale.text(if config.Kind == "egg" then "prompt.autoOpen" else "prompt.buyMax")
			thirdPrompt.Triggered:Connect(third)
			stand.third = thirdPrompt
			table.insert(stand.prompts, more)
			table.insert(stand.prompts, batchPrompt)
			table.insert(stand.prompts, thirdPrompt)
			stand.panel = StandPanel.new(sign, config.Kind, { one = open, batch = batch, third = third, odds = odds })
		end
		table.insert(stands, stand)
	end

	local function find(kind: string, tier: string): Stand?
		for _, stand in stands do
			if stand.kind == kind and stand.tier == tier then
				return stand
			end
		end
		return nil
	end

	local view: StandView
	view = {
		refresh = function(_)
			local data = ClientState.data
			if not data or not data.eggs then
				return
			end
			local restricted = ClientState.restricted
			for _, stand in stands do
				local lines: { string } = {}
				local tier = if stand.kind ~= "void" then Loot.tier(stand.tier) else nil
				local prompt = stand.primary :: ProximityPrompt
				-- Fermée tant que sa planète n'a pas été atteinte (gardé au rebirth).
				local locked = tier ~= nil and not Loot.unlocked(tier.Key, data.bestPlanet or 1)
				if stand.kind == "void" then
					-- Cachée pour les joueurs concernés par les règles sur l'aléatoire payant.
					stand.model.Parent = if restricted then nil else island
					table.insert(lines, Locale.text("store.voidSeed.name"))
					table.insert(lines, Locale.text("stand.void"))
					prompt.ObjectText = Locale.text("store.voidSeed.name")
					prompt.ActionText = Locale.text("button.buy")
				elseif restricted then
					-- Achat direct d'une rareté choisie.
					local key = if stand.kind == "egg" then "stand.chooseAnimal" else "stand.chooseSeed"
					table.insert(lines, Locale.text(key))
					prompt.ObjectText = Locale.text(key)
					prompt.ActionText = Locale.text("prompt.choose")
				elseif tier then
					-- De loin : le nom et le prix (ou le cadenas) ; de près : le panneau.
					local name = Locale.text(if stand.kind == "egg" then `egg.{tier.Key}` else `seed.{tier.Key}`)
					local price = if stand.kind == "egg" then tier.EggPrice else tier.SeedPrice
					local status = if locked
						then Locale.text("stand.locked", { n = tier.Planet })
						else Locale.text("price", { n = Locale.number(price) })
					table.insert(lines, name)
					table.insert(lines, status)
					local odds: { Loot.Outcome }
					local info: string
					if locked then
						odds = Loot.rarityOutcomes(tier.Key)
						info = Locale.text("stand.lockedHint", { n = tier.Planet })
					elseif stand.kind == "egg" then
						local opened = data.eggs[tier.Key] or 0
						local guaranteed = Loot.isGuaranteed(opened)
						local first = data.eggsTotal == 0
						odds = Loot.rarityOutcomes(tier.Key, guaranteed, first)
						info = if first then Locale.text("shop.eggs.first")
							elseif guaranteed
							then Locale.text("shop.eggs.guaranteeNext", { rarity = Locale.text(`rarity.{tier.Guarantee}`) })
							else Locale.text("shop.eggs.guarantee", {
								rarity = Locale.text(`rarity.{tier.Guarantee}`),
								n = Loot.untilGuaranteed(opened),
							})
					else
						odds = Loot.rarityOutcomes(tier.Key)
						info = Locale.text("stand.seedAnywhere")
					end
					if stand.panel then
						-- Auto (œufs) et Max (graines) demandent leur pass.
						local pass = if stand.kind == "egg" then "autoEggs" else "seedMax"
						stand.panel:set({
							title = `{name} · {status}`,
							odds = odds,
							info = info,
							locked = locked,
							passLocked = not Store.owns(data, pass),
						})
					end
					prompt.ObjectText = `{name} · {status}`
					prompt.ActionText = Locale.text(if stand.kind == "egg" then "prompt.open" else "button.buy")
				end
				-- Le panneau partout, sauf la graine du vide et les achats directs (bulles habituelles).
				stand.panelMode = stand.panel ~= nil and not restricted
				for _, each in stand.prompts do
					each.Style = if stand.panelMode then Enum.ProximityPromptStyle.Custom else Enum.ProximityPromptStyle.Default
				end
				if stand.odds then
					stand.odds.Enabled = not restricted
				end
				if stand.batch then
					stand.batch.Enabled = not restricted and not locked
				end
				if stand.third then
					stand.third.Enabled = not restricted and not locked
				end
				if stand.label then
					stand.label.Text = table.concat(lines, "\n")
				end
				StandView.showPanel(stand)
			end
		end,

		update = function(_, dt: number)
			clock += dt
			for _, stand in stands do
				-- L'œuf tourne lentement et flotte ; l'anneau de la graine du vide tourne.
				if stand.egg and stand.eggBase and not stand.busy then
					stand.egg.CFrame = stand.eggBase
						* CFrame.new(0, math.sin(clock * 1.6 + #stand.tier) * 0.35, 0)
						* CFrame.Angles(0, clock * 0.8, 0)
				end
				if stand.ring and stand.ringBase then
					stand.ring.CFrame = stand.ringBase * CFrame.Angles(clock * 1.2, 0, 0)
				end
			end
		end,

		hatching = function(_, tier: string): boolean
			local stand = find("egg", tier)
			return stand ~= nil and stand.busy
		end,

		setAuto = function(_, tier: string?)
			for _, stand in stands do
				if stand.kind == "egg" and stand.third then
					local running = stand.tier == tier
					stand.third.ActionText = Locale.text(if running then "prompt.autoStop" else "prompt.autoOpen")
					if stand.panel then
						stand.panel:setAuto(running)
					end
				end
			end
		end,

		hatch = function(_, tier: string, color: Color3, done: () -> (), finished: (() -> ())?)
			local stand = find("egg", tier)
			local egg = stand and stand.egg
			if not stand or not egg or not stand.eggBase or stand.busy then
				done()
				if finished then
					task.delay(LootConfig.HatchSeconds, finished)
				end
				return
			end
			stand.busy = true
			local base = stand.eggBase :: CFrame
			task.spawn(function()
				-- Il tremble de plus en plus fort...
				for step = 1, 14 do
					local strength = step / 14
					egg.CFrame = base * CFrame.Angles(0, 0, math.sin(step * 2.4) * 0.35 * strength)
					task.wait(0.05)
				end
				-- ...puis éclate dans la couleur de la rareté.
				local flash = Shapes.ball(stand.model, 2, egg.Position, color)
				flash.Material = Enum.Material.Neon
				egg.Transparency = 1
				local burst = TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = Vector3.one * 14,
					Transparency = 1,
				})
				burst:Play()
				done()
				burst.Completed:Wait()
				flash:Destroy()
				task.wait(0.6)
				egg.Transparency = 0
				egg.CFrame = base
				stand.busy = false
				if finished then
					finished()
				end
			end)
		end,

		sprout = function(_, tier: string)
			local stand = find("seed", tier)
			local seed = stand and stand.seed
			if not stand or not seed or stand.busy then
				return
			end
			stand.busy = true
			task.spawn(function()
				-- Une pousse verte sort de la graine, grandit, puis disparaît.
				local stem = Shapes.block(stand.model, Vector3.new(0.3, 0.1, 0.3), seed.CFrame, Color3.fromRGB(90, 200, 80))
				local leaf = Shapes.ball(stand.model, 0.2, seed.Position, Color3.fromRGB(120, 230, 90))
				local info = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				TweenService:Create(stem, info, { Size = Vector3.new(0.3, 2.2, 0.3), CFrame = seed.CFrame * CFrame.new(0, 1.1, 0) }):Play()
				local grow = TweenService:Create(leaf, info, { Size = Vector3.one * 1.4, Position = seed.Position + Vector3.yAxis * 2.4 })
				grow:Play()
				grow.Completed:Wait()
				task.wait(0.8)
				stem:Destroy()
				leaf:Destroy()
				stand.busy = false
			end)
		end,
	}
	return view
end

-- La couleur d'une rareté (pour l'éclat de l'œuf).
function StandView.rarityColor(species: string): Color3
	local _, rarity = Loot.parseSpecies(species)
	return LootConfig.RarityColors[rarity :: string] or Color3.new(1, 1, 1)
end

return StandView
