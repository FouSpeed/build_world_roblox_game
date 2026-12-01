--!strict
-- La planète du joueur, en détail : sol, emplacements fantômes, arbres, machines, animaux,
-- portail, feuilles et aperçu de pose. Reflète ce que le serveur envoie.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local SphereMath = require(Shared.Planet.SphereMath)
local Economy = require(Shared.Game.Economy)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local AnimalView = require(script.Parent.AnimalView)
local CreatureView = require(script.Parent.CreatureView)
local Models = require(script.Parent.Models)
local PlanetRenderer = require(script.Parent.PlanetRenderer)
local PlanetStyle = require(script.Parent.PlanetStyle)
local Shapes = require(script.Parent.Shapes)

local GHOST_COLOR = Color3.fromRGB(205, 235, 255)
local MARK_COLOR = Color3.fromRGB(255, 80, 80)
local SEED_COLOR = Color3.fromRGB(255, 230, 90)

local SIGN_DISTANCE = 16 -- seuls les arbres proches affichent leur niveau
local FADE = 0.75 -- transparence d'un arbre qui cache le personnage
local SPIN_DISTANCE = 60 -- seuls les arbres uniques proches tournent
local GLIDE = 0.35 -- durée d'une feuille attirée jusqu'au joueur
local MAX_FALLING_SEEDS = 4 -- graines montrées en train de tomber en même temps, au plus

type TreeObject = {
	model: Model,
	label: TextLabel,
	sign: BillboardGui,
	parts: { BasePart },
	up: Vector3,
	crown: Vector3, -- centre du feuillage
	radius: number,
	faded: boolean,
	signature: string,
	spin: ((time: number) -> ())?, -- anime un arbre unique
}

