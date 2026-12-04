--!strict
-- Ce que le joueur voit de l'observatoire : ses planètes en grand dans le ciel (vraies tuiles
-- et vrais arbres, avec peu de pièces), les socles des reliques, la poussière scintillante,
-- les étoiles filantes et la petite planète qui tourne au-dessus des portails ronds. Seuls les
-- socles ont une collision.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CubeSphere = require(Shared.Planet.CubeSphere)
local SphereMath = require(Shared.Planet.SphereMath)
local Economy = require(Shared.Game.Economy)
local Observatory = require(Shared.Game.Observatory)
local PlayerData = require(Shared.Game.PlayerData)
local Quality = require(Shared.Game.Quality)
local Relics = require(Shared.Game.Relics)
local Scenery = require(Shared.Planet.Scenery)
local Locale = require(Shared.Locale)

local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)
local Models = require(script.Parent.Models)
local PlanetStyle = require(script.Parent.PlanetStyle)
local RelicModels = require(script.Parent.RelicModels)
local SceneryModels = require(script.Parent.SceneryModels)
local Shapes = require(script.Parent.Shapes)

-- Socle d'une relique
local PEDESTAL_NIGHT = Color3.fromRGB(42, 46, 100)
local PEDESTAL_DEEP = Color3.fromRGB(28, 30, 68)
local PEDESTAL_PURPLE = Color3.fromRGB(128, 86, 205)
local PEDESTAL_GLOW = Color3.fromRGB(170, 135, 255)
local RELIC_HEIGHT = 5.8 -- centre de la relique au-dessus du sol
local PICK_HEIGHT = 4.5
local PICK_RADIUS = 3.8
local STARS_COLOR = Color3.fromRGB(255, 220, 60)

local TILE_OVERLAP = 1.05 -- les tuiles se recouvrent un peu pour ne pas laisser de jour
local SIGN_WIDTH = 80
local EYE_HEIGHT = 5 -- hauteur du regard au-dessus du sol de la plateforme
-- Chaque planète penche son dessus, où tout a commencé, vers la plateforme.
local LEAN_UP, LEAN_FORWARD = 0.6, 0.8
local STAR_MIN, STAR_MAX = 1.5, 4.5 -- secondes entre deux étoiles filantes
local STAR_COLOR = Color3.fromRGB(255, 245, 215)
local DECOR_SIZE = 4 --le décor est grossi pour se voir de la plateforme
local CLOUD_HEIGHT = 8

export type Planet = {
	planet: number,
	finished: boolean,
	tiles: { number }?, -- nil : planète entière
	trees: { PlayerData.Tree },
	label: string,
}

-- La relique posée sur un socle.
export type Placed = { key: string, level: number }

export type ObservatoryView = {
	show: (self: ObservatoryView, slot: number, planets: { Planet }, clock: number) -> (),
	-- Dessine les socles ouverts, ceux des planètes `open`, avec la relique que chacun porte
	-- (clés : numéros des planètes).
	pedestals: (self: ObservatoryView, open: { number }, relics: { [number]: Placed }) -> (),
	-- La planète du socle que traverse le rayon, nil si aucun.
	pickPedestal: (self: ObservatoryView, origin: Vector3, direction: Vector3) -> number?,
	hide: (self: ObservatoryView) -> (),
	-- Une tuile posée pendant que le joueur regarde la planète en cours.
	addTile: (self: ObservatoryView, planet: number, tile: number) -> (),
	-- La planète que traverse le rayon, nil si aucune.
	pick: (self: ObservatoryView, origin: Vector3, direction: Vector3) -> number?,
	update: (self: ObservatoryView, dt: number) -> (),
	-- Panneaux et petite planète tournante des deux portails ronds du joueur.
	decorate: (self: ObservatoryView, slot: number) -> (),
	-- La même chose pour le portail de retour d'une plateforme visitée (une fois suffit).
	decorateExit: (self: ObservatoryView, slot: number) -> (),
}

local ObservatoryView = {}

-- Rotation qui amène le dessus d'une planète vers le haut et vers celui qui la regarde.
local function leaning(toViewer: Vector3): CFrame
	local target = (Vector3.yAxis * LEAN_UP + toViewer.Unit * LEAN_FORWARD).Unit
	return CFrame.fromAxisAngle(Vector3.yAxis:Cross(target).Unit, math.acos(Vector3.yAxis:Dot(target)))
end

-- Une tuile en une seule pièce : un bloc posé à plat sur la sphère. `n` : tuiles par arête de
-- face (moins que la planète pour une planète terminée en qualité basse).
local function drawTile(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3,
	lean: CFrame,
	tile: number,
	n: number
)
	local faceIndex, i, j = CubeSphere.fromId(tile, n)
	local function corner(x: number, y: number): Vector3
		return lean * (CubeSphere.direction(faceIndex, x, y, n) * kind.Radius)
	end
	local corners = { corner(i, j), corner(i + 1, j), corner(i + 1, j + 1), corner(i, j + 1) }
	local color = PlanetStyle.tileColor(kind, tile, n)
	Shapes.tileBlock(parent, center, corners, PlanetCatalog.CliffDepth, TILE_OVERLAP, color)
