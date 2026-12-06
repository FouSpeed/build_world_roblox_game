--!strict
-- Dessine le sol d'une planète : noyau lumineux, tuiles et falaises sur les bords.
-- Une tuile ajoutée ne redessine que ce qui change. En qualité basse, une tuile est un seul
-- bloc (quatre cales sinon) et n'a pas de motif ; un changement de qualité redessine les tuiles.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local Scenery = require(Shared.Planet.Scenery)

local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)
local PlanetStyle = require(script.Parent.PlanetStyle)
local SceneryModels = require(script.Parent.SceneryModels)
local Shapes = require(script.Parent.Shapes)

local POP_HEIGHT = 3
local DECOR_SIZE = 1.4
local LOW_OVERLAP = 1.02 -- blocs de la qualité basse : à peine plus grands, pour ne pas laisser de jour

export type PlanetRenderer = {
	addTile: (self: PlanetRenderer, tile: number) -> boolean,
}

local PlanetRenderer = {}

-- `surface` est modifiée par `addTile`. `detailed` : avec les petits motifs et le décor de la
-- planète, pour celle que l'on voit de près.
function PlanetRenderer.new(
	surface: PlanetSurface.Surface,
	kind: PlanetCatalog.PlanetKind,
	center: Vector3,
	parent: Instance,
	detailed: boolean?
): PlanetRenderer
	local colors = kind.Colors
	local cliffs: { [string]: Part } = {}

	local core = Shapes.ball(parent, kind.CoreRadius * 2, center, colors.Core)
	core.Name = "Core"
	core.Material = Enum.Material.Neon

	local tiles = Instance.new("Folder")
	tiles.Name = "Tiles"
	tiles.Parent = parent
	local walls = Instance.new("Folder")
	walls.Name = "Cliffs"
	walls.Parent = parent
	local low = GraphicsQuality.low()

	local function drawTile(tile: number): Model
		local corners = surface:tileCorners(tile)
		local a, b, c, d = corners[1], corners[2], corners[3], corners[4]
		local color = PlanetStyle.tileColor(kind, tile, surface.tilesPerEdge)
		local model = Instance.new("Model")
		model.Name = `Tile{tile}`
		if low then
			Shapes.tileBlock(model, center, corners, PlanetCatalog.TileThickness, LOW_OVERLAP, color)
		else
			-- Même diagonale (a-c) que PlanetSurface.groundRadius.
			Shapes.triangle(model, center, a, b, c, PlanetCatalog.TileThickness, color)
			Shapes.triangle(model, center, a, c, d, PlanetCatalog.TileThickness, color)
		end
		-- Planète 11 : ses blocs s'embellissent avec le niveau (reflets, puis une case sur deux
		-- lumineuse).
		if kind.TileReflectance or kind.GlowTiles then
			local _, i, j = CubeSphere.fromId(tile, surface.tilesPerEdge)
			local glow = kind.GlowTiles and (i + j) % 2 == 0
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Reflectance = kind.TileReflectance or 0
					if glow then
						part.Material = Enum.Material.Neon
						part.Color = color:Lerp(Color3.new(0, 0, 0), 0.45) -- moins éblouissant
					end
				end
			end
		end
		if detailed then
			if not low then
				PlanetStyle.decorate(model, kind, surface, center, tile)
			end
			SceneryModels.decorate(
				model,
				kind,
				tile,
				if low then Scenery.Share.low else Scenery.Share.high,
				DECOR_SIZE,
				center,
				CubeSphere.center(tile, surface.tilesPerEdge),
				function(direction: Vector3): number
					return surface:groundRadius(direction)
				end,
				not low
			)
		end
		model.Parent = tiles
		return model
	end

	local function drawCliff(edge: PlanetSurface.Edge)
		local middle = (edge.a + edge.b) / 2
		local along = (edge.b - edge.a).Unit
		local radial = (middle - along * middle:Dot(along)).Unit
		local outward = along:Cross(radial).Unit
		local corners = surface:tileCorners(edge.tileId)
		if outward:Dot((corners[1] + corners[3]) / 2 - middle) > 0 then
			outward = -outward
		end
		local position = middle
			- radial * (PlanetCatalog.TileThickness + PlanetCatalog.CliffDepth / 2)
			- outward * (PlanetCatalog.CliffThickness / 2)
		cliffs[edge.key] = Shapes.block(
			walls,
			Vector3.new((edge.b - edge.a).Magnitude, PlanetCatalog.CliffDepth, PlanetCatalog.CliffThickness),
			CFrame.fromMatrix(center + position, along, radial, along:Cross(radial)),
			colors.Side
		)
	end

	for tile in surface.placed do
		drawTile(tile)
	end
	for _, edge in surface.borderEdges do
		drawCliff(edge)
	end

	local qualityChanged = GraphicsQuality.changed:Connect(function()
		if GraphicsQuality.low() == low then
			return
		end
		low = not low
		tiles:ClearAllChildren()
		for tile in surface.placed do
			drawTile(tile)
		end
	end)
	parent.Destroying:Connect(function()
		qualityChanged:Disconnect()
	end)

	-- Petit rebond quand une tuile apparaît.
	local function pop(model: Model, tile: number)
		local outward = CubeSphere.center(tile, surface.tilesPerEdge) * POP_HEIGHT
		local info = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		for _, piece in model:GetChildren() do
			if piece:IsA("BasePart") then
				local final = piece.CFrame
				piece.CFrame = final + outward
				TweenService:Create(piece, info, { CFrame = final }):Play()
			end
		end
	end

	return {
		addTile = function(_, tile: number)
			local added, newEdges, oldEdges = surface:addTile(tile)
			if not added then
				return false
			end
			pop(drawTile(tile), tile)
			for _, edge in oldEdges do
				local wall = cliffs[edge.key]
				if wall then
					wall:Destroy()
					cliffs[edge.key] = nil
				end
			end
			for _, edge in newEdges do
				drawCliff(edge)
			end
			return true
		end,
	}
end

return PlanetRenderer