export type PlanetView = {
	index: number,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3,
	surface: PlanetSurface.Surface,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	leaves: { [number]: Vector3 }, -- direction de chaque feuille au sol
	animals: AnimalView.AnimalView,
	creatures: CreatureView.CreatureView, -- celles à attraper (planète en cours)

	portalUp: (self: PlanetView) -> Vector3,
	frame: (self: PlanetView, up: Vector3, heading: Vector3?) -> CFrame,
	addTile: (self: PlanetView, tile: number) -> (),
	setMachines: (self: PlanetView, machines: { PlayerData.Machine }) -> (),
	setTrees: (self: PlanetView, trees: { PlayerData.Tree }) -> (),
	-- Met à jour taille, niveau et pièces affichés quand les arbres grandissent.
	refreshTrees: (self: PlanetView) -> (),
	-- Rend transparents les arbres entre la caméra et le personnage, et ne montre que les
	-- panneaux des arbres proches.
	focusTrees: (self: PlanetView, playerUp: Vector3, camera: Vector3) -> (),
	-- Entoure l'arbre que le joueur s'apprête à enlever.
	markTree: (self: PlanetView, tile: number?) -> (),
	-- Une graine tombe de l'arbre posé sur cette tuile.
	seedFall: (self: PlanetView, tile: number) -> (),
	-- Feuilles déposées qui attendent d'être transformées.
	setQueue: (self: PlanetView, leaves: number) -> (),
	-- Feuilles que le composteur transforme chaque seconde (affiché sur son panneau).
	setRate: (self: PlanetView, leavesPerSecond: number) -> (),
	addLeaf: (self: PlanetView, id: number, up: Vector3, value: number?) -> (),
	-- `toward` : la feuille ou le sac glisse jusqu'à ce point (ramassage automatique).
	removeLeaf: (self: PlanetView, id: number, toward: Vector3?) -> (),
	-- Un sac de ressource (planète terminée) : nouveau, ou dont le contenu a changé.
	setPile: (self: PlanetView, id: number, up: Vector3, amount: number) -> (),
	removePile: (self: PlanetView, id: number, toward: Vector3?) -> (),
	setPreview: (self: PlanetView, tile: number?, valid: boolean?) -> (),
	-- Allume ces cases (vide : n'en allume aucune).
	setHighlights: (self: PlanetView, tiles: { number }) -> (),
	-- Garde les particules de la planète autour du joueur et anime les arbres uniques proches.
	follow: (self: PlanetView, up: Vector3) -> (),
	setVisible: (self: PlanetView, visible: boolean) -> (),
	destroy: (self: PlanetView) -> (),
}

local PlanetView = {}

function PlanetView.new(
	index: number,
	center: Vector3,
	tiles: { number },
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	treeInfo: (tree: PlayerData.Tree) -> (number, string), -- niveau et texte du panneau
	portalKey: string -- texte du panneau du portail : où il mène
): PlanetView
	local kind = PlanetCatalog.get(index)
	local n = kind.TilesPerEdge
	local surface = PlanetSurface.new(kind.Radius, n, tiles)

	local model = Instance.new("Model")
	model.Name = "MyPlanet"
	local renderer = PlanetRenderer.new(surface, kind, center, model, true)
	local ambiance = PlanetStyle.ambiance(model, kind, center)
	if ambiance then
		ambiance(CubeSphere.center(CubeSphere.refId(kind.Spawn, n), n))
	end

	local function folder(name: string): Folder
		local created = Instance.new("Folder")
		created.Name = name
		created.Parent = model
		return created
	end
	local ghostFolder = folder("Ghosts")
	local objectFolder = folder("Objects")
	local treeFolder = folder("Trees")
	local leafFolder = folder("Leaves")
	local animalFolder = folder("Animals")
	local creatureFolder = folder("Creatures")
	local pileFolder = folder("Piles")
	local piles: { [number]: { model: Model, up: Vector3, size: number } } = {}

	local ghosts: { [number]: Part } = {}
	local leafParts: { [number]: Part } = {}
	local fallingSeeds = 0 -- graines en train de tomber (animation)
	local treeObjects: { [number]: TreeObject } = {}
	local view: PlanetView

	-- Repère posé au sol dans la direction `up`.
	local function frame(up: Vector3, heading: Vector3?): CFrame
		local look = SphereMath.tangentUnit(heading or kind.SpawnHeading, up)
		local position = center + up * surface:groundRadius(up)
		return CFrame.fromMatrix(position, look:Cross(up), up, -look)
	end

	local function tileFrame(tile: number): (CFrame, number, number)
		local corners = surface:tileCorners(tile)
		local up = CubeSphere.center(tile, n)
		local across = corners[2] - corners[1]
		local deep = corners[4] - corners[1]
		local right = SphereMath.tangentUnit(across, up)
		local base = CFrame.fromMatrix(center + up * surface.radius, right, up)
		return base, across.Magnitude, deep.Magnitude
	end

	local function updateGhosts()
		for tile, ghost in ghosts do
			if not surface.frontier[tile] then
				ghost:Destroy()
				ghosts[tile] = nil
			end
		end
		for tile in surface.frontier do
			if not ghosts[tile] then
				local base, width, depth = tileFrame(tile)
				local ghost = Shapes.block(
					ghostFolder,
					Vector3.new(width * 0.68, 0.25, depth * 0.68),
					base * CFrame.new(0, -0.45, 0),
					GHOST_COLOR
				)
				ghost.Transparency = 0.45
				ghosts[tile] = ghost
			end
		end
	end

	local preview = Shapes.block(objectFolder, Vector3.new(5, 0.2, 5), CFrame.new(center), GHOST_COLOR)
	preview.Material = Enum.Material.Neon
	preview.Transparency = 1

	-- Les cases où l'on peut planter ou poser, allumées pendant la plantation.
	local lit: { [number]: BasePart } = {}
	local spare: { BasePart } = {}

	local mark = Shapes.pillar(objectFolder, 7, 0.2, CFrame.new(center), MARK_COLOR)
	mark.Material = Enum.Material.Neon
	mark.Transparency = 1

	local built: { Instance } = {}
	local queued = 0
	local queueLabel: TextLabel? = nil
	-- Panneau du composteur : son niveau et ce qu'il transforme chaque seconde.
	local rate: number? = nil
	local levelLabel: TextLabel? = nil
	local composterLevel = 1

	local function showQueue()
		if queueLabel then
			queueLabel.Text = if queued > 0 then Locale.text("machine.queue", { n = queued }) else ""
		end
	end

	local function showRate()
		if not levelLabel then
			return
		end
		local text = Locale.text("machine.level", { n = composterLevel })
		if rate then
			text ..= "\n" .. Locale.text("machine.rate", {
				leaves = Locale.decimal(rate),
				blocks = Locale.decimal(rate / kind.LeavesPerBlock),
			})
		end
		levelLabel.Text = text
	end

	local function updateObstacles()
		surface.obstacles = PlanetSim.obstacles(index, view.trees, view.machines)
	end

	local function buildMachines()
		for _, object in built do
			object:Destroy()
		end
		table.clear(built)
		queueLabel = nil
		levelLabel = nil
		for _, machine in view.machines do
			if machine.tile ~= 0 then
				local base = frame(CubeSphere.center(machine.tile, n))
				local object = Models.machine(machine.kind, base, kind.Colors, kind.Look.Machine)
				local first = object:FindFirstChildWhichIsA("BasePart")
				if first then
					local anchor = Shapes.block(
						object,
						Vector3.one * 0.2,
						frame(CubeSphere.center(machine.tile, n)) * CFrame.new(0, 5.6, 0),
						GHOST_COLOR
					)
					anchor.Transparency = 1
					local composter = machine.kind == "basic"
					if composter then
						-- Deux lignes (niveau, puis feuilles → blocs) : un panneau plus grand, plus haut.
						anchor.CFrame *= CFrame.new(0, 0.6, 0)
					end
					local sign = Shapes.sign(
						anchor,
						Locale.text("machine.level", { n = machine.level }),
						if composter then 5 else 2.6,
						if composter then 45 else 30
					)
					if composter then
						levelLabel = sign
						composterLevel = machine.level
						local queueAnchor = Shapes.block(object, anchor.Size, anchor.CFrame * CFrame.new(0, -1.6, 0), GHOST_COLOR)
						queueAnchor.Transparency = 1
						queueLabel = Shapes.sign(queueAnchor, "", 3.6, 45)
					end
				end
				object.Parent = objectFolder
				table.insert(built, object)
			end
		end
		showQueue()
		showRate()
	end

	-- Ne reconstruit un arbre que si son aspect a changé.
	local function refreshTrees()
		local present: { [number]: boolean } = {}
		for _, tree in view.trees do
			present[tree.id] = true
			local level, text = treeInfo(tree)
			local scale = Economy.treeScale(level)
			local signature = `{tree.tile}/{tree.kind}/{math.floor(scale * 50 + 0.5)}`
			local object = treeObjects[tree.id]
			if not object or object.signature ~= signature then
				if object then
					object.model:Destroy()
				end
				local up = CubeSphere.center(tree.tile, n)
				local base = frame(up)
				local built = Models.tree(base, kind, tree.kind, scale)
				local parts = {}
				for _, child in built:GetDescendants() do
					if child:IsA("BasePart") then
						table.insert(parts, child)
					end
				end
				local anchor = Shapes.block(built, Vector3.one * 0.2, base * CFrame.new(0, 10.4 * scale, 0), GHOST_COLOR)
				anchor.Transparency = 1
				local label = Shapes.sign(anchor, "", 5.5, 60)
				label.TextColor3 = LootConfig.RarityColors[tree.kind]
				local sign = label.Parent :: BillboardGui
				sign.Enabled = false
				built.Parent = treeFolder
				object = {
					model = built,
					label = label,
					sign = sign,
					parts = parts,
					up = up,
					crown = (base * CFrame.new(0, 6 * scale, 0)).Position,
					radius = 3.8 * scale,
					faded = false,
					signature = signature,
					spin = if tree.kind == "unique" then Models.spinner(built) else nil,
				}
				treeObjects[tree.id] = object :: TreeObject
			end
			local current = object :: TreeObject
			if current.label.Text ~= text then
				current.label.Text = text
			end
		end
		for id, object in treeObjects do
			if not present[id] then
				object.model:Destroy()
				treeObjects[id] = nil
			end
		end
	end

	local portalTile = CubeSphere.refId(kind.Portal, n)
	local portalUp = CubeSphere.center(portalTile, n)

	view = {
		index = index,
		kind = kind,
		center = center,
		surface = surface,
		trees = trees,
		machines = machines,
		leaves = {},
		animals = AnimalView.new(animalFolder, frame),
		creatures = CreatureView.new(creatureFolder, frame, kind.Creature),

		portalUp = function(_)
			return portalUp
		end,

		frame = function(_, up: Vector3, heading: Vector3?)
			return frame(up, heading)
		end,

		addTile = function(_, tile: number)
			if renderer:addTile(tile) then
				updateGhosts()
			end
		end,

		setMachines = function(_, list: { PlayerData.Machine })
			view.machines = list
			buildMachines()
			updateObstacles()
		end,

		setTrees = function(_, list: { PlayerData.Tree })
			view.trees = list
			refreshTrees()
			updateObstacles()
		end,

		refreshTrees = function(_)
			refreshTrees()
		end,

		focusTrees = function(_, playerUp: Vector3, camera: Vector3)
			local head = center + playerUp * (surface.radius + 3)
			local line = head - camera
			local length = line.Magnitude
			if length < 1e-3 then
				return
			end
			local direction = line / length
			for _, object in treeObjects do
				-- Distance entre le feuillage et le segment qui va de la caméra au personnage.
				local along = math.clamp((object.crown - camera):Dot(direction), 0, length - 2)
				local faded = (camera + direction * along - object.crown).Magnitude < object.radius + 0.5
				if faded ~= object.faded then
					object.faded = faded
					for _, part in object.parts do
						part.LocalTransparencyModifier = if faded then FADE else 0
					end
				end
				object.sign.Enabled = not faded and surface:distance(object.up, playerUp) <= SIGN_DISTANCE
			end
		end,

		markTree = function(_, tile: number?)
			if not tile then
				mark.Transparency = 1
				return
			end
			local base = frame(CubeSphere.center(tile, n))
			mark.CFrame = base * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2)
			mark.Transparency = 0.35
		end,

		seedFall = function(_, tile: number)
			-- Une pluie de graines (arbres très rapides) : quelques-unes à la fois suffisent.
			if fallingSeeds >= MAX_FALLING_SEEDS then
				return
			end
			fallingSeeds += 1
			local base = frame(CubeSphere.center(tile, n))
			local seed = Shapes.ball(leafFolder, 1.4, (base * CFrame.new(2.5, 8, 0)).Position, SEED_COLOR)
			seed.Material = Enum.Material.Neon
			local fall = TweenService:Create(
				seed,
				TweenInfo.new(1.1, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
				{ Position = (base * CFrame.new(3.2, 0.7, 0)).Position }
			)
			fall.Completed:Once(function()
				task.delay(0.8, function()
					seed:Destroy()
					fallingSeeds -= 1
				end)
			end)
			fall:Play()
		end,

		setQueue = function(_, leaves: number)
			queued = leaves
			showQueue()
		end,

		setRate = function(_, leavesPerSecond: number)
			if rate ~= leavesPerSecond then
				rate = leavesPerSecond
				showRate()
			end
		end,

		addLeaf = function(_, id: number, up: Vector3, value: number?)
			if leafParts[id] then
				return
			end
			view.leaves[id] = up
			local base = frame(up) * CFrame.new(0, 0.5, 0) * CFrame.Angles(0.3, (id * 2.4) % 6.28, 0.2)
			-- Une feuille qui en vaut plusieurs est un peu plus grande.
			local size = math.min(1.8, 1 + 0.2 * math.log(math.max(1, value or 1), 2))
			local leaf = Shapes.block(leafFolder, Vector3.new(1.2, 0.2, 0.85) * size, base, kind.Colors.Leaf)
			leafParts[id] = leaf
		end,

		removeLeaf = function(_, id: number, toward: Vector3?)
			local leaf = leafParts[id]
			local up = view.leaves[id]
			leafParts[id] = nil
			view.leaves[id] = nil
			if leaf and up then
				local info = if toward
					then TweenInfo.new(GLIDE, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					else TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				local tween = TweenService:Create(leaf, info, {
					CFrame = if toward then leaf.CFrame.Rotation + toward else leaf.CFrame + up * 3,
					Size = Vector3.one * (if toward then 0.4 else 0.1),
				})
				tween.Completed:Once(function()
					leaf:Destroy()
				end)
				tween:Play()
			end
		end,

		setPile = function(_, id: number, up: Vector3, amount: number)
			-- Le sac grossit avec son contenu, par crans pour ne pas le refaire sans cesse.
			local size = math.min(1.8, 0.8 + 0.25 * math.floor(math.log10(math.max(1, amount)) * 2))
			local old = piles[id]
			if old and old.size == size then
				return
			end
			if old then
				old.model:Destroy()
			end
			local base = frame(up) * CFrame.Angles(0, (id * 2.4) % 6.28, 0)
			local sack = Models.sack(base, kind.Colors.Resource, size)
			sack.Parent = pileFolder
			piles[id] = { model = sack, up = up, size = size }
		end,

		removePile = function(_, id: number, toward: Vector3?)
			local pile = piles[id]
			if not pile then
				return
			end
			piles[id] = nil
			for _, part in pile.model:GetChildren() do
				if part:IsA("BasePart") then
					local info = if toward
						then TweenInfo.new(GLIDE, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						else TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					TweenService:Create(part, info, {
						CFrame = if toward then part.CFrame.Rotation + toward else part.CFrame + pile.up * 3,
						Size = Vector3.one * (if toward then 0.3 else 0.1),
					}):Play()
				end
			end
			task.delay(GLIDE + 0.05, function()
				pile.model:Destroy()
			end)
		end,

		setHighlights = function(_, tiles: { number })
			local wanted: { [number]: boolean } = {}
			for _, tile in tiles do
				wanted[tile] = true
			end
			for tile, part in lit do
				if not wanted[tile] then
					lit[tile] = nil
					part.Transparency = 1
					table.insert(spare, part)
				end
			end
			for tile in wanted do
				if not lit[tile] then
					local part = table.remove(spare)
					if not part then
						local made = Shapes.block(objectFolder, Vector3.one, CFrame.new(center), Color3.fromRGB(80, 255, 120))
						made.Material = Enum.Material.Neon
						part = made
					end
					local base, width, depth = tileFrame(tile)
					local shown = part :: BasePart
					shown.Size = Vector3.new(width * 0.7, 0.15, depth * 0.7)
					shown.CFrame = base * CFrame.new(0, 0.12, 0)
					shown.Transparency = 0.55
					lit[tile] = shown
				end
			end
		end,

		setPreview = function(_, tile: number?, valid: boolean?)
			if not tile then
				preview.Transparency = 1
				return
			end
			local base, width, depth = tileFrame(tile)
			preview.Size = Vector3.new(width * 0.9, 0.3, depth * 0.9)
			preview.CFrame = base * CFrame.new(0, 0.2, 0)
			preview.Color = if valid then Color3.fromRGB(80, 255, 120) else Color3.fromRGB(255, 80, 80)
			preview.Transparency = 0.35
		end,

		follow = function(_, up: Vector3)
			if ambiance then
				ambiance(up)
			end
			local time = os.clock()
			for _, object in treeObjects do
				local spin = object.spin
				if spin and surface:distance(object.up, up) <= SPIN_DISTANCE then
					spin(time)
				end
			end
		end,

		setVisible = function(_, visible: boolean)
			model.Parent = if visible then workspace else nil
		end,

		destroy = function(_)
			model:Destroy()
		end,
	}

	buildMachines()
	refreshTrees()
	updateObstacles()
	local portalHeading = SphereMath.tangentUnit(
		CubeSphere.center(CubeSphere.refId(kind.Spawn, n), n) - portalUp,
		portalUp
	)
	local portal = Models.portal(frame(portalUp, portalHeading))
	portal.Parent = model
	local portalAnchor = Shapes.block(
		portal,
		Vector3.one * 0.2,
		frame(portalUp) * CFrame.new(0, 7.8, 0),
		GHOST_COLOR
	)
	portalAnchor.Transparency = 1
	Shapes.sign(portalAnchor, Locale.text(portalKey), 7, 70)
	updateGhosts()
	model.Parent = workspace

	return view
end

return PlanetView
