--!strict
-- Ce qu'on voit d'un événement de planète : le boss avec les animaux qui l'attaquent, les objets
-- du happening (feuilles du grand vent, géodes, trésor), l'outil du joueur et le trophée gagné. Le
-- serveur décide de tout (voir PlanetEvents) ; ici on garde sa dernière description et on la
-- dessine sur la planète affichée. Les formes sont dans EventModels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local AnimalModels = require(script.Parent.AnimalModels)
local EventModels = require(script.Parent.EventModels)
local PlanetView = require(script.Parent.PlanetView)
local Shapes = require(script.Parent.Shapes)

local RISE = 0.7 -- secondes pour sortir de terre
local SWING = 0.18 -- secondes d'un coup d'épée
local SWORD_STAYS = 1.2
local PICK_BOSS = 4.5
local PICK_PIECE = 2.8
local WHIRL_BITS = 26

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD = EventModels.Gold
-- Trésor : de froid à brûlant.
local HEAT = { rgb(120, 190, 255), rgb(255, 225, 120), rgb(255, 150, 60), rgb(255, 80, 60) }
-- L'outil que le joueur tient, quand ce n'est pas l'épée.
local TOOLS: { [string]: (Instance) -> Model } = {
	geodes = EventModels.pickaxe,
	treasure = EventModels.shovel,
}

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
	-- Ce que vise un rayon de la caméra : "boss", le numéro d'un objet, ou rien.
	pick: (self: EventView, ray: Ray) -> any,
	-- Un coup d'épée, de pioche ou de pelle ; faux si cet événement n'a pas d'outil.
	swing: (self: EventView) -> boolean,
}

