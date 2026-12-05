--!strict
-- Les ornements d'un arbre issu d'une graine : plus il est rare, plus il en a (ils s'ajoutent).
-- rare : fleurs au pied ; épique : cristaux ; légendaire : cercle de lumière et couronne ;
-- mythique : comètes en orbite ; céleste : halo et rayon de lumière. L'arbre unique a déjà sa
-- propre forme. "Crown", "Orbit" et "Ring" sont animés par Models.spinner.
-- Mesures en studs à l'échelle 1, autour d'un arbre de 9 de haut et 4 de rayon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local Loot = require(Shared.Game.Loot)

local Shapes = require(script.Parent.Shapes)

local TreeAura = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 205, 70)
local TURN = 2 * math.pi

local function neon(part: BasePart): BasePart
	part.Material = Enum.Material.Neon
	return part
end

local function group(parent: Model, name: string, pivot: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = pivot
	model.Parent = parent
	return model
end

-- Un cercle de petits segments lumineux autour de `center`.
local function circle(parent: Instance, center: CFrame, radius: number, pieces: number, thick: number, color: Color3)
	local length = TURN * radius / pieces * 1.05
	for index = 1, pieces do
		local spot = center * CFrame.Angles(0, index / pieces * TURN, 0) * CFrame.new(0, 0, -radius)
		neon(Shapes.block(parent, Vector3.new(length, thick, thick), spot, color))
	end
end

-- Repère au pied de l'arbre, à `radius` du tronc ; son axe X pointe vers l'extérieur.
local function around(base: CFrame, turn: number, radius: number, s: number): CFrame
	return base * CFrame.Angles(0, turn, 0) * CFrame.new(radius * s, 0, 0)
end

local function flowers(model: Model, base: CFrame, color: Color3, s: number)
	for index = 1, 7 do
		local foot = around(base, index / 7 * TURN, 2.4, s)
		local heart = foot:PointToWorldSpace(Vector3.new(0, 0.35, 0) * s)
		for petal = 1, 4 do
			local spot = foot * CFrame.Angles(0, petal / 4 * TURN, 0) * CFrame.new(0.34 * s, 0.3 * s, 0)
			Shapes.ball(model, 0.45 * s, spot.Position, color)
		end
		Shapes.ball(model, 0.4 * s, heart, WHITE)
	end
end

local function crystals(model: Model, base: CFrame, color: Color3, s: number)
	for index = 1, 4 do
		local foot = around(base, (index + 0.5) / 4 * TURN, 3, s)
		Shapes.crystal(model, foot * CFrame.Angles(0, 0, -0.3), 0.7 * s, 1.8 * s, color)
		Shapes.crystal(model, foot * CFrame.new(0, 0, 0.6 * s) * CFrame.Angles(0.45, 0, -0.2), 0.45 * s, 1.1 * s, color)
	end
end

-- Une couronne qui flotte au-dessus de la cime : un bandeau et cinq pointes.
local function crown(model: Model, base: CFrame, color: Color3, s: number)
	local center = base * CFrame.new(0, 10.1 * s, 0)
	local holder = group(model, "Crown", center)
	circle(holder, center, 1.15 * s, 10, 0.4 * s, GOLD)
	for index = 1, 5 do
		local foot = center * CFrame.Angles(0, index / 5 * TURN, 0) * CFrame.new(1.15 * s, 0, 0)
		local body, tip = Shapes.crystal(holder, foot * CFrame.Angles(0, 0, -0.25), 0.32 * s, 0.9 * s, GOLD)
		neon(body)
		tip.Color = color
		neon(tip)
	end
end

local function comets(model: Model, base: CFrame, color: Color3, s: number)
	local center = base * CFrame.new(0, 5.4 * s, 0)
	local holder = group(model, "Orbit", center)
	for index = 1, 3 do
		-- La tête, puis une traîne de boules de plus en plus petites.
		for tail, size in { 1.25, 0.85, 0.6, 0.4 } do
			local angle = index / 3 * TURN - (tail - 1) * 0.17
			local spot = center * CFrame.Angles(0, angle, 0) * CFrame.new(4.5 * s, (index - 2) * 1.1 * s, 0)
			neon(Shapes.ball(holder, size * s, spot.Position, if tail == 1 then color:Lerp(WHITE, 0.35) else color))
		end
	end
end

local function halo(model: Model, base: CFrame, color: Color3, s: number)
	local center = base * CFrame.new(0, 7 * s, 0) * CFrame.Angles(0.28, 0, 0.16)
	local holder = group(model, "Ring", center)
	circle(holder, center, 5 * s, 22, 0.24 * s, color)
	for index = 1, 4 do
		local spot = center * CFrame.Angles(0, index / 4 * TURN, 0) * CFrame.new(0, 0, -5 * s)
		local star = spot * CFrame.Angles(0, math.pi / 4, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
		neon(Shapes.block(holder, Vector3.one * (0.8 * s), star, WHITE))
	end
	-- Le rayon monte en s'affinant et en s'effaçant, pour lire une lumière et pas un poteau.
	local y = 10.8
	for _, part in { { width = 0.8, height = 3, fade = 0.55 }, { width = 0.55, height = 3.5, fade = 0.72 }, { width = 0.3, height = 4, fade = 0.87 } } do
		local beam = Shapes.pillar(model, part.width * s, part.height * s, base * CFrame.new(0, y * s, 0), color)
		neon(beam).Transparency = part.fade
		y += part.height
	end
end

-- Où poser le panneau de l'arbre : au-dessus de la couronne quand il y en a une.
function TreeAura.signHeight(kind: string): number
	return if kind ~= "unique" and kind ~= "basic" and Loot.rank(kind) >= 4 then 12.4 else 10.4
end

-- Ajoute à `model` les ornements de la rareté `kind` ; rien pour un arbre ordinaire ou unique.
function TreeAura.add(model: Model, base: CFrame, kind: string, s: number)
	if kind == "basic" or kind == "unique" then
		return
	end
	local rank = Loot.rank(kind)
	local color = LootConfig.RarityColors[kind]
	if rank >= 2 then
		flowers(model, base, color, s)
	end
	if rank >= 3 then
		crystals(model, base, color, s)
	end
	if rank >= 4 then
		circle(model, base * CFrame.new(0, 0.2 * s, 0), 3.6 * s, 20, 0.22 * s, GOLD)
		crown(model, base, color, s)
	end
	if rank >= 5 then
		comets(model, base, color, s)
	end
	if rank >= 6 then
		halo(model, base, color, s)
	end
end

return TreeAura
