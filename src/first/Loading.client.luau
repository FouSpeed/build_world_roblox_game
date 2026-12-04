--!strict
-- L'écran de chargement : ciel étoilé, petite planète qui se remplit, barre et astuces, tant
-- que la partie n'est pas prête. À la première visite sur un type d'appareil, il demande la
-- qualité. Il parle avec le client par des attributs du joueur : "ClientReady" et "AskQuality"
-- (posés par le client), "QualityChoice" (posé ici).

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MIN_SECONDS = 3 -- pas d'éclair d'écran quand tout est déjà là
local MAX_SECONDS = 45 -- ne jamais rester bloqué devant le jeu
local TIP_SECONDS = 4
local TIPS = 6
local EDGE = 6 -- carreaux par arête de la petite planète

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000

local function make(class: string, properties: { [string]: any }, parent: Instance): any
	local instance = Instance.new(class) :: any
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function round(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function label(properties: { [string]: any }, parent: Instance): TextLabel
	local created = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = rgb(255, 255, 255),
		TextScaled = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "",
	}, parent)
	for key, value in properties do
		(created :: any)[key] = value
	end
	return created
end

-- Le fond : dégradé de nuit et étoiles. Il prend les touches, pour que rien ne passe derrière.
local back = make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = rgb(255, 255, 255),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Modal = true,
}, gui)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(8, 12, 40), rgb(40, 28, 88)) }, back)

local random = Random.new(7)
for _ = 1, 90 do
	local size = random:NextInteger(2, 4)
	local star = make("Frame", {
		Position = UDim2.fromScale(random:NextNumber(), random:NextNumber()),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = random:NextNumber(0.1, 0.7),
		BorderSizePixel = 0,
	}, back)
	round(star, 2)
end

label({ Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromScale(0.8, 0.11), Text = "Build a Planet" }, back)

-- La petite planète : un cube arrondi en carreaux, dans une fenêtre 3D.
local window = make("ViewportFrame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromScale(0.55, 0.5),
	BackgroundTransparency = 1,
	Ambient = rgb(120, 120, 150),
	LightColor = rgb(255, 244, 220),
	LightDirection = Vector3.new(-1, -1, -1),
}, back)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, window)

local planet = Instance.new("Model")
local tiles: { { part: Part, color: Color3 } } = {}
local radius = 5
local faces = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
for _, normal in faces do
	local right = if math.abs(normal.Y) > 0.5 then Vector3.xAxis else normal:Cross(Vector3.yAxis)
	local up = right:Cross(normal)
	for i = 1, EDGE do
		for j = 1, EDGE do
			local u, v = (i - 0.5) / EDGE * 2 - 1, (j - 0.5) / EDGE * 2 - 1
			local direction = (normal + right * math.tan(u * math.pi / 4) + up * math.tan(v * math.pi / 4)).Unit
			local part = make("Part", {
				Anchored = true,
				Material = Enum.Material.SmoothPlastic,
				Size = Vector3.new(1.35, 1.35, 0.7),
				CFrame = CFrame.lookAt(direction * radius, direction * radius * 2),
				Color = rgb(70, 80, 130),
				Transparency = 0.6,
			}, planet)
			local shade = random:NextNumber()
			local color = if shade < 0.55
				then rgb(110, 200, 90)
				elseif shade < 0.8 then rgb(80, 170, 75)
				else rgb(80, 160, 235)
			table.insert(tiles, { part = part, color = color })
		end
	end
end
for index = #tiles, 2, -1 do
	local other = random:NextInteger(1, index)
	tiles[index], tiles[other] = tiles[other], tiles[index]
end
planet.Parent = window

local camera = make("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(0, 8, 24), Vector3.zero) }, window)
window.CurrentCamera = camera

local bar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.77),
	Size = UDim2.fromScale(0.5, 0.035),
	BackgroundColor3 = rgb(20, 18, 48),
	BorderSizePixel = 0,
}, back)
round(bar, 12)
local fill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = rgb(90, 210, 110),
	BorderSizePixel = 0,
}, bar)
round(fill, 12)

local percent = label({ Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromScale(0.3, 0.04) }, back)
local tip = label({
	Position = UDim2.fromScale(0.5, 0.91),
	Size = UDim2.fromScale(0.84, 0.07),
	TextColor3 = rgb(200, 205, 255),
}, back)
make("UITextSizeConstraint", { MaxTextSize = 24 }, tip)

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local Locale: any = nil
task.spawn(function()
	local module = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Locale") :: ModuleScript
	local loaded = (require :: any)(module)
	loaded.setLanguage(player.LocaleId)
	Locale = loaded
end)

local started = os.clock()
local shown = 0
local turn = 0
local lit = 0

local function target(): number
	if os.clock() - started >= MAX_SECONDS then
		return 1
	end
	if not game:IsLoaded() then
		return 0.35
	end
	if not player:GetAttribute("ClientReady") then
		return 0.7
	end
	-- Images et sons encore en route.
	return if ContentProvider.RequestQueueSize > 0 and os.clock() - started < 20 then 0.9 else 1
end

local connection = RunService.RenderStepped:Connect(function(dt: number)
	local goal = math.min(target(), (os.clock() - started) / MIN_SECONDS)
	shown = math.max(shown, math.min(goal, shown + dt * 0.6))
	fill.Size = UDim2.fromScale(shown, 1)
	percent.Text = `{math.floor(shown * 100)} %`
	turn += dt * 0.5
	planet:PivotTo(CFrame.Angles(0, turn, 0))
	-- Pivoter un modèle sans PrimaryPart tourne autour du centre de sa boîte : ici (0, 0, 0).
	while lit < math.floor(shown * #tiles) do
		lit += 1
		tiles[lit].part.Color = tiles[lit].color
		tiles[lit].part.Transparency = 0
	end
	if Locale then
		local index = math.floor((os.clock() - started) / TIP_SECONDS) % TIPS + 1
		tip.Text = Locale.text(`loading.tip{index}`)
	end
end)

while shown < 1 do
	task.wait(0.1)
end

-- Première visite sur ce type d'appareil : le joueur choisit, avec un conseil.
local device = player:GetAttribute("AskQuality")
if device and Locale then
	bar.Visible = false
	percent.Visible = false
	tip.Visible = false
	local advised = if device == "touch" then "low" else "high"
	label({
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.fromScale(0.8, 0.055),
		Text = Locale.text("loading.quality"),
	}, back)
	local chosen: string? = nil
	for index, level in { "low", "high" } do
		local button = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(if index == 1 then 0.34 else 0.66, 0.85),
			Size = UDim2.fromScale(0.28, 0.13),
			BackgroundColor3 = if level == advised then rgb(72, 190, 90) else rgb(90, 100, 160),
			Text = "",
		}, back)
		round(button, 18)
		label({
			Position = UDim2.fromScale(0.5, 0.36),
			Size = UDim2.fromScale(0.9, 0.46),
			Text = Locale.text(`quality.{level}`),
		}, button)
		label({
			Position = UDim2.fromScale(0.5, 0.76),
			Size = UDim2.fromScale(0.9, 0.28),
			Text = Locale.text(if level == advised then "loading.advised" else `loading.{level}`),
		}, button)
		button.Activated:Connect(function()
			chosen = level
		end)
	end
	label({
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.8, 0.035),
		TextColor3 = rgb(200, 205, 255),
		Text = Locale.text("loading.later"),
	}, back)
	while not chosen do
		task.wait(0.1)
	end
	player:SetAttribute("QualityChoice", chosen)
end

connection:Disconnect()
gui:Destroy()
