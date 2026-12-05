--!strict
-- Ce qu'on voit d'un événement de planète : la Taupe géante avec les animaux qui l'attaquent et
-- l'épée du joueur, le grand vent et ses feuilles dorées, et le trophée gagné. Le serveur décide
-- de tout (voir PlanetEvents) ; ici on garde sa dernière description et on la dessine sur la
-- planète affichée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local AnimalModels = require(script.Parent.AnimalModels)
local PlanetView = require(script.Parent.PlanetView)
local Shapes = require(script.Parent.Shapes)

local RISE = 0.7 -- secondes pour sortir de terre
local SWING = 0.18 -- secondes d'un coup d'épée
local SWORD_STAYS = 1.2
local PICK_BOSS = 4.5
local PICK_LEAF = 2.8
local WHIRL_BITS = 26

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD = rgb(255, 205, 50)

export type EventView = {
	-- La dernière description donnée par le serveur (nil : aucun événement).
	state: any,
	set: (self: EventView, state: any) -> (),
	handle: (self: EventView, event: any) -> (),
	-- La planète affichée où marche quelqu'un (nil : aucune), le personnage, les animaux au travail
	-- à montrer et les trophées gagnés.
	update: (
		self: EventView,
		dt: number,
		view: PlanetView.PlanetView?,
		root: BasePart?,
		active: { string },
		trophies: { [string]: boolean }
	) -> (),
	-- Ce que vise un rayon de la caméra : "boss", le numéro d'une feuille, ou rien.
	pick: (self: EventView, ray: Ray) -> any,
	swing: (self: EventView) -> (), -- un coup d'épée
}

local EventView = {}

