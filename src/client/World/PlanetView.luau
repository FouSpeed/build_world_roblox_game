--!strict
-- La planète du joueur, en détail : sol, emplacements fantômes, arbres, machines, portail,
-- feuilles et aperçu de pose. Reflète ce que le serveur envoie.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local SphereMath = require(Shared.Planet.SphereMath)
local PlanetSim = require(Shared.Game.PlanetSim)
local PlayerData = require(Shared.Game.PlayerData)
local Locale = require(Shared.Locale)

local Models = require(script.Parent.Models)
local PlanetRenderer = require(script.Parent.PlanetRenderer)
local Shapes = require(script.Parent.Shapes)

local GHOST_COLOR = Color3.fromRGB(205, 235, 255)
local INCOME_COLOR = Color3.fromRGB(255, 215, 70)

export type PlanetView = {
	index: number,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3,
	surface: PlanetSurface.Surface,
	trees: { PlayerData.Tree },
	machines: { PlayerData.Machine },
	leaves: { [number]: Vector3 }, -- direction de chaque feuille au sol

	portalUp: (self: PlanetView) -> Vector3,
	frame: (self: PlanetView, up: Vector3, heading: Vector3?) -> CFrame,
	addTile: (self: PlanetView, tile: number) -> (),
	setMachines: (self: PlanetView, machines: { PlayerData.Machine }) -> (),
	-- Feuilles déposées qui attendent d'être transformées.
	setQueue: (self: PlanetView, leaves: number) -> (),
	addLeaf: (self: PlanetView, id: number, up: Vector3) -> (),
	removeLeaf: (self: PlanetView, id: number) -> (),
	setPreview: (self: PlanetView, tile: number?, valid: boolean?) -> (),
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
	treeIncome: (kind: string) -> number -- pièces par seconde, affichées sur chaque arbre
): PlanetView
	local kind = PlanetCatalog.Planets[index]
	local n = kind.TilesPerEdge
	local surface = PlanetSurface.new(kind.Radius, n, tiles)

	local model = Instance.new("Model")
	model.Name = "MyPlanet"
	local renderer = PlanetRenderer.new(surface, kind, center, model)

	local function folder(name: string): Folder
		local created = Instance.new("Folder")
		created.Name = name
		created.Parent = model
		return created
	end
	local ghostFolder = folder("Ghosts")
	local objectFolder = folder("Objects")
	local leafFolder = folder("Leaves")

	local ghosts: { [number]: Part } = {}
	local leafParts: { [number]: Part } = {}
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

	local built: { Instance } = {}
	local queued = 0
	local queueLabel: TextLabel? = nil

	local function showQueue()
		if queueLabel then
			queueLabel.Text = if queued > 0 then Locale.text("machine.queue", { n = queued }) else ""
		end
	end

	local function buildObjects()
		for _, object in built do
			object:Destroy()
		end
		table.clear(built)
		queueLabel = nil
		local function add(object: Model)
			object.Parent = objectFolder
			table.insert(built, object)
		end
		for _, tree in view.trees do
			local base = frame(CubeSphere.center(tree.tile, n))
			local object = Models.tree(base, kind.Colors)
			local anchor = Shapes.block(object, Vector3.one * 0.2, base * CFrame.new(0, 10.2, 0), GHOST_COLOR)
			anchor.Transparency = 1
			local income = string.gsub(string.format("%.1f", treeIncome(tree.kind)), "%.0$", "")
			Shapes.sign(anchor, Locale.text("tree.income", { n = income }), 7, 55).TextColor3 = INCOME_COLOR
			add(object)
		end
		for _, machine in view.machines do
			if machine.tile ~= 0 then
				local object = Models.machine(machine.kind, frame(CubeSphere.center(machine.tile, n)), kind.Colors, kind.Key)
				local first = object:FindFirstChildWhichIsA("BasePart")
				if first then
					local anchor = Shapes.block(
						object,
						Vector3.one * 0.2,
						frame(CubeSphere.center(machine.tile, n)) * CFrame.new(0, 5.6, 0),
						GHOST_COLOR
					)
					anchor.Transparency = 1
					Shapes.sign(anchor, Locale.text("machine.level", { n = machine.level }), 2.6, 30)
					if machine.kind == "basic" then
						local queueAnchor = Shapes.block(object, anchor.Size, anchor.CFrame * CFrame.new(0, -1, 0), GHOST_COLOR)
						queueAnchor.Transparency = 1
						queueLabel = Shapes.sign(queueAnchor, "", 3.6, 45)
					end
				end
				add(object)
			end
		end
		surface.obstacles = PlanetSim.obstacles(index, view.trees, view.machines)
		showQueue()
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
			buildObjects()
		end,

		setQueue = function(_, leaves: number)
			queued = leaves
			showQueue()
		end,

		addLeaf = function(_, id: number, up: Vector3)
			if leafParts[id] then
				return
			end
			view.leaves[id] = up
			local base = frame(up) * CFrame.new(0, 0.5, 0) * CFrame.Angles(0.3, (id * 2.4) % 6.28, 0.2)
			local leaf = Shapes.block(leafFolder, Vector3.new(1.2, 0.2, 0.85), base, kind.Colors.Leaf)
			leafParts[id] = leaf
		end,

		removeLeaf = function(_, id: number)
			local leaf = leafParts[id]
			local up = view.leaves[id]
			leafParts[id] = nil
			view.leaves[id] = nil
			if leaf and up then
				local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				local tween = TweenService:Create(leaf, info, {
					CFrame = leaf.CFrame + up * 3,
					Size = Vector3.one * 0.1,
				})
				tween.Completed:Once(function()
					leaf:Destroy()
				end)
				tween:Play()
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

		setVisible = function(_, visible: boolean)
			model.Parent = if visible then workspace else nil
		end,

		destroy = function(_)
			model:Destroy()
		end,
	}

	buildObjects()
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
	Shapes.sign(portalAnchor, Locale.text("sign.toIsland"), 7, 70)
	updateGhosts()
	model.Parent = workspace

	return view
end

return PlanetView
