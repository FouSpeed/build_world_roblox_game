--!strict
-- Le ciel de tous les jours : une nuit bleue et sa voie lactée (nos images, voir
-- assets/sky/make_sky.py) qui tournent très lentement, des étoiles qui scintillent et de rares
-- étoiles filantes.
-- Tout est local. Ce décor est posé autour de la caméra : on ne s'en approche jamais.

local Lighting = game:GetService("Lighting")

local ShootingStar = require(script.Parent.ShootingStar)

local FACES = {
	SkyboxRt = "rbxasset://zz_sky/face_rt.png",
	SkyboxLf = "rbxasset://zz_sky/face_lf.png",
	SkyboxUp = "rbxasset://zz_sky/face_up.png",
	SkyboxDn = "rbxasset://zz_sky/face_dn.png",
	SkyboxFt = "rbxasset://zz_sky/face_ft.png",
	SkyboxBk = "rbxasset://zz_sky/face_bk.png",
}
local SPARKLE = "rbxasset://zz_sky/sparkle.png" -- une étoile à quatre branches

local TURN = 0.2 -- degrés par seconde : un tour du ciel en une demi-heure
local FAR = 1500 -- distance des étoiles, derrière tout le reste du monde
local TWINKLES, TWINKLES_LOW = 70, 25

local STAR_MIN, STAR_MAX = 10, 20 -- secondes entre deux étoiles filantes
local STAR_COLOR = Color3.fromRGB(225, 240, 255)

export type NightSky = {
	setCalm: (self: NightSky, calm: boolean) -> (), -- pas d'étoiles filantes d'ici pendant les comètes
	setLow: (self: NightSky, low: boolean) -> (), -- qualité basse : moins d'étoiles, fond immobile
	update: (self: NightSky, dt: number) -> (),
}

type Twinkle = { point: Attachment, gui: BillboardGui, image: ImageLabel, phase: number, speed: number }

local NightSky = {}

local function studs(width: number, distance: number): number
	return 2 * distance * math.tan(math.rad(width) / 2)
end

local function direction(azimuth: number, elevation: number): Vector3
	local a, e = math.rad(azimuth), math.rad(elevation)
	return Vector3.new(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))
end

local function makeSky(): Sky
	local sky = Instance.new("Sky")
	sky.Name = "NightSky"
	local faces = sky :: any
	for property, image in FACES do
		faces[property] = image
	end
	sky.StarCount = 0
	sky.CelestialBodiesShown = false
	sky.SunAngularSize, sky.MoonAngularSize = 0, 0
	sky.Parent = Lighting
	return sky
end

function NightSky.new(parent: Instance): NightSky
	local random = Random.new()
	local box = makeSky()
	local folder = Instance.new("Folder")
	folder.Name = "NightSky"
	folder.Parent = parent
	-- Une seule pièce suit la caméra, et tout ce qui est accroché à elle avec.
	local anchor = ShootingStar.ghost(folder, Vector3.one)

	local clock = 0
	local calm, low = false, false
	local nextStar = STAR_MIN

	-- Réparties sur tout le ciel, toujours aux mêmes places (suite de Fibonacci).
	local twinkles: { Twinkle } = {}
	local spread = Random.new(5)
	for index = 1, TWINKLES do
		local point = Instance.new("Attachment")
		local elevation = math.deg(math.asin(spread:NextNumber(-0.85, 0.7)))
		point.Position = direction(index * 137.5, elevation) * FAR
		point.Parent = anchor
		local gui = Instance.new("BillboardGui")
		local size = studs(spread:NextNumber(0.9, 2.2), FAR)
		gui.Size = UDim2.fromScale(size, size)
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = SPARKLE
		image.Parent = gui
		gui.Parent = point
		table.insert(twinkles, {
			point = point,
			gui = gui,
			image = image,
			phase = spread:NextNumber(0, 6.3),
			speed = spread:NextNumber(0.8, 2.4),
		})
	end

	-- Un point de la vue : x vers la droite, y vers le haut (0 : au milieu de l'écran).
	local function inView(camera: Camera, x: number, y: number): Vector3
		return camera.CFrame:VectorToWorldSpace(Vector3.new(x, y, -1)).Unit
	end

	local night: NightSky
	night = {
		setCalm = function(_, value: boolean)
			calm = value
		end,

		setLow = function(_, value: boolean)
			low = value
			for index, twinkle in twinkles do
				twinkle.gui.Enabled = not low or index <= TWINKLES_LOW
			end
		end,

		update = function(_, dt: number)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			clock += dt
			anchor.CFrame = CFrame.new(camera.CFrame.Position)
			if not low then
				box.SkyboxOrientation = Vector3.new(0, (clock * TURN) % 360, 0)
			end

			for index, twinkle in twinkles do
				if low and index > TWINKLES_LOW then
					break
				end
				local shine = 0.5 + 0.5 * math.sin(clock * twinkle.speed + twinkle.phase)
				twinkle.image.ImageTransparency = 0.92 - 0.87 * shine * shine
			end

			if clock >= nextStar then
				nextStar = clock + random:NextNumber(STAR_MIN, STAR_MAX)
				if not calm then
					local side = if random:NextNumber() < 0.5 then -1 else 1
					local x, y = random:NextNumber(-0.9, 0.9), random:NextNumber(0.35, 0.65)
					local eye = camera.CFrame.Position
					local start = eye + inView(camera, x, y) * 340
					local goal = eye + inView(camera, x + side * 0.45, y - 0.2) * 340
					ShootingStar.fly(folder, start, goal, STAR_COLOR)
				end
			end
		end,
	}
	return night
end

return NightSky