end

-- Le décor d'une case de la planète (une vraie case, même sous de grandes tuiles).
local function drawDecor(parent: Instance, kind: PlanetCatalog.PlanetKind, center: Vector3, lean: CFrame, tile: number)
	SceneryModels.decorate(
		parent,
		kind,
		tile,
		if GraphicsQuality.low() then Scenery.FarShare.low else Scenery.FarShare.high,
		DECOR_SIZE,
		center,
		lean * CubeSphere.center(tile, kind.TilesPerEdge),
		function(_: Vector3): number
			return kind.Radius
		end
	)
end

-- Un arbre vu de loin : tronc et feuillage, à la couleur de sa rareté.
local function drawTree(
	parent: Instance,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3,
	lean: CFrame,
	tree: PlayerData.Tree,
	clock: number
)
	local scale = Economy.treeScale(Economy.treeLevel(clock - tree.birth))
	local up = lean * CubeSphere.center(tree.tile, kind.TilesPerEdge)
	local right = SphereMath.tangentUnit(up:Cross(Vector3.new(0.31, 0.57, 0.76)), up)
	local base = CFrame.fromMatrix(center + up * kind.Radius, right, up)
	Models.distantTree(parent, base * Models.facing(kind, tree.tile), kind, tree.kind, scale)
end

-- Un socle : colonne bleu nuit, dessus violet et anneau lumineux. Vide, il montre un halo
-- pâle et un « ? » ; sinon la relique, ses étoiles et quelques scintillements.
local function drawPedestal(parent: Instance, foot: Vector3, placed: Placed?): Model?
	local base = CFrame.new(foot)
	local solid = Shapes.pillar(parent, 3, 3, base, PEDESTAL_NIGHT)
	solid.CanCollide = true
	Shapes.pillar(parent, 4.2, 0.5, base, PEDESTAL_DEEP)
	Shapes.pillar(parent, 3.9, 0.18, base * CFrame.new(0, 2.85, 0), PEDESTAL_GLOW).Material = Enum.Material.Neon
	Shapes.pillar(parent, 3.5, 0.45, base * CFrame.new(0, 3, 0), PEDESTAL_PURPLE)

	local above = foot + Vector3.yAxis * RELIC_HEIGHT
	local anchor = Shapes.block(parent, Vector3.one, CFrame.new(above), STAR_COLOR)
	anchor.Transparency = 1

	if not placed then
		local halo = Shapes.ball(parent, 2.4, above - Vector3.yAxis * 0.6, PEDESTAL_GLOW)
		halo.Material = Enum.Material.Neon
		halo.Transparency = 0.75
		Shapes.sign(anchor, "?", 9, 250)
		return nil
	end

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Rate = 6
	sparkles.Lifetime = NumberRange.new(0.8, 1.6)
	sparkles.Speed = NumberRange.new(1, 2.4)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	local relic = RelicModels.create(placed.key)
	sparkles.Color = ColorSequence.new(STAR_COLOR, (Relics.get(placed.key) :: any).Color)
	sparkles.LightEmission = 1
	sparkles.LightInfluence = 0
	sparkles.Parent = anchor

	local stars = Shapes.block(parent, Vector3.one, CFrame.new(above + Vector3.yAxis * 3), STAR_COLOR)
	stars.Transparency = 1
	Shapes.sign(stars, string.rep("★", placed.level), 7.5, 250).TextColor3 = STARS_COLOR

	relic:PivotTo(CFrame.new(above))
	relic.Parent = parent
	return relic
end

