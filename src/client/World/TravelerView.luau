--!strict
-- Le voyageur du ciel qui passe, côté joueur : son modèle, son vol (TravelerFlight), l'appui
-- dessus et son départ. Les formes viennent de Blender (ReplicatedStorage.TravelerMeshes, voir
-- MeshLoader) : tant qu'elles ne sont pas là, rien ne passe.

local TweenService = game:GetService("TweenService")

local MeshKit = require(script.Parent.MeshKit)
local ShootingStar = require(script.Parent.ShootingStar)
local TravelerFlight = require(script.Parent.TravelerFlight)

local ESCAPE = 0.7 -- secondes pour filer après un appui
local MIN_TAP = 55 -- pixels : la plus petite cible

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Les mêmes couleurs que make_travelers.py.
local LOOKS: { [string]: { color: Color3, material: Enum.Material, shine: number? } } = {
	Hull = { color = rgb(142, 150, 162), material = Enum.Material.Metal },
	Plate = { color = rgb(184, 190, 200), material = Enum.Material.Metal },
	Dark = { color = rgb(54, 60, 74), material = Enum.Material.Metal },
	Accent = { color = rgb(188, 66, 52), material = Enum.Material.SmoothPlastic },
	Glass = { color = rgb(56, 120, 170), material = Enum.Material.SmoothPlastic, shine = 0.3 },
	Glow = { color = rgb(120, 225, 255), material = Enum.Material.Neon },
	RedLight = { color = rgb(255, 70, 60), material = Enum.Material.SmoothPlastic },
	GreenLight = { color = rgb(80, 255, 130), material = Enum.Material.SmoothPlastic },
	Gold = { color = rgb(204, 160, 66), material = Enum.Material.Metal },
	Panel = { color = rgb(34, 66, 130), material = Enum.Material.SmoothPlastic, shine = 0.2 },
	Rock = { color = rgb(128, 112, 100), material = Enum.Material.Slate },
	RockDark = { color = rgb(84, 72, 68), material = Enum.Material.Slate },
}

export type TravelerView = {
	-- Un voyageur part : `view` est la caméra, `feet` et `up` ceux du joueur à cet instant.
	spawn: (
		self: TravelerView,
		id: number,
		kind: string,
		mirrored: boolean,
		view: CFrame,
		feet: Vector3,
		up: Vector3
	) -> boolean,
	-- Le voyageur touché par un appui à cet endroit de l'écran ; nil si aucun.
	pick: (self: TravelerView, screen: Vector2) -> number?,
	caught: (self: TravelerView, id: number) -> (), -- bonus reçu : il file
	clear: (self: TravelerView) -> (),
	update: (self: TravelerView, dt: number) -> (),
}

type Flying = {
	id: number,
	kind: string,
	model: Model,
	root: BasePart,
	rig: TravelerFlight.Rig,
	path: TravelerFlight.Path,
	age: number,
	leaving: boolean,
}

local TravelerView = {}

local function build(parent: Instance, kind: string): (Model?, BasePart?)
	local template = MeshKit.template("TravelerMeshes", kind)
	if not template then
		return nil, nil
	end
	local model = Instance.new("Model")
	model.Name = "Traveler"
	local root = ShootingStar.ghost(model, Vector3.one)
	root.CFrame = CFrame.identity
	model.PrimaryPart = root
	MeshKit.copy(template, model, CFrame.identity, function(role)
		local look = LOOKS[role] or LOOKS.Hull
		return { color = look.color }
	end, function(part, role)
		local look = LOOKS[role] or LOOKS.Hull
		part.Material = look.material
		part.Reflectance = look.shine or 0
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
	end, TravelerFlight.SCALE[kind])
	model.Parent = parent
	return model, root
end

function TravelerView.new(parent: Instance): TravelerView
	local flying: Flying? = nil

	local function clear()
		if flying then
			flying.model:Destroy()
			flying = nil
		end
	end

	return {
		spawn = function(_, id, kind, mirrored, view, feet, up): boolean
			clear()
			local model, root = build(parent, kind)
			if not model or not root then
				return false
			end
			local rig = TravelerFlight.rig(model, kind, TravelerFlight.SCALE[kind])
			local path = TravelerFlight.path(view, feet, up, mirrored)
			rig:update(TravelerFlight.pose(path, 0), 0)
			flying = {
				id = id,
				kind = kind,
				model = model,
				root = root,
				rig = rig,
				path = path,
				age = 0,
				leaving = false,
			}
			return true
		end,

		pick = function(_, screen: Vector2): number?
			local current = flying
			local camera = workspace.CurrentCamera
			if not current or current.leaving or not camera then
				return nil
			end
			local at, visible = camera:WorldToScreenPoint(current.root.Position)
			if not visible or at.Z <= 0 then
				return nil
			end
			-- La taille de l'engin à l'écran, avec une marge pour le doigt.
			local pixels = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView) / 2)
			local half = TravelerFlight.REACH[current.kind] * TravelerFlight.SCALE[current.kind]
			local radius = math.max(MIN_TAP, 0.75 * half / at.Z * pixels)
			return if (Vector2.new(at.X, at.Y) - screen).Magnitude <= radius then current.id else nil
		end,

		caught = function(_, id: number)
			local current = flying
			if not current or current.id ~= id then
				return
			end
			current.leaving = true
			-- Un éclair à l'endroit touché.
			local flash = ShootingStar.ghost(parent, Vector3.one * 4)
			flash.Shape = Enum.PartType.Ball
			flash.Material = Enum.Material.Neon
			flash.Color = Color3.fromRGB(255, 235, 150)
			flash.Transparency = 0.2
			flash.Position = current.root.Position
			local grow = TweenService:Create(flash, TweenInfo.new(0.45), { Size = Vector3.one * 26, Transparency = 1 })
			grow.Completed:Once(function()
				flash:Destroy()
			end)
			grow:Play()
			task.delay(ESCAPE, function()
				if flying == current then
					clear()
				end
			end)
		end,

		clear = function(_)
			clear()
		end,

		update = function(_, dt: number)
			local current = flying
			if not current then
				return
			end
			-- Après un appui, il file : le reste du trajet en un éclair.
			local rate = if current.leaving then 6 else 1
			current.age += dt * rate
			local t = current.age / TravelerFlight.DURATION
			if t >= 1 then
				clear()
				return
			end
			current.rig:update(TravelerFlight.pose(current.path, t), t)
		end,
	}
end

return TravelerView
