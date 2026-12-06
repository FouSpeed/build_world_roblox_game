--!strict
-- Ce qu'on voit d'un événement de planète : le boss avec les animaux qui l'attaquent, les objets
-- du happening (feuilles du grand vent, géodes, trésor…), l'outil du joueur et le trophée gagné. Le
-- serveur décide de tout (voir PlanetEvents) ; ici on garde sa dernière description et on la
-- dessine sur la planète affichée. Les formes sont dans EventModels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventConfig = require(Shared.Config.EventConfig)
local MovementConfig = require(Shared.Config.MovementConfig)
local BossShapes = require(Shared.Game.BossShapes)
local PlayerData = require(Shared.Game.PlayerData)
local TrainTrack = require(Shared.Game.TrainTrack)
local Locale = require(Shared.Locale)

local AnimalModels = require(script.Parent.AnimalModels)
local EventModels = require(script.Parent.EventModels)
local PlanetView = require(script.Parent.PlanetView)
local Shapes = require(script.Parent.Shapes)
local ToolSwing = require(script.Parent.ToolSwing)

local RISE = 0.7 -- secondes pour sortir de terre
local PICK_BOSS = 4.5
local PICK_PIECE = 2.8
local WHIRL_BITS = 26
local IMPACTS = 55 -- au plus tant d'éclats quand une attaque tombe

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD = EventModels.Gold
-- Trésor : de froid à brûlant.
local HEAT = { rgb(120, 190, 255), rgb(255, 225, 120), rgb(255, 150, 60), rgb(255, 80, 60) }
-- Ce que soulève le coup d'un boss ou d'un rocher, et la zone qui l'annonce.
local DEBRIS = {
	mole = rgb(150, 104, 62),
	golem = rgb(120, 124, 140),
	scorpion = rgb(150, 230, 90),
	kraken = rgb(110, 60, 160),
	dragon = rgb(255, 140, 30),
	gummyking = rgb(255, 80, 140),
	toad = rgb(130, 210, 80),
	crystalfox = rgb(170, 200, 255),
	stormcloud = rgb(255, 238, 90),
	robot = rgb(255, 208, 60),
	eruption = rgb(255, 110, 30),
}
local DANGER = rgb(255, 60, 50)
-- Les happenings sans outil : on ramasse.
local NO_TOOL =
	{ wind = true, tide = true, eruption = true, trampolines = true, crystals = true, rings = true, train = true }
local TRAIN_SEGMENTS = 40 -- morceaux de rail posés autour du rond
local STAR_HEIGHT = 7.5 -- l'étoile au-dessus de son trampoline : assez bas pour rester à l'écran
local REBOUNCE = 1.2 -- secondes avant de rebondir sur le même champignon
local SEA_HIGH, SEA_LOW = 1.7, -1.5 -- hauteur de la mer par rapport au sol
local VOLCANO_TOP = 6.4
-- L'outil que le joueur tient, quand ce n'est pas l'épée.
local TOOLS: { [string]: { kind: string, build: (Instance) -> Model } } = {
	geodes = { kind = "pickaxe", build = EventModels.pickaxe },
	treasure = { kind = "shovel", build = EventModels.shovel },
	pinata = { kind = "stick", build = EventModels.stick },
}
local SWORD = { kind = "sword", build = EventModels.sword }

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
	-- Où se trouve ce qu'on vise (voir `pick`), pour que le personnage s'y tourne.
	where: (self: EventView, aimed: any) -> Vector3?,
	-- Le personnage est en `up`, à `height` du sol : la hauteur du rebond s'il touche un
	-- trampoline, sinon rien.
	bounce: (self: EventView, up: Vector3, height: number) -> number?,
}

local EventView = {}