function ObservatoryView.new(): ObservatoryView
	local sky: Model? = nil
	local plinths: Model? = nil
	local plinthSpheres: { Observatory.Sphere } = {}
	local plinthPlanets: { number } = {}
	local floating: { { model: Model, position: Vector3 } } = {}
	local drawnRelics = ""
	local spheres: { Observatory.Sphere } = {}
	local shown: { Planet } = {}
	local folders: { [number]: { folder: Instance, center: Vector3, lean: CFrame } } = {}
	local platform = Vector3.zero
	local nextStar = 0
	local spinning: { { anchor: BasePart, ball: BasePart, ring: BasePart } } = {}
	local skies: { SceneryModels.SkyView } = {}
	local random = Random.new()
	local view: ObservatoryView

	local function drawPlanet(parent: Instance, entry: Planet, center: Vector3, clock: number)
		local kind = PlanetCatalog.get(entry.planet)
		local lean = leaning(platform + Vector3.yAxis * EYE_HEIGHT - center)
		local model = Instance.new("Model")
		model.Name = `Planet{entry.planet}`

		if entry.tiles then
			-- Planète en cours : le noyau lumineux se voit là où il manque des tuiles.
			local core = Shapes.ball(model, kind.CoreRadius * 2, center, kind.Colors.Core)
			core.Material = Enum.Material.Neon
		else
			-- Planète entière : une boule cachée sous les tuiles bouche les interstices.
			Shapes.ball(model, (kind.Radius - 1) * 2, center, kind.Colors.TileDark)
		end

		local tiles = Instance.new("Folder")
		tiles.Name = "Tiles"
		tiles.Parent = model
		if entry.tiles then
			for _, tile in entry.tiles do
				drawTile(tiles, kind, center, lean, tile, kind.TilesPerEdge)
				drawDecor(tiles, kind, center, lean, tile)
			end
		else
			-- Qualité basse : de plus grandes tuiles, bien moins nombreuses.
			local n = Quality.observatoryEdge(kind.TilesPerEdge, GraphicsQuality.low())
			for tile = 1, CubeSphere.tileCount(n) do
				drawTile(tiles, kind, center, lean, tile, n)
			end
			for tile = 1, CubeSphere.tileCount(kind.TilesPerEdge) do
				drawDecor(tiles, kind, center, lean, tile)
			end
		end
		for _, tree in entry.trees do
			drawTree(model, kind, center, lean, tree, clock)
		end
		-- Nuages, anneau et lune tout autour, même sur le côté pas encore construit.
		local clouds = if GraphicsQuality.low() then Scenery.Clouds.low else Scenery.Clouds.high
		local reach = math.min(18, kind.Radius * 0.3)
		table.insert(
			skies,
			SceneryModels.sky(model, kind, entry.planet, center, CLOUD_HEIGHT, reach, clouds, lean)
		)

		local anchor = Shapes.block(model, Vector3.one, CFrame.new(center + Vector3.yAxis * (kind.Radius + 24)), STAR_COLOR)
		anchor.Name = "Label"
		anchor.Transparency = 1
		Shapes.sign(anchor, entry.label, SIGN_WIDTH, 3000)
		model.Parent = parent
		folders[entry.planet] = { folder = tiles, center = center, lean = lean }
	end

	-- Poussière scintillante autour de la plateforme.
	local function dust(parent: Instance)
		local box = Shapes.block(parent, Vector3.new(90, 34, 90), CFrame.new(platform + Vector3.yAxis * 14), STAR_COLOR)
		box.Transparency = 1
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 22
		emitter.Lifetime = NumberRange.new(4, 7)
		emitter.Speed = NumberRange.new(0.2, 0.9)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Color = ColorSequence.new(STAR_COLOR, Color3.fromRGB(180, 160, 255))
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Parent = box
	end

	local function shootingStar(parent: Instance)
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local start = platform
			+ Vector3.new(side * random:NextNumber(60, 320), random:NextNumber(110, 300), -random:NextNumber(380, 640))
		local travel = Vector3.new(-side * random:NextNumber(120, 240), -random:NextNumber(40, 110), 0)
		local star = Shapes.block(
			parent,
			Vector3.new(0.9, 0.9, random:NextNumber(14, 26)),
			CFrame.lookAt(start, start + travel),
			STAR_COLOR
		)
		star.Material = Enum.Material.Neon
		local duration = random:NextNumber(0.8, 1.4)
		TweenService:Create(star, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
			CFrame = star.CFrame + travel,
			Transparency = 1,
		}):Play()
		Debris:AddItem(star, duration)
	end

	local function orbiter(portal: Instance)
		local anchor = portal:WaitForChild("Orbit") :: BasePart
		local ball = Shapes.ball(portal, 2.8, anchor.Position, Color3.fromRGB(120, 170, 255))
		local ring = Shapes.pillar(portal, 4.8, 0.16, anchor.CFrame, Color3.fromRGB(255, 215, 80))
		table.insert(spinning, { anchor = anchor, ball = ball, ring = ring })
	end

	local function sign(portal: Instance, key: string)
		local anchor = portal:WaitForChild("Sign") :: BasePart
		Shapes.sign(anchor, Locale.text(key), 11, 250)
	end

	local exits: { [number]: boolean } = {}
	local function decorateExit(slot: number)
		if exits[slot] then
			return
		end
		exits[slot] = true
		task.spawn(function()
			local platforms = workspace:WaitForChild("Observatories")
			local exit = platforms:WaitForChild(`Observatory{slot}`):WaitForChild("ReturnPortal")
			sign(exit, "sign.toIsland")
			orbiter(exit)
		end)
	end

	view = {
		show = function(_, slot: number, planets: { Planet }, clock: number)
			view:hide()
			platform = WorldConfig.observatoryCenter(slot)
			local model = Instance.new("Model")
			model.Name = "MySky"
			local radii = {}
			for index, entry in planets do
				radii[index] = PlanetCatalog.get(entry.planet).Radius
			end
			local places = Observatory.layout(radii)
			for index, entry in planets do
				local center = platform + Vector3.yAxis * EYE_HEIGHT + places[index]
				drawPlanet(model, entry, center, clock)
				-- Un peu plus large que la planète : plus facile à toucher du doigt.
				spheres[index] = { center = center, radius = PlanetCatalog.get(entry.planet).Radius * 1.15 }
			end
			shown = planets
			dust(model)
			nextStar = 1
			sky = model
			model.Parent = workspace
		end,

		pedestals = function(_, open: { number }, relics: { [number]: Placed })
			if not sky then
				return
			end
			local parts = {}
			for _, planet in open do
				local placed = relics[planet]
				table.insert(parts, if placed then `{planet}={placed.key}{placed.level}` else `{planet}`)
			end
			local wanted = table.concat(parts, "|")
			if plinths and wanted == drawnRelics then
				return
			end
			drawnRelics = wanted
			if plinths then
				plinths:Destroy()
			end
			table.clear(plinthSpheres)
			table.clear(plinthPlanets)
			table.clear(floating)
			local model = Instance.new("Model")
			model.Name = "MyPedestals"
			for _, planet in open do
				local foot = platform + Observatory.pedestalOffset(planet)
				local relic = drawPedestal(model, foot, relics[planet])
				if relic then
					table.insert(floating, { model = relic, position = foot + Vector3.yAxis * RELIC_HEIGHT })
				end
				table.insert(plinthSpheres, { center = foot + Vector3.yAxis * PICK_HEIGHT, radius = PICK_RADIUS })
				table.insert(plinthPlanets, planet)
			end
			plinths = model
			model.Parent = workspace
		end,

		pickPedestal = function(_, origin: Vector3, direction: Vector3): number?
			local index = Observatory.pick(origin, direction, plinthSpheres)
			return if index then plinthPlanets[index] else nil
		end,

		hide = function(_)
			if sky then
				sky:Destroy()
				sky = nil
			end
			if plinths then
				plinths:Destroy()
				plinths = nil
			end
			table.clear(plinthSpheres)
			table.clear(plinthPlanets)
			table.clear(floating)
			table.clear(spheres)
			table.clear(folders)
			table.clear(skies)
			shown = {}
		end,

		addTile = function(_, planet: number, tile: number)
			local drawn = folders[planet]
			if drawn then
				local kind = PlanetCatalog.get(planet)
				drawTile(drawn.folder, kind, drawn.center, drawn.lean, tile, kind.TilesPerEdge)
				drawDecor(drawn.folder, kind, drawn.center, drawn.lean, tile)
			end
		end,

		pick = function(_, origin: Vector3, direction: Vector3): number?
			local index = Observatory.pick(origin, direction, spheres)
			return if index then shown[index].planet else nil
		end,

		update = function(_, dt: number)
			local time = os.clock()
			for _, item in spinning do
				local turn = item.anchor.CFrame * CFrame.Angles(0, time * 0.8, 0)
				item.ball.CFrame = turn * CFrame.new(0, math.sin(time * 2) * 0.3, 0)
				-- Anneau penché, l'axe du cylindre vers le haut.
				item.ring.CFrame = item.ball.CFrame * CFrame.Angles(0.35, 0, math.pi / 2 + 0.2)
			end
			for _, sky_ in skies do
				sky_:update(time)
			end
			-- Les reliques flottent et tournent lentement.
			for index, item in floating do
				item.model:PivotTo(
					CFrame.new(item.position + Vector3.yAxis * (math.sin(time * 1.6 + index) * 0.35))
						* CFrame.Angles(0, time * 0.7, 0)
				)
			end
			if sky then
				nextStar -= dt
				if nextStar <= 0 then
					nextStar = random:NextNumber(STAR_MIN, STAR_MAX)
					shootingStar(sky)
				end
			end
		end,

		decorate = function(_, slot: number)
			task.spawn(function()
				local island = workspace:WaitForChild("Island")
				local entrance = island:WaitForChild("ObservatoryPortal")
				sign(entrance, "sign.observatory")
				orbiter(entrance)
			end)
			decorateExit(slot)
		end,

		decorateExit = function(_, slot: number)
			decorateExit(slot)
		end,
	}
	return view
end

-- Endroit et regard à l'arrivée sur sa plateforme : face aux planètes.
function ObservatoryView.arrival(slot: number): CFrame
	local position = WorldConfig.observatoryCenter(slot) + WorldConfig.Observatory.Arrival
	return CFrame.lookAt(position, position - Vector3.zAxis)
end

return ObservatoryView
