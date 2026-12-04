--!strict
-- Les pièces communes aux constructions du serveur (île et observatoire).

local Build = {}

function Build.part(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local created = Instance.new("Part")
	created.Anchored = true
	created.Size = size
	if shape then
		created.Shape = shape
	end
	created.CFrame = cframe
	created.Color = color
	created.Material = Enum.Material.SmoothPlastic
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

-- Disque horizontal dont le dessus est à la hauteur `top`.
function Build.disc(parent: Instance, center: Vector3, radius: number, thickness: number, top: number, color: Color3): Part
	return Build.part(
		parent,
		Vector3.new(thickness, radius * 2, radius * 2),
		CFrame.new(center.X, top - thickness / 2, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		Enum.PartType.Cylinder
	)
end

function Build.decoration(created: Part)
	created.CanCollide = false
	created.CanTouch = false
	created.CastShadow = false
end

-- Chantier 9 : un bloc que l'objet 3D `mesh` remplace chez les clients (cachés, ils gardent
-- leurs collisions et servent de secours si l'objet n'est pas chargé).
function Build.block(created: Part, mesh: string): Part
	created:SetAttribute("Block", mesh)
	return created
end

export type DressOptions = {
	folder: string?, -- la famille dans ReplicatedStorage (IslandMeshes si absent)
	scale: number?,
	neon: { string }?, -- les rôles lumineux
}

-- Chantier 9 : dit aux clients de poser l'objet 3D `mesh` dans `holder`, au repère `pivot`, avec
-- la couleur de chaque rôle (voir client/World/IslandMeshes), à la place de ses blocs `mesh`.
function Build.dress(holder: Instance, mesh: string, pivot: CFrame, colors: { [string]: Color3 }, options: DressOptions?)
	local dress = Instance.new("Configuration")
	dress.Name = "Dress"
	dress:SetAttribute("Mesh", mesh)
	dress:SetAttribute("Pivot", pivot)
	if options and options.folder then
		dress:SetAttribute("Folder", options.folder)
	end
	if options and options.scale then
		dress:SetAttribute("Scale", options.scale)
	end
	for role, color in colors do
		dress:SetAttribute(`Color_{role}`, color)
	end
	for _, role in (options and options.neon) or {} do
		dress:SetAttribute(`Neon_{role}`, true)
	end
	dress.Parent = holder
end

export type Opening = { direction: Vector3, width: number }

-- Barrière invisible autour d'un sol rond, pour ne pas tomber dans le vide. `opening` laisse un
-- passage de cette largeur dans cette direction (un pont).
function Build.barrier(parent: Instance, center: Vector3, radius: number, height: number, opening: Opening?)
	local segments = 40
	local start, span = 0, math.pi * 2
	if opening then
		local half = math.asin(opening.width / 2 / (radius - 1))
		start = math.atan2(opening.direction.X, opening.direction.Z) + half
		span -= half * 2
	end
	local step = span / segments
	local width = step * radius + 1
	for index = 1, segments do
		local angle = start + (index - (if opening then 0.5 else 0)) * step
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local position = center + direction * (radius - 1) + Vector3.yAxis * height / 2
		local wall = Build.part(
			parent,
			Vector3.new(width, height, 1),
			CFrame.lookAt(position, position + direction),
			Color3.new(1, 1, 1)
		)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CanQuery = false
	end
end

-- Portail rond de l'observatoire : anneau bleu nuit, voile étoilé. `base` est au sol, tourné
-- vers l'arrivée des joueurs. Le panneau et la petite planète sont ajoutés par chaque client.
function Build.ringPortal(parent: Instance, name: string, base: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	local night = Color3.fromRGB(42, 46, 100)
	local glow = Color3.fromRGB(150, 120, 245)
	local middle = base * CFrame.new(0, 6.2, 0)
	local radius = 6
	local segments = 28
	for index = 1, segments do
		local angle = index / segments * math.pi * 2
		local spot = middle * CFrame.Angles(0, 0, angle)
		local length = 2 * math.pi * radius / segments + 0.25
		local outer = Build.part(model, Vector3.new(length, 1.3, 1.6), spot * CFrame.new(0, radius, 0), night)
		Build.decoration(Build.block(outer, "ringPortal"))
		local inner = Build.part(model, Vector3.new(length * 0.86, 0.25, 1.75), spot * CFrame.new(0, radius - 0.72, 0), glow)
		inner.Material = Enum.Material.Neon
		Build.decoration(Build.block(inner, "ringPortal"))
	end
	Build.dress(model, "ringPortal", base, { Night = night, Glow = glow }, { neon = { "Glow" } })

	local veil = Build.part(
		model,
		Vector3.new(0.25, radius * 1.8, radius * 1.8),
		middle * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(34, 28, 92),
		Enum.PartType.Cylinder
	)
	veil.Name = "Veil"
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.35
	Build.decoration(veil)
	local random = Random.new(7)
	for _ = 1, 14 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(random:NextNumber()) * (radius - 1.4)
		local star = Build.part(
			model,
			Vector3.new(0.22, 0.22, 0.4),
			middle
				* CFrame.new(math.cos(angle) * distance, math.sin(angle) * distance, 0)
				* CFrame.Angles(0, 0, math.pi / 4),
			Color3.fromRGB(255, 245, 205)
		)
		star.Material = Enum.Material.Neon
		Build.decoration(star)
	end

	local orbit = Build.part(model, Vector3.one, base * CFrame.new(0, 15.2, 0), glow)
	orbit.Name = "Orbit"
	orbit.Transparency = 1
	Build.decoration(orbit)
	local sign = Build.part(model, Vector3.one, base * CFrame.new(0, 18, 0), glow)
	sign.Name = "Sign"
	sign.Transparency = 1
	Build.decoration(sign)
	model.Parent = parent
	return model
end

return Build