-- La Taupe géante (au sol à l'origine, tournée vers -Z). `gold` : la statue du trophée.
local function mole(parent: Instance, gold: boolean): Model
	local model = Instance.new("Model")
	model.Name = "Mole"
	local function paint(color: Color3): Color3
		return if gold then GOLD:Lerp(color, 0.15) else color
	end
	local function oval(size: Vector3, position: Vector3, color: Color3, angles: CFrame?): Part
		return Shapes.ellipsoid(model, size, CFrame.new(position) * (angles or CFrame.identity), paint(color))
	end
	local function block(size: Vector3, position: Vector3, color: Color3, angles: CFrame?): Part
		return Shapes.block(model, size, CFrame.new(position) * (angles or CFrame.identity), paint(color))
	end
	local fur, belly, pink = rgb(104, 74, 62), rgb(176, 138, 112), rgb(246, 150, 162)
	-- La butte de terre retournée.
	if not gold then
		for step = 1, 9 do
			local angle = step / 9 * 2 * math.pi
			local size = 2 + (step % 3) * 0.6
			oval(
				Vector3.new(size, size * 0.6, size),
				Vector3.new(math.cos(angle) * 3.1, 0.35, math.sin(angle) * 3.1),
				rgb(122, 82, 50):Lerp(rgb(150, 104, 62), (step % 2))
			)
		end
	end
	oval(Vector3.new(5.4, 6.8, 4.8), Vector3.new(0, 2.9, 0), fur)
	oval(Vector3.new(3.6, 3.8, 1.4), Vector3.new(0, 1.9, -2), belly)
	oval(Vector3.new(2.4, 1.6, 2), Vector3.new(0, 3.9, -2.3), belly)
	oval(Vector3.new(1.1, 0.9, 0.9), Vector3.new(0, 4.35, -3.3), pink)
	for _, side in { -1, 1 } do
		oval(Vector3.new(0.7, 0.8, 0.4), Vector3.new(side * 0.95, 5, -2.1), rgb(255, 255, 255))
		oval(Vector3.new(0.36, 0.46, 0.2), Vector3.new(side * 0.9, 4.95, -2.32), rgb(30, 22, 30))
		block(Vector3.new(1.1, 0.24, 0.3), Vector3.new(side * 0.95, 5.55, -2.1), rgb(54, 36, 32), CFrame.Angles(0, 0, side * 0.35))
		block(Vector3.new(0.4, 0.55, 0.2), Vector3.new(side * 0.24, 3.05, -2.95), rgb(255, 252, 240))
		oval(Vector3.new(2.1, 1.3, 1.7), Vector3.new(side * 2.8, 2.1, -1.5), pink, CFrame.Angles(0, side * -0.4, side * 0.5))
		for claw = -1, 1 do
			block(
				Vector3.new(0.26, 0.26, 0.85),
				Vector3.new(side * 2.9 + claw * 0.5, 1.75 - claw * side * 0.25, -2.4),
				rgb(250, 240, 225),
				CFrame.Angles(-0.25, 0, 0)
			)
		end
	end
	-- Son casque de mineur et sa lampe.
	oval(Vector3.new(3.9, 1.9, 3.9), Vector3.new(0, 6.15, -0.1), rgb(255, 196, 40))
	block(Vector3.new(4.2, 0.3, 4.2), Vector3.new(0, 5.85, -0.1), rgb(235, 160, 25))
	local lamp = oval(Vector3.new(1, 1, 0.6), Vector3.new(0, 6.35, -2), rgb(255, 250, 200))
	if not gold then
		lamp.Material = Enum.Material.Neon
	end
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return model
end

-- Une feuille dorée, centrée sur son pivot.
local function leaf(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "GoldLeaf"
	for _, side in { -1, 1 } do
		local blade = Shapes.ellipsoid(
			model,
			Vector3.new(1.1, 0.18, 2.1),
			CFrame.new(side * 0.35, 0, 0) * CFrame.Angles(0, side * 0.35, side * 0.3),
			GOLD
		)
		blade.Material = Enum.Material.Neon
	end
	local stem = Shapes.block(model, Vector3.new(0.16, 0.16, 2.6), CFrame.new(0, 0, 0.2), rgb(190, 120, 30))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(rgb(255, 235, 140))
	emitter.LightEmission = 1
	emitter.Rate = 8
	emitter.Lifetime = NumberRange.new(0.5, 0.8)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.5, 0)
	emitter.Parent = stem
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return model
end

local function sword(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Sword"
	local function block(size: Vector3, position: Vector3, color: Color3): Part
		return Shapes.block(model, size, CFrame.new(position), color)
	end
	block(Vector3.new(0.35, 0.9, 0.35), Vector3.new(0, 0, 0), rgb(130, 82, 45))
	block(Vector3.new(1.5, 0.3, 0.5), Vector3.new(0, 0.55, 0), GOLD)
	block(Vector3.new(0.55, 3.2, 0.18), Vector3.new(0, 2.3, 0), rgb(215, 232, 245)).Material = Enum.Material.Metal
	block(Vector3.new(0.12, 3, 0.2), Vector3.new(0, 2.25, 0), rgb(120, 210, 255)).Material = Enum.Material.Neon
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return model
end

function EventView.new(): EventView
	local folder = Instance.new("Folder")
	folder.Name = "PlanetEvents"
	folder.Parent = workspace

	local clock = 0
	-- Ce qui est dessiné, et sur quelle planète affichée.
	local drawnOn: PlanetView.PlanetView? = nil
	local boss: Model? = nil
	local bossUp: Vector3? = nil
	local bossSince = 0
	local hitAt = -10
	local attackers: { { key: string, model: Model } } = {}
	-- Chaque feuille, et le rond doré au sol là où elle tombe.
	local leaves: { [number]: { model: Model, mark: Part, up: Vector3 } } = {}
	local whirl: { Part } = {}
	local whirlUp: Vector3? = nil
	local blade: Model? = nil
	local swungAt = -10
	local trophy: Model? = nil
	local trophyOn: PlanetView.PlanetView? = nil

	-- Un petit texte qui monte et s'efface.
	local function float(at: Vector3, text: string, color: Color3, size: number)
		local anchor = Shapes.block(folder, Vector3.one * 0.2, CFrame.new(at), color)
		anchor.Transparency = 1
		local label = Shapes.sign(anchor, text, size, 90)
		label.TextColor3 = color
		TweenService:Create(anchor, TweenInfo.new(0.8), { Position = at + (at - (drawnOn or { center = at }).center).Unit * 3 })
			:Play()
		TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		}):Play()
		task.delay(0.85, function()
			anchor:Destroy()
		end)
	end

	local function clearBoss()
		if boss then
			boss:Destroy()
			boss = nil
		end
		bossUp = nil
		for _, attacker in attackers do
			attacker.model:Destroy()
		end
		table.clear(attackers)
	end

	local function clearWind()
		for _, entry in leaves do
			entry.model:Destroy()
			entry.mark:Destroy()
		end
		table.clear(leaves)
		for _, part in whirl do
			part:Destroy()
		end
		table.clear(whirl)
		whirlUp = nil
	end

	-- La Taupe replonge sous terre avant de disparaître.
	local function sinkBoss()
		local model = boss
		if not model then
			return
		end
		boss = nil
		local at = model:GetPivot()
		local handle = Instance.new("CFrameValue")
		handle.Value = at
		handle.Changed:Connect(function(value: CFrame)
			model:PivotTo(value)
		end)
		local tween = TweenService:Create(handle, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Value = at * CFrame.new(0, -8, 0) * CFrame.Angles(0, math.pi, 0),
		})
		tween.Completed:Once(function()
			handle:Destroy()
			model:Destroy()
		end)
		tween:Play()
		clearBoss()
	end

	local self: EventView

	local function setState(state: any)
		if not state or not self.state or self.state.id ~= state.id then
			clearBoss()
			clearWind()
		end
		if not state then
			self.state = nil
			return
		end
		local copy = table.clone(state)
		copy.leaves = {}
		for _, entry in state.leaves or {} do
			copy.leaves[entry.id] = { up = entry.up, age = entry.age }
		end
		self.state = copy
	end

	local function drawTrophy(view: PlanetView.PlanetView?, trophies: { [string]: boolean })
		local wanted = view ~= nil and trophies[tostring(view.index)] == true
		if trophy and (not wanted or trophyOn ~= view or not trophy.Parent) then
			trophy:Destroy()
			trophy = nil
		end
		if wanted and view and not trophy then
			local model = mole(folder, true)
			model:ScaleTo(0.32)
			trophy = model
			trophyOn = view
		end
		if trophy and view then
			trophy:PivotTo(
				view:frame(view:portalUp()) * CFrame.new(0, 10.5 + math.sin(clock * 1.5) * 0.3, 0) * CFrame.Angles(0, clock, 0)
			)
		end
	end

	local function drawSword(root: BasePart?)
		if not root or clock - swungAt > SWORD_STAYS then
			if blade then
				blade:Destroy()
				blade = nil
			end
			return
		end
		local model = blade or sword(folder)
		blade = model
		local alpha = math.min(1, (clock - swungAt) / SWING)
		model:PivotTo(root.CFrame * CFrame.new(1.7, 0, -0.8) * CFrame.Angles(-0.2 - alpha * 1.7, 0, -0.15))
	end

	local function drawBoss(view: PlanetView.PlanetView, root: BasePart?, state: any, active: { string })
		local up = state.up
		if not up then
			return
		end
		if bossUp ~= up then
			bossUp = up
			bossSince = clock
		end
		local model = boss or mole(folder, false)
		boss = model
		local toward = if root then (root.Position - view.center).Unit - up else Vector3.zAxis
		if toward.Magnitude < 1e-3 then
			toward = Vector3.zAxis
		end
		local base = view:frame(up, toward)
		local rise = math.min(1, (clock - bossSince) / RISE)
		local flinch = math.max(0, 1 - (clock - hitAt) / 0.2)
		model:PivotTo(
			base
				* CFrame.new(math.sin(clock * 60) * flinch * 0.35, (1 - rise) * -7 + math.abs(math.sin(clock * 2.5)) * 0.25, flinch * 0.5)
				* CFrame.Angles(flinch * 0.25, 0, math.sin(clock * 2.5) * 0.05)
		)

		if #attackers ~= #active then
			for _, attacker in attackers do
				attacker.model:Destroy()
			end
			table.clear(attackers)
			for _, key in active do
				local species, stars = PlayerData.parseAnimal(key)
				local animal = AnimalModels.build(species, stars)
				animal.Parent = folder
				table.insert(attackers, { key = key, model = animal })
			end
		end
		for index, attacker in attackers do
			local angle = index / #attackers * 2 * math.pi + clock * 0.35
			local lunge = math.max(0, math.sin(clock * 5 + index * 2.1))
			local radius = 7 - lunge * 2.4
			local at = (base * CFrame.new(math.cos(angle) * radius, lunge * 1.4 - 0.2, math.sin(angle) * radius)).Position
			local middle = (base * CFrame.new(0, lunge * 1.4 - 0.2, 0)).Position
			attacker.model:PivotTo(CFrame.lookAt(at, middle, base.UpVector))
		end
	end

	local function drawWind(view: PlanetView.PlanetView, root: BasePart?, state: any, dt: number)
		local settings = EventConfig.Wind
		-- Le tourbillon se plante près de l'endroit où le joueur arrive.
		if not whirlUp and root then
			local up = (root.Position - view.center).Unit
			local side = up:Cross(Vector3.new(0.3, 0.9, 0.2)).Unit
			whirlUp = (up + side * (14 / view.surface.radius)).Unit
			for index = 1, WHIRL_BITS do
				local color = if index % 3 == 0 then GOLD else rgb(232, 126, 40):Lerp(rgb(120, 190, 70), (index % 5) / 5)
				table.insert(whirl, Shapes.block(folder, Vector3.new(0.7, 0.12, 1), CFrame.identity, color))
			end
		end
		if whirlUp then
			local base = view:frame(whirlUp)
			for index, part in whirl do
				local height = (index / WHIRL_BITS) * settings.Height
				local radius = 0.8 + height * 0.3
				local angle = clock * (6 - height * 0.2) + index * 2.4
				part.CFrame = base
					* CFrame.new(math.cos(angle) * radius, height + 0.4, math.sin(angle) * radius)
					* CFrame.Angles(angle, angle * 1.3, 0)
			end
		end
		for id, entry in state.leaves do
			entry.age += dt
			local drawn = leaves[id]
			if not drawn then
				local model = leaf(folder)
				model:ScaleTo(1.5)
				local mark = Shapes.pillar(folder, 2.6, 0.1, view:frame(entry.up) * CFrame.new(0, 0.1, 0), GOLD)
				mark.Material = Enum.Material.Neon
				mark.Transparency = 0.55
				drawn = { model = model, mark = mark, up = entry.up }
				leaves[id] = drawn
			end
			local fallen = math.min(1, entry.age / settings.Fall)
			local swirl = (1 - fallen) * 1.2
			local angle = entry.age * 4 + id
			drawn.model:PivotTo(
				view:frame(drawn.up)
					* CFrame.new(math.cos(angle) * swirl, settings.Height * (1 - fallen) + 0.7, math.sin(angle) * swirl)
					* CFrame.Angles(math.sin(angle) * 0.5 * (1 - fallen), angle, 0)
			)
		end
		for id, drawn in leaves do
			if not state.leaves[id] then
				drawn.model:Destroy()
				drawn.mark:Destroy()
				leaves[id] = nil
			end
		end
	end

	self = {
		state = nil,

		set = function(_, state: any)
			setState(state)
		end,

		handle = function(_, event: any)
			if event.type == "planetEvent" then
				setState(event.event)
				return
			end
			local state = self.state
			if not state then
				return
			end
			if event.type == "bossHit" then
				local lost = state.hp - event.hp
				state.hp = event.hp
				hitAt = clock
				if boss and lost > 0 then
					local at = boss:GetPivot()
					local spread = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
					float((at * CFrame.new(spread.X, 7.5, spread.Z)).Position, `-{lost}`, rgb(255, 120, 90), 2.4)
				end
			elseif event.type == "windLeaf" then
				state.leaves[event.leaf] = { up = event.up, age = 0 }
			elseif event.type == "windGone" then
				state.leaves[event.leaf] = nil
				if event.caught then
					state.caught += 1
					local drawn = leaves[event.leaf]
					if drawn then
						float(drawn.model:GetPivot().Position, `+{Locale.number(event.value)}`, GOLD, 2.6)
					end
				end
			elseif event.type == "planetEventEnd" and state.id == event.id then
				if state.kind == "boss" then
					sinkBoss()
				end
				clearWind()
				self.state = nil
			end
		end,

		update = function(_, dt, view, root, active, trophies)
			clock += dt
			local state = self.state
			if state then
				state.left = math.max(0, state.left - dt)
			end
			if view ~= drawnOn then
				clearBoss()
				clearWind()
				drawnOn = view
			end
			drawTrophy(view, trophies)
			drawSword(if view then root else nil)
			if not (state and view and state.started and view.index == state.planet) then
				return
			end
			if state.kind == "boss" then
				drawBoss(view, root, state, active)
			else
				drawWind(view, root, state, dt)
			end
		end,

		pick = function(_, ray: Ray): any
			local direction = ray.Direction.Unit
			local function distance(point: Vector3): number
				local offset = point - ray.Origin
				local along = offset:Dot(direction)
				return if along > 0 then (offset - direction * along).Magnitude else math.huge
			end
			if boss and distance((boss:GetPivot() * CFrame.new(0, 3.4, 0)).Position) < PICK_BOSS then
				return "boss"
			end
			local best, bestDistance = nil :: number?, PICK_LEAF
			for id, drawn in leaves do
				local gap = distance(drawn.model:GetPivot().Position)
				if gap < bestDistance then
					best, bestDistance = id, gap
				end
			end
			return best
		end,

		swing = function(_)
			swungAt = clock
		end,
	}
	return self
end

return EventView
