--!strict
-- Les structures des œufs et des graines sur l'île (phase 7) : leur panneau (nom, prix, chances,
-- garantie), l'invite pour ouvrir ou acheter, et les animations : l'œuf tourne, tremble puis
-- éclate à la couleur de la rareté ; la graine germe.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local LootConfig = require(Shared.Config.LootConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local Loot = require(Shared.Game.Loot)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Shapes = require(script.Parent.Shapes)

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
	primary: ProximityPrompt?,
	odds: ProximityPrompt?,
	max: ProximityPrompt?,
	auto: ProximityPrompt?,
	busy: boolean,
}

-- Ce que font les invites : `open` (E) ouvrir ou acheter ; `odds` (F) toutes les chances ;
-- `buyMax` (R, graines) en acheter autant que possible ; `batch` (R, œufs) en ouvrir 3 ;
-- `auto` (T, œufs) ouvrir en automatique ; `left` : le joueur s'est éloigné de la structure.
export type Handlers = {
	open: (kind: string, tier: string) -> (),
	odds: (kind: string, tier: string) -> (),
	buyMax: (kind: string, tier: string) -> (),
	batch: (tier: string) -> (),
	auto: (tier: string) -> (),
	left: (kind: string, tier: string) -> (),
}

local StandView = {}

local function summary(outcomes: { Loot.Outcome }): string
	local parts = {}
	for _, outcome in outcomes do
		table.insert(parts, `{Locale.text(`rarity.{outcome.rarity}`)} {Locale.percent(outcome.chance)}`)
	end
	return table.concat(parts, " · ")
end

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
			busy = false,
		}
		local sign = model:WaitForChild("Sign") :: BasePart
		stand.label = Shapes.sign(sign, "", 9, 90)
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
		local primary = Instance.new("ProximityPrompt")
		primary.MaxActivationDistance = GameConfig.Reach.Merchant
		primary.RequiresLineOfSight = false
		primary.HoldDuration = 0
		primary.Parent = counter
		primary.Triggered:Connect(function()
			handlers.open(stand.kind, stand.tier)
		end)
		primary.PromptHidden:Connect(function()
			handlers.left(stand.kind, stand.tier)
		end)
		stand.primary = primary
		if config.Kind ~= "void" then
			-- Une seconde invite, toujours là : toutes les chances avant d'acheter.
			local more = addPrompt(counter, Enum.KeyCode.F, Enum.KeyCode.ButtonY, 1)
			more.ActionText = Locale.text("prompt.odds")
			more.Triggered:Connect(function()
				handlers.odds(stand.kind, stand.tier)
			end)
			stand.odds = more
			-- Une troisième : graines, autant que les pièces le permettent ; œufs, 3 d'un coup.
			local max = addPrompt(counter, Enum.KeyCode.R, Enum.KeyCode.ButtonX, 2)
			if config.Kind == "egg" then
				max.ActionText = Locale.text("prompt.openBatch", { n = LootConfig.EggBatch })
				max.Triggered:Connect(function()
					handlers.batch(stand.tier)
				end)
				-- Une quatrième, œufs seulement : un œuf, il éclot, le suivant... (T de nouveau : arrêt).
				local auto = addPrompt(counter, Enum.KeyCode.T, Enum.KeyCode.ButtonL1, 3)
				auto.ActionText = Locale.text("prompt.autoOpen")
				auto.Triggered:Connect(function()
					handlers.auto(stand.tier)
				end)
				stand.auto = auto
			else
				max.ActionText = Locale.text("prompt.buyMax")
				max.Triggered:Connect(function()
					handlers.buyMax(stand.kind, stand.tier)
				end)
			end
			stand.max = max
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
				elseif tier and locked then
					local name = Locale.text(if stand.kind == "egg" then `egg.{tier.Key}` else `seed.{tier.Key}`)
					table.insert(lines, name)
					table.insert(lines, Locale.text("stand.locked", { n = tier.Planet }))
					table.insert(lines, Locale.text("stand.lockedHint", { n = tier.Planet }))
					prompt.ObjectText = `{name} · {Locale.text("stand.locked", { n = tier.Planet })}`
					prompt.ActionText = Locale.text(if stand.kind == "egg" then "prompt.open" else "button.buy")
				elseif tier then
					local name = Locale.text(if stand.kind == "egg" then `egg.{tier.Key}` else `seed.{tier.Key}`)
					local price = if stand.kind == "egg" then tier.EggPrice else tier.SeedPrice
					table.insert(lines, name)
					table.insert(lines, Locale.text("price", { n = Locale.number(price) }))
					if stand.kind == "egg" then
						local opened = data.eggs[tier.Key] or 0
						local guaranteed = Loot.isGuaranteed(opened)
						local first = data.eggsTotal == 0
						table.insert(lines, summary(Loot.rarityOutcomes(tier.Key, guaranteed, first)))
						table.insert(
							lines,
							if first then Locale.text("shop.eggs.first")
								elseif guaranteed
								then Locale.text("shop.eggs.guaranteeNext", { rarity = Locale.text(`rarity.{tier.Guarantee}`) })
								else Locale.text("shop.eggs.guarantee", {
									rarity = Locale.text(`rarity.{tier.Guarantee}`),
									n = Loot.untilGuaranteed(opened),
								})
						)
					else
						table.insert(lines, summary(Loot.rarityOutcomes(tier.Key)))
						table.insert(lines, Locale.text("stand.seedAnywhere"))
					end
					prompt.ObjectText = `{name} · {Locale.text("price", { n = Locale.number(price) })}`
					prompt.ActionText = Locale.text(if stand.kind == "egg" then "prompt.open" else "button.buy")
				end
				if stand.odds then
					stand.odds.Enabled = not restricted
				end
				if stand.max then
					stand.max.Enabled = not restricted and not locked
				end
				if stand.auto then
					stand.auto.Enabled = not restricted and not locked
				end
				if stand.label then
					stand.label.Text = table.concat(lines, "\n")
				end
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
				if stand.auto then
					stand.auto.ActionText = Locale.text(if stand.tier == tier then "prompt.autoStop" else "prompt.autoOpen")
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
