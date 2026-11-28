--!strict
-- Fabrique les pièces décoratives du client. Elles n'ont aucune collision : sur les
-- planètes, le déplacement est calculé par PlanetMotor.

local Shapes = {}

local function decorate(part: BasePart, color: Color3, parent: Instance)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

function Shapes.block(parent: Instance, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	decorate(part, color, parent)
	return part
end

function Shapes.ball(parent: Instance, diameter: number, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * diameter
	part.Position = position
	decorate(part, color, parent)
	return part
end

-- Cylindre debout sur `base` (le "haut" de `base` est l'axe du cylindre).
function Shapes.pillar(parent: Instance, diameter: number, height: number, base: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, diameter, diameter)
	part.CFrame = base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	decorate(part, color, parent)
	return part
end

-- Un triangle plat est formé de deux cales dos à dos.
-- Les points sont relatifs au centre de la planète, `origin`.
function Shapes.triangle(
	parent: Instance,
	origin: Vector3,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	thickness: number,
	color: Color3
)
	-- Décale vers l'intérieur pour que la face du dessus passe exactement par les trois points.
	local normal = (b - a):Cross(c - a).Unit
	if normal:Dot(a + b + c) < 0 then
		normal = -normal
	end
	local offset = normal * (-thickness / 2)
	a, b, c = a + offset, b + offset, c + offset

	-- Place le côté le plus long entre b et c.
	local ab, ac, bc = b - a, c - a, c - b
	local abSquared, acSquared, bcSquared = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abSquared > acSquared and abSquared > bcSquared then
		c, a = a, c
	elseif acSquared > bcSquared and acSquared > abSquared then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b

	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))

	local first = Instance.new("WedgePart")
	first.Size = Vector3.new(thickness, height, math.abs(ab:Dot(back)))
	first.CFrame = CFrame.fromMatrix(origin + (a + b) / 2, right, up, back)
	decorate(first, color, parent)

	local second = Instance.new("WedgePart")
	second.Size = Vector3.new(thickness, height, math.abs(ac:Dot(back)))
	second.CFrame = CFrame.fromMatrix(origin + (a + c) / 2, -right, up, -back)
	decorate(second, color, parent)
end

-- Petit panneau de texte qui fait toujours face à la caméra.
function Shapes.sign(adornee: BasePart, text: string, studsWidth: number, maxDistance: number): TextLabel
	local board = Instance.new("BillboardGui")
	board.Name = "Sign"
	board.Size = UDim2.fromScale(studsWidth, studsWidth * 0.26)
	board.MaxDistance = maxDistance
	board.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(35, 30, 55)
	stroke.Parent = label
	label.Parent = board

	board.Adornee = adornee
	board.Parent = adornee
	return label
end

return Shapes
