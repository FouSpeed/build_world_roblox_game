--!strict
-- Les plateformes de l'observatoire, une par emplacement : disque bleu nuit et violet aux
-- bords lumineux, grand télescope et portail de retour. Les planètes dans le ciel sont
-- dessinées par le client de chaque joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared.Config.WorldConfig)

local Build = require(script.Parent.Build)

local observatory = WorldConfig.Observatory

local NIGHT = Color3.fromRGB(42, 46, 100)
local DEEP = Color3.fromRGB(28, 30, 68)
local PURPLE = Color3.fromRGB(128, 86, 205)
local GLOW = Color3.fromRGB(170, 135, 255)
local GOLD = Color3.fromRGB(255, 215, 80)
local LENS = Color3.fromRGB(110, 200, 255)

local function buildFloor(parent: Instance, center: Vector3)
	local radius = observatory.Radius
	local top = center.Y
	Build.disc(parent, center, radius, 2, top, NIGHT).Name = "Ground"
	Build.decoration(Build.disc(parent, center, radius - 3, 3, top - 2, PURPLE))
	Build.decoration(Build.disc(parent, center, radius * 0.6, 4, top - 5, DEEP))
	Build.decoration(Build.disc(parent, center, radius * 0.25, 5, top - 9, PURPLE))
	Build.decoration(Build.disc(parent, center + observatory.Arrival, 6, 0.2, top + 0.08, PURPLE))
	Build.barrier(parent, center, radius, observatory.WallHeight)

	-- Bord lumineux
	local segments = 48
	local length = 2 * math.pi * radius / segments + 0.2
	for index = 1, segments do
		local angle = index / segments * math.pi * 2
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local position = center + direction * (radius - 0.5) + Vector3.yAxis * 0.2
		local edge = Build.part(parent, Vector3.new(length, 0.5, 0.7), CFrame.lookAt(position, position + direction), GLOW)
		edge.Material = Enum.Material.Neon
		Build.decoration(edge)
	end

	-- Étoiles dorées incrustées dans le sol
	local random = Random.new(21)
	for _ = 1, 22 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(8, radius - 3)
		local size = random:NextNumber(0.5, 1.1)
		local star = Build.part(
			parent,
			Vector3.new(size, 0.1, size),
			CFrame.new(center + Vector3.new(math.sin(angle) * distance, 0.06, math.cos(angle) * distance))
				* CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
			GOLD
		)
		star.Material = Enum.Material.Neon
		Build.decoration(star)
	end
end

-- Cylindre dont l'axe va de `from` à `to`.
local function rod(parent: Instance, from: Vector3, to: Vector3, diameter: number, color: Color3): Part
	local length = (to - from).Magnitude
	local created = Build.part(
		parent,
		Vector3.new(length, diameter, diameter),
		CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0),
		color,
		Enum.PartType.Cylinder
	)
	return created
end

-- Grand télescope sur trépied, pointé vers les planètes.
local function buildTelescope(parent: Instance, center: Vector3)
	local model = Instance.new("Model")
	model.Name = "Telescope"
	model.Parent = parent
	local foot = center + observatory.Telescope
	local head = foot + Vector3.yAxis * 6
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2
		rod(model, foot + Vector3.new(math.sin(angle) * 3.5, 0, math.cos(angle) * 3.5), head, 0.8, PURPLE)
	end
	Build.decoration(Build.part(model, Vector3.one * 2.4, CFrame.new(head), GOLD, Enum.PartType.Ball))

	local aim = Vector3.new(-0.45, 0.55, -0.7).Unit
	local back, front = head - aim * 4.5, head + aim * 8
	rod(model, back, front, 3, NIGHT)
	rod(model, front - aim * 1.2, front + aim * 0.8, 4, PURPLE)
	rod(model, back - aim * 2.5, back, 1.4, DEEP)
	for _, along in { -2, 3.5 } do
		rod(model, head + aim * along, head + aim * (along + 0.6), 3.4, GOLD)
	end
	local lens = rod(model, front + aim * 0.7, front + aim * 0.9, 3.2, LENS)
	lens.Material = Enum.Material.Neon
end

local ObservatoryBuilder = {}

function ObservatoryBuilder.build()
	local folder = Instance.new("Folder")
	folder.Name = "Observatories"
	for slot = 1, WorldConfig.SlotCount do
		local model = Instance.new("Model")
		model.Name = `Observatory{slot}`
		local center = WorldConfig.observatoryCenter(slot)
		buildFloor(model, center)
		buildTelescope(model, center)
		Build.ringPortal(model, "ReturnPortal", WorldConfig.returnPortalCFrame(slot))
		model.Parent = folder
	end
	folder.Parent = workspace
end

return ObservatoryBuilder
