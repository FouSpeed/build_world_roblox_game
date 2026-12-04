--!strict
-- Une étoile filante, et les pièces invisibles qui servent d'appui aux décors du ciel.

local TweenService = game:GetService("TweenService")

local DURATION = 0.9

local ShootingStar = {}

-- Une pièce de décor : invisible, sans collision ni ombre.
function ShootingStar.ghost(parent: Instance, size: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

-- Une boule lumineuse et sa traînée vont de `start` à `goal`, puis disparaissent.
function ShootingStar.fly(into: Instance, start: Vector3, goal: Vector3, color: Color3)
	local head = ShootingStar.ghost(into, Vector3.one * 4.5)
	head.Shape = Enum.PartType.Ball
	head.Material = Enum.Material.Neon
	head.Color = color
	head.Transparency = 0
	head.Position = start
	local high, low = Instance.new("Attachment"), Instance.new("Attachment")
	high.Position, low.Position = Vector3.new(0, 2.2, 0), Vector3.new(0, -2.2, 0)
	high.Parent, low.Parent = head, head
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = high, low
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Lifetime = 0.6
	trail.LightEmission, trail.LightInfluence = 1, 0
	trail.FaceCamera = true
	trail.Parent = head

	local fly = TweenService:Create(head, TweenInfo.new(DURATION, Enum.EasingStyle.Linear), { Position = goal })
	fly.Completed:Once(function()
		head:Destroy()
	end)
	fly:Play()
end

return ShootingStar