-- `mine` : mes événements ; faux pour ceux de la personne que je visite.
function EventView.new(mine: boolean): EventView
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
	-- L'attaque : la zone du boss ou le rond d'un rocher, et jusqu'à quand le joueur est assommé.
	local ring: { edge: Part, fill: Part }? = nil
	-- `grow` : le diamètre qu'atteint le remplissage d'une flaque ronde.
	local zone: { { part: Part, order: number, grow: number? } } = {}
	local aimedAt = -10
	local stunnedUntil = -10
	local stars: { Part } = {}
	local arrow: Model? = nil
	local arrowHeat = 0
	local attackers: { { key: string, model: Model } } = {}
	local bossPose: EventModels.Pose? = nil
	-- Le rocher du volcan qui vole vers son rond.
	local shot: Model? = nil
	local sea: Part? = nil
	local seaLevel = SEA_LOW
	local volcano: Model? = nil
	local volcanoSince = 0
	local eruptedAt = -10
	-- La piñata, son support, et d'où est parti chaque bonbon.
	local pinata: Model? = nil
	local stand: Model? = nil
	local pinataUp: Vector3? = nil
	local pinataSince = 0
	local origins: { [number]: Vector3 } = {}
	-- Chaque objet du happening : sa forme, ce qui marque sa place au sol (feuille, trésor) et le
	-- dernier coup reçu.
	local pieces: { [number]: { model: Model, mark: Instance?, up: Vector3, hitAt: number } } = {}
	local whirl: { Part } = {}
	local whirlUp: Vector3? = nil
	-- Train jouet : le rail et les voitures (la locomotive d'abord).
	local track: { Model } = {}
	local cars: { Model } = {}
	local arm = ToolSwing.new(folder)
	local toolName = ""
	local standing: BasePart? = nil -- le personnage, s'il est sur la planète affichée
	-- Trampolines : quand on a rebondi sur chacun, le rebond que le serveur a vu avant nous, et
	-- les champignons qui rentrent sous terre.
	local bounced: { [number]: number } = {}
	local pending = false
	local leaving: { { model: Model, up: Vector3, since: number } } = {}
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

	local function clearRing()
		if ring then
			ring.edge:Destroy()
			ring.fill:Destroy()
			ring = nil
		end
		if shot then
			shot:Destroy()
			shot = nil
		end
		for _, cell in zone do
			cell.part:Destroy()
		end
		table.clear(zone)
	end

	-- Le temps que laisse l'attaque et celui où l'on reste assommé : boss, ou rochers du volcan.
	local function timing(state: any): (number, number)
		if state.kind == "boss" then
			return EventConfig.Boss.AttackWarn, EventConfig.Boss.Stun
		end
		return EventConfig.Eruption.RockWarn, EventConfig.Eruption.Stun
	end

	-- Le sol à la place (`x`, `z`) d'une zone, tourné de `yaw`.
	local function zoneFrame(view: PlanetView.PlanetView, slam: any, x: number, z: number, yaw: number): CFrame
		local radius = view.surface.radius
		local up = BossShapes.toWorld(radius, slam.up, slam.forward, x, z)
		local ahead =
			BossShapes.toWorld(radius, slam.up, slam.forward, x + math.sin(yaw) * 0.5, z + math.cos(yaw) * 0.5)
		return view:frame(up, ahead - up)
	end

	-- La zone du boss, visible tout de suite ; elle se remplit, et pleine, le coup tombe.
	local function drawZone(view: PlanetView.PlanetView, state: any, progress: number)
		local slam = state.slam
		if #zone == 0 then
			local blocks = {}
			for _, shape in BossShapes.parts(state.name, slam.reach) do
				if shape.kind == "disc" then
					-- Une flaque : un rond pâle, et un autre qui grandit dedans.
					local base = zoneFrame(view, slam, shape.x, shape.z, 0)
					local width = shape.radius * 2
					local edge = Shapes.pillar(folder, width, 0.1, base * CFrame.new(0, 0.2, 0), DANGER)
					local fill = Shapes.pillar(folder, 0.1, 0.1, base * CFrame.new(0, 0.24, 0), DANGER)
					edge.Material = Enum.Material.Neon
					fill.Material = Enum.Material.Neon
					table.insert(zone, { part = edge, order = 2 })
					table.insert(zone, { part = fill, order = 0, grow = width })
				else
					table.insert(blocks, shape)
				end
			end
			for index, cell in BossShapes.cells(blocks) do
				-- Un rien de décalage en hauteur, là où deux morceaux se croisent.
				local at = zoneFrame(view, slam, cell.x, cell.z, cell.yaw)
					* CFrame.new(0, 0.22 + (index % 7) * 0.008, 0)
				local part = Shapes.block(folder, Vector3.new(cell.width, 0.1, cell.depth), at, DANGER)
				part.Material = Enum.Material.Neon
				table.insert(zone, { part = part, order = cell.order })
			end
		end
		for _, cell in zone do
			cell.part.Transparency = if cell.order <= progress then 0.35 else 0.72
			if cell.grow then
				local size = math.max(0.1, cell.grow * progress)
				cell.part.Size = Vector3.new(0.1, size, size)
			end
		end
	end

	-- Le coup du boss : ce qu'il fait jaillir tout le long de sa zone, du départ vers le bout.
	local function impact(view: PlanetView.PlanetView, name: string, slam: any)
		local cells = BossShapes.cells(BossShapes.parts(name, slam.reach))
		local step = math.max(1, math.ceil(#cells / IMPACTS))
		for index = 1, #cells, step do
			local cell = cells[index]
			local base = zoneFrame(view, slam, cell.x, cell.z, cell.yaw)
			task.delay(cell.order * 0.18, function()
				local part, turn, height = EventModels.impact(folder, name, index)
				local size = part.Size
				part.CFrame = base * CFrame.new(0, -size.Y / 2, 0) * turn
				TweenService:Create(part, TweenInfo.new(0.16, Enum.EasingStyle.Back), {
					CFrame = base * CFrame.new(0, height, 0) * turn,
				}):Play()
				task.delay(0.28, function()
					TweenService:Create(part, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						CFrame = base * CFrame.new(0, -0.4, 0) * turn,
						Size = size * 0.1,
						Transparency = 1,
					}):Play()
					task.delay(0.35, function()
						part:Destroy()
					end)
				end)
			end)
		end
	end

	-- Le rocher du volcan part en cloche et arrive quand son rond est plein.
	local function drawShot(view: PlanetView.PlanetView, state: any, progress: number)
		local mountain = volcano
		if not mountain then
			return
		end
		local from = (mountain:GetPivot() * CFrame.new(0, VOLCANO_TOP, 0)).Position
		local flying = shot or EventModels.shot(folder)
		shot = flying
		local target = view:frame(state.slam.up)
		local height = math.sin(progress * math.pi) * 12
		local at = from:Lerp((target * CFrame.new(0, 0.8, 0)).Position, progress) + target.UpVector * height
		flying:PivotTo(CFrame.new(at) * CFrame.Angles(clock * 7, clock * 5, 0))
	end

	local function drawRing(view: PlanetView.PlanetView, state: any, dt: number)
		local slam = state.slam
		if not slam then
			clearRing()
			return
		end
		slam.left = math.max(0, slam.left - dt)
		local warn = timing(state)
		local progress = math.clamp(1 - slam.left / warn, 0, 1)
		if slam.forward then
			drawZone(view, state, progress)
			return
		end
		local width = EventConfig.Eruption.RockRadius * 2
		local base = view:frame(slam.up)
		if not ring then
			local edge = Shapes.pillar(folder, width, 0.1, base * CFrame.new(0, 0.25, 0), DANGER)
			local fill = Shapes.pillar(folder, 0.1, 0.15, base * CFrame.new(0, 0.3, 0), DANGER)
			edge.Material = Enum.Material.Neon
			fill.Material = Enum.Material.Neon
			edge.Transparency = 0.65
			fill.Transparency = 0.35
			ring = { edge = edge, fill = fill }
		end
		if ring then
			local size = math.max(0.1, width * progress)
			ring.fill.Size = Vector3.new(0.15, size, size)
		end
		drawShot(view, state, progress)
	end

	-- Des étoiles tournent autour de la tête tant que le joueur est assommé.
	local function drawStars(root: BasePart?)
		if not root or clock >= stunnedUntil then
			for _, star in stars do
				star:Destroy()
			end
			table.clear(stars)
			return
		end
		if #stars == 0 then
			for _ = 1, 3 do
				local star = Shapes.block(folder, Vector3.one * 0.55, CFrame.identity, GOLD)
				star.Material = Enum.Material.Neon
				table.insert(stars, star)
			end
		end
		for index, star in stars do
			local angle = clock * 5 + index / 3 * 2 * math.pi
			star.CFrame = root.CFrame
				* CFrame.new(math.cos(angle) * 1.7, 3.2, math.sin(angle) * 1.7)
				* CFrame.Angles(angle, angle, 0)
		end
	end

	-- La flèche du trésor, devant les pieds du joueur, de la couleur du « chaud ou froid ».
	local function drawArrow(view: PlanetView.PlanetView?, root: BasePart?, state: any)
		local clue = if state and state.started and view and view.index == state.planet then state.clue else nil
		if arrow and (not clue or arrowHeat ~= state.heat or not arrow.Parent) then
			arrow:Destroy()
			arrow = nil
		end
		if not (clue and view and root) then
			return
		end
		local up = (root.Position - view.center).Unit
		local toward = clue - up * clue:Dot(up)
		if toward.Magnitude < 1e-3 then
			return
		end
		local direction = toward.Unit
		local model = arrow or EventModels.arrow(folder, HEAT[state.heat])
		arrow = model
		arrowHeat = state.heat
		local ahead = 4.5 + math.sin(clock * 5) * 0.5
		local at = (up + direction * (ahead / view.surface.radius)).Unit
		model:PivotTo(view:frame(at, direction) * CFrame.new(0, 0.7, 0))
	end

	local function clearBoss()
		clearRing()
		if boss then
			boss:Destroy()
			boss = nil
		end
		bossUp = nil
		bossPose = nil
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

	local function clearPinata()
		if pinata then
			pinata:Destroy()
			pinata = nil
		end
		if stand then
			stand:Destroy()
			stand = nil
		end
		pinataUp = nil
	end

	local function clearHappening()
		clearPinata()
		table.clear(origins)
		table.clear(bounced)
		pending = false
		for _, gone in leaving do
			gone.model:Destroy()
		end
		table.clear(leaving)
		for id in pieces do
			removePiece(id)
		end
		for _, part in whirl do
			part:Destroy()
		end
		table.clear(whirl)
		whirlUp = nil
		for _, model in track do
			model:Destroy()
		end
		table.clear(track)
		for _, model in cars do
			model:Destroy()
		end
		table.clear(cars)
		if sea then
			sea:Destroy()
			sea = nil
		end
		seaLevel = SEA_LOW
		if volcano then
			volcano:Destroy()
			volcano = nil
			clearRing()
		end
	end

	-- Le boss replonge sous terre avant de disparaître ; le dragon, lui, s'envole s'il n'est pas
	-- battu.
	local function sinkBoss(flies: boolean)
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
			Value = at * CFrame.new(0, if flies then 40 else -8, 0) * CFrame.Angles(0, math.pi, 0),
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
			copy.pieces[entry.id] = { up = entry.up, age = entry.age, hp = entry.hp, wagon = entry.wagon }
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

	local function drawBoss(view: PlanetView.PlanetView, root: BasePart?, state: any, active: { string })
		local up = state.up
		if not up then
			return
		end
		if bossUp ~= up then
			bossUp = up
			bossSince = clock
		end
		local model = boss
		if not model then
			model, bossPose = EventModels.Bosses[state.name](folder, false)
			boss = model
		end
		local body = model :: Model
		local toward = if root then (root.Position - view.center).Unit - up else Vector3.zAxis
		if toward.Magnitude < 1e-3 then
			toward = Vector3.zAxis
		end
		local base = view:frame(up, toward)
		local rise = math.min(1, (clock - bossSince) / RISE)
		local flinch = math.max(0, 1 - (clock - hitAt) / 0.2)
		local wind = if state.slam then math.min(1, (clock - aimedAt) / EventConfig.Boss.AttackWarn) else nil
		-- Sans membres à animer, il bondit pendant que la zone se remplit : on voit le coup venir.
		local leap = if wind and not bossPose then math.sin(wind * math.pi) else 0
		-- Le dragon arrive du ciel ; les autres sortent de terre.
		local entry = if state.name == "dragon" then (1 - rise) * 18 else (1 - rise) * -7
		body:PivotTo(
			base
				* CFrame.new(
					math.sin(clock * 60) * flinch * 0.35,
					entry + math.abs(math.sin(clock * 2.5)) * 0.25 + leap * 3.5,
					flinch * 0.5
				)
				* CFrame.Angles(flinch * 0.25 - leap * 0.35, 0, math.sin(clock * 2.5) * 0.05)
		)
		if bossPose then
			bossPose(clock, wind)
		end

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

	-- Marée : la mer monte et descend, les coquillages restent sur le sable.
	local function drawTide(view: PlanetView.PlanetView, state: any, dt: number)
		local water = sea or EventModels.sea(folder, view.center)
		sea = water
		local ground = (view:frame(Vector3.yAxis).Position - view.center).Magnitude
		local target = if state.high then SEA_HIGH else SEA_LOW
		seaLevel += (target - seaLevel) * math.min(1, dt * 1.6)
		local wave = math.sin(clock * 2.2) * 0.15
		water.Size = Vector3.one * (2 * (ground + seaLevel + wave))
		water.Transparency = if seaLevel < -0.9 then 1 else 0.45
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				drawn = { model = EventModels.shell(folder, id), mark = nil, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local rise = math.min(1, entry.age / RISE)
			drawn.model:PivotTo(view:frame(drawn.up) * CFrame.new(0, (1 - rise) * -1.5, 0) * CFrame.Angles(0, id * 2.3, 0))
		end
	end

	-- Éruption : le volcan sort de terre et tremble à chaque pépite, qui vole en cloche.
	local function drawEruption(view: PlanetView.PlanetView, state: any, dt: number)
		local settings = EventConfig.Eruption
		if not state.up then
			return
		end
		if not volcano then
			volcano = EventModels.volcano(folder)
			volcanoSince = clock
		end
		local mountain = volcano :: Model
		local rise = math.min(1, (clock - volcanoSince) / (RISE * 2))
		local shake = math.max(0, 1 - (clock - eruptedAt) / 0.35)
		mountain:PivotTo(view:frame(state.up) * CFrame.new(math.sin(clock * 55) * shake * 0.25, (1 - rise) * -7, 0))
		local top = (mountain:GetPivot() * CFrame.new(0, VOLCANO_TOP, 0)).Position
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				local mark = Shapes.pillar(folder, 2, 0.1, view:frame(entry.up) * CFrame.new(0, 0.1, 0), GOLD)
				mark.Material = Enum.Material.Neon
				mark.Transparency = 0.55
				drawn = { model = EventModels.ember(folder, id), mark = mark, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
				if entry.age < 0.3 then
					eruptedAt = clock
				end
			end
			local flown = math.min(1, entry.age / settings.Fall)
			local ground = view:frame(drawn.up)
			local at = top:Lerp((ground * CFrame.new(0, 0.8, 0)).Position, flown)
				+ ground.UpVector * (math.sin(flown * math.pi) * 9)
			local spin = if flown < 1 then entry.age * 8 else clock * 1.5
			drawn.model:PivotTo(CFrame.new(at) * CFrame.Angles(0, spin, if flown < 1 then spin else 0))
		end
	end

	-- La piñata tombe du ciel entre ses sucres d'orge, se balance, et s'agite sous les coups.
	-- Ses bonbons partent d'elle en cloche.
	local function drawPinata(view: PlanetView.PlanetView, root: BasePart?, state: any, dt: number)
		local settings = EventConfig.Pinata
		local up = state.up
		if not up or state.hp <= 0 then
			clearPinata()
		else
			if pinataUp ~= up then
				clearPinata()
				pinataUp = up
				pinataSince = clock
				local toward = if root then (root.Position - view.center).Unit - up else Vector3.zAxis
				if toward.Magnitude < 1e-3 then
					toward = Vector3.zAxis
				end
				local frame = EventModels.pinataStand(folder)
				frame:PivotTo(view:frame(up, toward))
				stand = frame
				pinata = EventModels.pinata(folder)
			end
			local frame = stand :: Model
			local body = pinata :: Model
			local rise = math.min(1, (clock - pinataSince) / RISE)
			local flinch = math.max(0, 1 - (clock - hitAt) / 0.45)
			body:PivotTo(
				frame:GetPivot()
					* CFrame.new(0, EventModels.PinataBar + (1 - rise) * 14, 0)
					* CFrame.Angles(
						math.sin(clock * 17) * flinch * 0.45,
						math.sin(clock * 0.9) * 0.4,
						math.sin(clock * 2.2) * 0.14 + math.sin(clock * 13) * flinch * 0.3
					)
			)
		end
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				local mark = Shapes.pillar(folder, 2, 0.1, view:frame(entry.up) * CFrame.new(0, 0.1, 0), GOLD)
				mark.Material = Enum.Material.Neon
				mark.Transparency = 0.55
				drawn = { model = EventModels.candy(folder, id), mark = mark, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local flown = math.min(1, entry.age / settings.Fall)
			local ground = view:frame(drawn.up)
			local rest = (ground * CFrame.new(0, 0.8, 0)).Position
			local from = origins[id] or (ground * CFrame.new(0, 8, 0)).Position
			local at = from:Lerp(rest, flown) + ground.UpVector * (math.sin(flown * math.pi) * 6)
			local spin = if flown < 1 then entry.age * 9 else clock * 1.5
			drawn.model:PivotTo(
				CFrame.new(at) * ground.Rotation * CFrame.Angles(0, spin, if flown < 1 then spin else 0)
			)
		end
	end

	-- Le champignon sort de terre, son étoile tourne au-dessus ; il s'écrase sous le rebond.
	local function mushroomFrame(view: PlanetView.PlanetView, up: Vector3, rise: number, hitAt_: number): CFrame
		local squash = math.max(0, 1 - (clock - hitAt_) / 0.3)
		return view:frame(up) * CFrame.new(0, (1 - rise) * -2.6 - math.sin(squash * math.pi) * 0.7, 0)
	end

	local function drawTrampolines(view: PlanetView.PlanetView, state: any, dt: number)
		local settings = EventConfig.Trampolines
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				local made = EventModels.star(folder)
				made:ScaleTo(0.75)
				drawn = { model = EventModels.trampoline(folder, id), mark = made, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local rise = math.min(1, entry.age / settings.Grow)
			drawn.model:PivotTo(mushroomFrame(view, drawn.up, rise, drawn.hitAt))
			-- Elle clignote quand le champignon va rentrer.
			local star = drawn.mark :: Model
			local hurried = settings.Rest - entry.age < 2.5 and clock % 0.3 < 0.1
			star:PivotTo(
				view:frame(drawn.up)
					* CFrame.new(0, if hurried then -20 else STAR_HEIGHT * rise + math.sin(clock * 3 + id) * 0.4, 0)
					* CFrame.Angles(0, clock * 2.5 + id, 0)
			)
		end
	end

	-- Cristaux chantants : ils sortent de terre, brillent quand ils jouent leur note, et battent
	-- doucement quand c'est au joueur.
	local function drawCrystals(view: PlanetView.PlanetView, state: any, dt: number)
		local idle = if state.phase == "play" then 0.2 + math.sin(clock * 4) * 0.08 else 0
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				drawn = { model = EventModels.songCrystal(folder, id), mark = nil, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local rise = math.min(1, entry.age / RISE)
			local lit = math.max(math.max(0, 1 - (clock - drawn.hitAt) / 0.6), idle)
			EventModels.lightCrystal(drawn.model, lit)
			drawn.model:PivotTo(
				view:frame(drawn.up) * CFrame.new(0, (1 - rise) * -5 + lit * 0.4, 0) * CFrame.Angles(0, id * 1.7 + clock * 0.2 * lit, 0)
			)
		end
	end

	-- Course d'anneaux : celui en cours est en pleine lumière, avec son rayon ; le suivant est pâle.
	-- Chaque anneau se tourne vers le joueur : on le voit en rond, on le traverse.
	local function drawRings(view: PlanetView.PlanetView, root: BasePart?, state: any, dt: number)
		local current: number? = nil
		for id in state.pieces do
			if not current or id < current then
				current = id
			end
		end
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				drawn = { model = EventModels.ring(folder), mark = nil, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			local frame = view:frame(drawn.up)
			local yaw = clock * 0.6 + id
			if root then
				local there = frame:PointToObjectSpace(root.Position)
				yaw = math.atan2(there.X, there.Z)
			end
			local rise = math.min(1, entry.age / RISE)
			EventModels.lightRing(drawn.model, if id == current then 0.85 + math.sin(clock * 5) * 0.15 else 0.1)
			drawn.model:PivotTo(
				frame * CFrame.new(0, (1 - rise) * -6 + 0.3 + math.sin(clock * 2 + id) * 0.25, 0) * CFrame.Angles(0, yaw, 0)
			)
		end
	end

	-- Train jouet : le rail se pose, puis la locomotive et ses wagons roulent dessus (la place de
	-- chacun vient du temps de route, comme sur le serveur) ; les wagons lancent des jouets au sol.
	local function drawTrain(view: PlanetView.PlanetView, state: any, dt: number)
		local center, run = state.up, state.run
		if not center or not run then
			return
		end
		local radius = view.surface.radius
		-- Pose un morceau sur le rail à cet angle, tourné dans le sens de la marche.
		local function lay(model: Model, angle: number)
			local here = view:frame(TrainTrack.place(radius, center, angle))
			local there = view:frame(TrainTrack.place(radius, center, angle + 0.02))
			local up = here.UpVector
			local direction = there.Position - here.Position
			direction -= up * direction:Dot(up)
			local at = here.Position + up * 0.05
			model:PivotTo(CFrame.lookAt(at, at + direction, up))
		end
		if #track == 0 then
			for index = 1, TRAIN_SEGMENTS do
				local piece = EventModels.rail(folder)
				lay(piece, (index - 0.5) / TRAIN_SEGMENTS * 2 * math.pi)
				track[index] = piece
			end
		end
		for wagon = 1, EventConfig.Train.Wagons do
			local car = cars[wagon]
			if not car then
				car = if wagon == 1 then EventModels.locomotive(folder) else EventModels.wagon(folder, wagon)
				cars[wagon] = car
			end
			lay(car, TrainTrack.angle(run, wagon))
			car:PivotTo(car:GetPivot() * CFrame.new(0, 0.4, 0)) -- les roues sur les rails
		end
		for id, entry in state.pieces do
			entry.age += dt
			local drawn = pieces[id]
			if not drawn then
				-- Une colonne dorée marque l'endroit où il retombe.
				local mark = Shapes.pillar(folder, 3, 0.1, view:frame(entry.up) * CFrame.new(0, 0.1, 0), GOLD)
				mark.Material = Enum.Material.Neon
				mark.Transparency = 0.55
				drawn = { model = EventModels.toy(folder, id), mark = mark, up = entry.up, hitAt = -10 }
				pieces[id] = drawn
			end
			-- Il part de son wagon (là où il était à ce moment), monte en arc et se pose.
			local flight = math.min(1, entry.age / EventConfig.Train.Fall)
			local ground = view:frame(entry.up)
			local launch = view:frame(TrainTrack.place(radius, center, TrainTrack.angle(run - entry.age, entry.wagon or 2)))
			local from = launch.Position + launch.UpVector * EventModels.CarHeight
			local to = ground.Position + ground.UpVector * 1
			local arc = launch.UpVector * (math.sin(flight * math.pi) * 9)
			local bob = if flight >= 1 then math.sin(clock * 4 + id) * 0.25 else 0
			drawn.model:PivotTo(
				CFrame.new(from:Lerp(to, flight) + arc + ground.UpVector * bob) * CFrame.Angles(clock * 3 + id, clock * 2, 0)
			)
		end
	end

	-- Les champignons utilisés rebondissent une dernière fois, puis rentrent.
	local function drawLeaving(view: PlanetView.PlanetView)
		for index = #leaving, 1, -1 do
			local gone = leaving[index]
			local age = clock - gone.since
			if age >= 0.8 then
				gone.model:Destroy()
				table.remove(leaving, index)
			else
				local sunk = math.max(0, (age - 0.35) / 0.45)
				gone.model:PivotTo(mushroomFrame(view, gone.up, 1 - sunk, gone.since))
			end
		end
	end

	-- L'étoile est prise (ou perdue) : le champignon s'en va ; elle éclate quand on l'atteint.
	local function leaveTrampoline(id: number, caught: boolean, mineToo: boolean, value: number?)
		local drawn = pieces[id]
		if not drawn then
			return
		end
		pieces[id] = nil
		table.insert(leaving, { model = drawn.model, up = drawn.up, since = if caught then clock else clock - 0.35 })
		local star = drawn.mark :: Model
		if not caught then
			star:Destroy()
			return
		end
		-- Le serveur a vu le rebond avant nous : on rebondit maintenant.
		if mineToo and clock - (bounced[id] or -10) > REBOUNCE then
			pending = true
		end
		task.delay(0.3, function()
			if star.Parent then
				local at = star:GetPivot()
				float(at.Position, `+{Locale.number(value or 0)}`, GOLD, 2.6)
				burst(at * CFrame.new(0, -1, 0), GOLD)
				star:Destroy()
			end
		end)
	end

	local function drawHappening(view: PlanetView.PlanetView, root: BasePart?, state: any, dt: number)
		if state.name == "trampolines" then
			drawTrampolines(view, state, dt)
			drawLeaving(view)
		elseif state.name == "crystals" then
			drawCrystals(view, state, dt)
		elseif state.name == "rings" then
			drawRings(view, root, state, dt)
		elseif state.name == "train" then
			drawTrain(view, state, dt)
		elseif state.name == "pinata" then
			drawPinata(view, root, state, dt)
		elseif state.name == "tide" then
			drawTide(view, state, dt)
		elseif state.name == "eruption" then
			drawEruption(view, state, dt)
			drawRing(view, state, dt)
		elseif state.name == "wind" then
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
				if pinata and event.hp <= 0 then
					local middle = pinata:GetPivot() * CFrame.new(0, EventModels.PinataBody, 0)
					for _, color in EventModels.CandyColors do
						burst(middle * CFrame.Angles(0, math.random() * 6, 0), color)
					end
				end
				if boss and lost > 0 then
					local at = boss:GetPivot()
					local spread = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
					float((at * CFrame.new(spread.X, 7.5, spread.Z)).Position, `-{lost}`, rgb(255, 120, 90), 2.4)
				end
			elseif event.type == "bossAim" then
				state.slam = { up = event.up, left = event.left, forward = event.forward, reach = event.reach }
				aimedAt = clock
				clearRing()
			elseif event.type == "bossSlam" then
				state.slam = nil
				state.hp = event.hp
				clearRing()
				local view = drawnOn
				if view and view.index == state.planet then
					if event.forward then
						impact(view, state.name, event)
					else
						burst(view:frame(event.up), DEBRIS[state.name] or DANGER)
					end
					if event.hit then
						local _, stun = timing(state)
						-- Les étoiles et le coup bloqué ne concernent que la personne visée.
						local root = standing
						if mine and root then
							stunnedUntil = clock + stun
							local up = (root.Position - view.center).Unit
							float(root.Position + up * 5, Locale.text("event.stunned"), DANGER, 6)
						end
					end
				end
			elseif event.type == "eventPiece" then
				state.clue = nil
				if pinata and not state.pieces[event.piece] then
					origins[event.piece] = (pinata:GetPivot() * CFrame.new(0, EventModels.PinataBody, 0)).Position
				end
				local entry = state.pieces[event.piece]
				if entry then
					entry.hp = event.hp
					local drawn = pieces[event.piece]
					if drawn then
						drawn.hitAt = clock
					end
				else
					state.pieces[event.piece] = { up = event.up, age = 0, hp = event.hp, wagon = event.wagon }
				end
				state.run = event.run or state.run -- train jouet : on se recale sur le serveur
			elseif event.type == "eventNote" then
				-- Cristaux : la mélodie, puis le jeu du joueur.
				local what = event.what
				if what == "listen" or what == "play" then
					state.phase = what
					state.length = event.length
					state.round = event.round
					state.progress = 0
					return
				end
				local drawn = pieces[event.crystal]
				if not drawn then
					return
				end
				drawn.hitAt = clock
				local view = drawnOn
				if what == "good" then
					state.progress = event.progress
				elseif what == "bad" then
					float(drawn.model:GetPivot().Position + Vector3.yAxis * 5, "✗", DANGER, 3.4)
				elseif what == "round" then
					state.caught += state.length or 0
					state.progress = state.length or 0
					float(drawn.model:GetPivot().Position + Vector3.yAxis * 5, `+{Locale.number(event.value)}`, GOLD, 3)
					if view then
						for index, color in EventModels.NoteColors do
							burst(view:frame(pieces[index] and pieces[index].up or drawn.up), color)
						end
					end
				end
			elseif event.type == "eventTide" then
				state.high = event.high
			elseif event.type == "eventHeat" then
				state.heat = event.heat
				state.clue = event.clue or state.clue
				-- Un mot au-dessus de la tête, en plus du bandeau.
				local root, view = standing, drawnOn
				if root and view and view.index == state.planet then
					local up = (root.Position - view.center).Unit
					float(root.Position + up * 5, Locale.text(`event.treasure.heat{event.heat}`), HEAT[event.heat], 5)
				end
			elseif event.type == "eventGone" then
				state.pieces[event.piece] = nil
				state.run = event.run or state.run
				if event.left then
					state.left = event.left -- course d'anneaux : du temps en plus
				end
				if state.name == "trampolines" then
					if event.caught then
						state.caught += 1
					end
					leaveTrampoline(event.piece, event.caught, mine and event.by == "player", event.value)
				elseif event.caught then
					state.caught += 1
					local drawn, view = pieces[event.piece], drawnOn
					if drawn then
						float(drawn.model:GetPivot().Position, `+{Locale.number(event.value)}`, GOLD, 2.6)
						if view and state.name ~= "wind" and state.name ~= "tide" then
							local color = if state.name == "geodes" then EventModels.geodeColor(event.piece) else GOLD
							burst(view:frame(drawn.up), color)
						end
					end
					removePiece(event.piece)
				end
			elseif event.type == "planetEventEnd" and state.id == event.id then
				if state.kind == "boss" then
					sinkBoss(state.name == "dragon" and not event.won)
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
				if state.started and state.run then
					state.run += dt -- le train roule, qu'on le regarde ou non
				end
			end
			if view ~= drawnOn then
				clearBoss()
				clearHappening()
				drawnOn = view
			end
			standing = if view then root else nil
			toolName = if state then state.name else toolName
			drawTrophy(view, trophies)
			local tool = TOOLS[toolName] or SWORD
			arm:update(dt, standing, tool.kind, tool.build)
			drawStars(standing)
			drawArrow(view, standing, state)
			if not (state and view and state.started and view.index == state.planet) then
				return
			end
			if state.kind == "boss" then
				drawBoss(view, root, state, active)
				drawRing(view, state, dt)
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
			-- La piñata se tape comme un boss.
			if pinata and distance((pinata:GetPivot() * CFrame.new(0, EventModels.PinataBody, 0)).Position) < PICK_BOSS then
				return "boss"
			end
			local best, bestDistance = nil :: number?, PICK_PIECE
			-- Une feuille est visée en son centre ; une géode ou un coffre, un peu plus haut.
			local height = if not self.state then 1.2
				elseif self.state.name == "wind" then 0
				elseif self.state.name == "crystals" then 2.4
				else 1.2
			for id, drawn in pieces do
				local gap = distance((drawn.model:GetPivot() * CFrame.new(0, height, 0)).Position)
				-- Au trampoline, on peut aussi viser l'étoile.
				if self.state and self.state.name == "trampolines" and drawn.mark then
					gap = math.min(gap, distance((drawn.mark :: Model):GetPivot().Position))
				end
				if gap < bestDistance then
					best, bestDistance = id, gap
				end
			end
			return best
		end,

		swing = function(_): boolean
			local state = self.state
			if not state or NO_TOOL[state.name] or clock < stunnedUntil then
				return false
			end
			arm:swing()
			return true
		end,

		where = function(_, aimed: any): Vector3?
			local state = self.state
			if not state then
				return nil
			end
			if aimed == "boss" then
				return state.up
			end
			local drawn = pieces[aimed]
			return if drawn then drawn.up else nil
		end,

		bounce = function(_, up: Vector3, height: number): number?
			local settings = EventConfig.Trampolines
			local state, view = self.state, drawnOn
			if pending then
				pending = false
				return settings.Bounce
			end
			if not (state and view and state.name == "trampolines" and view.index == state.planet) then
				return nil
			end
			-- Trop haut au-dessus : on passe par-dessus.
			if height > MovementConfig.JumpHeight + 1 then
				return nil
			end
			for id, entry in state.pieces do
				local drawn = pieces[id]
				if
					drawn
					and entry.age >= settings.Grow
					and clock - (bounced[id] or -10) > REBOUNCE
					and view.surface:distance(entry.up, up) <= settings.BounceReach
				then
					bounced[id] = clock
					drawn.hitAt = clock
					return settings.Bounce
				end
			end
			return nil
		end,
	}
	return self
end

return EventView