local EventView = {}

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
	-- Chaque objet du happening : sa forme, ce qui marque sa place au sol (feuille, trésor) et le
	-- dernier coup reçu.
	local pieces: { [number]: { model: Model, mark: Instance?, up: Vector3, hitAt: number } } = {}
	local whirl: { Part } = {}
	local whirlUp: Vector3? = nil
	local tool: Model? = nil
	local toolName = ""
	local standing: BasePart? = nil -- le personnage, s'il est sur la planète affichée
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

	-- Des éclats qui jaillissent d'une géode ouverte ou d'un coffre.
	local function burst(base: CFrame, color: Color3)
		for index = 1, 10 do
			local angle = index / 10 * 2 * math.pi
			local bit = Shapes.block(folder, Vector3.new(0.4, 0.7, 0.4), base * CFrame.new(0, 1, 0), color)
			bit.Material = Enum.Material.Neon
			TweenService:Create(bit, TweenInfo.new(0.55, Enum.EasingStyle.Quad), {
				CFrame = base
					* CFrame.new(math.cos(angle) * 3, 2.5 + (index % 3), math.sin(angle) * 3)
					* CFrame.Angles(angle, angle, 0),
				Size = Vector3.one * 0.05,
			}):Play()
			task.delay(0.6, function()
				bit:Destroy()
			end)
		end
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

	local function removePiece(id: number)
		local drawn = pieces[id]
		if drawn then
			drawn.model:Destroy()
			if drawn.mark then
				drawn.mark:Destroy()
			end
			pieces[id] = nil
		end
	end

	local function clearHappening()
		for id in pieces do
			removePiece(id)
		end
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
			clearHappening()
		end
		if not state then
			self.state = nil
			return
		end
		local copy = table.clone(state)
		copy.pieces = {}
		for _, entry in state.pieces or {} do
			copy.pieces[entry.id] = { up = entry.up, age = entry.age, hp = entry.hp }
		end
		self.state = copy
	end

	local function drawTrophy(view: PlanetView.PlanetView?, trophies: { [string]: boolean })
		local settings = if view then EventConfig.Planets[view.index] else nil
		local wanted = view ~= nil and settings ~= nil and trophies[tostring(view.index)] == true
		if trophy and (not wanted or trophyOn ~= view or not trophy.Parent) then
			trophy:Destroy()
			trophy = nil
		end
		if wanted and view and settings and not trophy then
			local model = EventModels.Bosses[settings.Boss](folder, true)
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

	local function drawTool(root: BasePart?)
		if not root or clock - swungAt > SWORD_STAYS then
			if tool then
				tool:Destroy()
				tool = nil
			end
			return
		end
		local model = tool or (TOOLS[toolName] or EventModels.sword)(folder)
		tool = model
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
		local model = boss or EventModels.Bosses[state.name](folder, false)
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
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				local model = EventModels.leaf(folder)
				model:ScaleTo(1.5)
				local mark = Shapes.pillar(folder, 2.6, 0.1, view:frame(entry.up) * CFrame.new(0, 0.1, 0), GOLD)
				mark.Material = Enum.Material.Neon
				mark.Transparency = 0.55
				drawn = { model = model, mark = mark, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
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
	end

	-- Géodes : elles sortent de terre et tremblent à chaque coup de pioche.
	local function drawGeodes(view: PlanetView.PlanetView, state: any, dt: number)
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				drawn = { model = EventModels.geode(folder, id), mark = nil, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local rise = math.min(1, entry.age / RISE)
			local flinch = math.max(0, 1 - (clock - drawn.hitAt) / 0.2)
			drawn.model:PivotTo(
				view:frame(drawn.up)
					* CFrame.new(math.sin(clock * 60) * flinch * 0.3, (1 - rise) * -3, 0)
					* CFrame.Angles(0, id * 1.7, flinch * 0.15)
			)
		end
	end

	-- Trésor : une fois trouvé, la croix, et le coffre qui monte à chaque coup de pelle.
	local function drawTreasure(view: PlanetView.PlanetView, state: any, dt: number)
		local hits = EventConfig.Treasure.Hits
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				local cross = EventModels.cross(folder)
				cross:PivotTo(view:frame(entry.up))
				drawn = { model = EventModels.chest(folder), mark = cross, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local out = (hits - entry.hp) / hits
			local flinch = math.max(0, 1 - (clock - drawn.hitAt) / 0.2)
			drawn.model:PivotTo(
				view:frame(drawn.up)
					* CFrame.new(math.sin(clock * 60) * flinch * 0.3, -1.9 + out * 2, 0)
					* CFrame.Angles(0, 0, flinch * 0.12)
			)
		end
	end

	local function drawHappening(view: PlanetView.PlanetView, root: BasePart?, state: any, dt: number)
		if state.name == "wind" then
			drawWind(view, root, state, dt)
		elseif state.name == "geodes" then
			drawGeodes(view, state, dt)
		else
			drawTreasure(view, state, dt)
		end
		for id in pieces do
			if not state.pieces[id] then
				removePiece(id)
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
			elseif event.type == "eventPiece" then
				local entry = state.pieces[event.piece]
				if entry then
					entry.hp = event.hp
					local drawn = pieces[event.piece]
					if drawn then
						drawn.hitAt = clock
					end
				else
					state.pieces[event.piece] = { up = event.up, age = 0, hp = event.hp }
				end
			elseif event.type == "eventHeat" then
				state.heat = event.heat
				-- Un mot au-dessus de la tête, en plus du bandeau.
				local root, view = standing, drawnOn
				if root and view and view.index == state.planet then
					local up = (root.Position - view.center).Unit
					float(root.Position + up * 5, Locale.text(`event.treasure.heat{event.heat}`), HEAT[event.heat], 5)
				end
			elseif event.type == "eventGone" then
				state.pieces[event.piece] = nil
				if event.caught then
					state.caught += 1
					local drawn, view = pieces[event.piece], drawnOn
					if drawn then
						float(drawn.model:GetPivot().Position, `+{Locale.number(event.value)}`, GOLD, 2.6)
						if view and state.name ~= "wind" then
							local color = if state.name == "geodes" then EventModels.geodeColor(event.piece) else GOLD
							burst(view:frame(drawn.up), color)
						end
					end
					removePiece(event.piece)
				end
			elseif event.type == "planetEventEnd" and state.id == event.id then
				if state.kind == "boss" then
					sinkBoss()
				end
				clearHappening()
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
				clearHappening()
				drawnOn = view
			end
			standing = if view then root else nil
			toolName = if state then state.name else toolName
			drawTrophy(view, trophies)
			drawTool(standing)
			if not (state and view and state.started and view.index == state.planet) then
				return
			end
			if state.kind == "boss" then
				drawBoss(view, root, state, active)
			else
				drawHappening(view, root, state, dt)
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
			local best, bestDistance = nil :: number?, PICK_PIECE
			-- Une feuille est visée en son centre ; une géode ou un coffre, un peu plus haut.
			local height = if self.state and self.state.name == "wind" then 0 else 1.2
			for id, drawn in pieces do
				local gap = distance((drawn.model:GetPivot() * CFrame.new(0, height, 0)).Position)
				if gap < bestDistance then
					best, bestDistance = id, gap
				end
			end
			return best
		end,

		swing = function(_): boolean
			local state = self.state
			if not state or state.name == "wind" then
				return false
			end
			swungAt = clock
			return true
		end,
	}
	return self
end

return EventView
