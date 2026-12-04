--!strict
-- L'écran d'ouverture des œufs, au premier plan sur le jeu grisé : l'œuf se balance, se fissure
-- et se casse (EggBreak), puis l'animal apparaît à sa place, en 3D, avec son nom et sa rareté.
-- Plusieurs œufs : côte à côte. Un clic ferme ; en automatique, le suivant s'enchaîne.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.Locale)

local Audio = require(script.Parent.Parent.Audio)
local AnimalModels = require(script.Parent.Parent.World.AnimalModels)
local Shapes = require(script.Parent.Parent.World.Shapes)
local Card = require(script.Parent.Card)
local EggBreak = require(script.Parent.EggBreak)
local Kit = require(script.Parent.Kit)

export type Animal = { species: string, name: string, color: Color3, body: string }

export type Opening = {
	title: string,
	animals: { Animal },
	shell: Color3, -- couleurs de l'œuf
	accent: Color3,
	color: Color3, -- la meilleure rareté, pour les rayons
	reveal: () -> boolean, -- sons de la casse ; vrai si la trouvaille brille
	auto: { running: () -> boolean, stop: () -> (), next: () -> () },
}

export type EggScreen = {
	play: (self: EggScreen, opening: Opening) -> (),
	-- Vrai tant que l'œuf n'est pas cassé : pas d'autre ouverture.
	busy: (self: EggScreen) -> boolean,
	-- Vrai tant que l'écran couvre le jeu.
	shown: (self: EggScreen) -> boolean,
	close: (self: EggScreen) -> (),
}

local COLUMN, GAP = 200, 12
local AUTO_HOLD = 1.8 -- temps pour voir l'animal avant l'œuf suivant
local SHOW_SECONDS = 5 -- fermeture seule ; plus long à plusieurs
local TURN_SPEED = 0.9 -- l'animal tourne (radians par seconde)

local EggScreen = {}

local function viewport(parent: Instance, size: UDim2, position: UDim2): (ViewportFrame, Camera)
	local frame = Instance.new("ViewportFrame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = position
	frame.Size = size
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(170, 170, 190)
	frame.LightDirection = Vector3.new(-0.5, -1, -0.7)
	frame.ZIndex = 2
	frame.Parent = parent
	local lens = Instance.new("Camera")
	lens.FieldOfView = 30
	lens.Parent = frame
	frame.CurrentCamera = lens
	return frame, lens
end

-- La même forme que l'œuf de l'île (IslandBuilder), à l'origine.
local function buildEgg(parent: Instance, shell: Color3, accent: Color3): (Model, BasePart)
	local model = Instance.new("Model")
	local egg = Shapes.block(model, Vector3.new(3.4, 4.4, 3.4), CFrame.identity, shell)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = egg
	for spot = 1, 4 do
		local angle = spot * math.pi / 2 + math.pi / 4
		local position = Vector3.new(math.cos(angle) * 1.5, (spot % 2) * 0.8 - 0.4, math.sin(angle) * 1.5)
		Shapes.ball(model, 0.9, position, accent).Name = "EggSpot"
	end
	model.Parent = parent
	return model, egg
end

function EggScreen.new(): EggScreen
	local gui = Kit.screen("EggScreen", 8)
	gui.IgnoreGuiInset = true
	local root = Kit.root(gui)

	-- Le gris sur tout le jeu ; il arrête aussi les clics, et le sien ferme l'écran.
	local dim = Instance.new("TextButton")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(10, 8, 20)
	dim.BackgroundTransparency = 0.35
	dim.BorderSizePixel = 0
	dim.AutoButtonColor = false
	dim.Selectable = false
	dim.Text = ""
	dim.ZIndex = 0
	dim.Visible = false
	dim.Parent = gui
	root.ZIndex = 1
	root.Visible = false

	local rays = Instance.new("Frame")
	rays.BackgroundTransparency = 1
	rays.Size = UDim2.fromScale(1, 1)
	rays.ZIndex = 0
	rays.Parent = root
	local shine = Card.rays(rays)

	local title = Kit.label(root, UDim2.new(1, -24, 0, 48), UDim2.new(0, 12, 0.5, -250), 40)
	local stage = Instance.new("Frame")
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 2
	stage.Parent = root
	local hint = Kit.label(root, UDim2.new(1, -24, 0, 30), UDim2.new(0, 12, 0.5, 215), 22)

	local token = 0
	local breaking = false
	local current: Opening? = nil
	local turning: RBXScriptConnection? = nil

	local function clear()
		token += 1
		breaking = false
		if turning then
			turning:Disconnect()
			turning = nil
		end
		shine(nil)
		stage:ClearAllChildren()
	end

	local function close()
		clear()
		current = nil
		dim.Visible = false
		root.Visible = false
	end

	local stop: TextButton
	stop = Kit.button(root, UDim2.fromOffset(180, 56), UDim2.new(0.5, -90, 0.5, 250), Kit.Colors.Grey, function()
		if current then
			current.auto.stop()
		end
		stop.Visible = false
		if not breaking then
			close()
		end
	end)
	stop.Text = Locale.text("button.stopExtra")
	stop.ZIndex = 3

	dim.Activated:Connect(function()
		if current and not breaking and not current.auto.running() then
			close()
		end
	end)

	local function play(_, opening: Opening)
		clear()
		current = opening
		breaking = true
		local mine = token
		dim.Visible = true
		root.Visible = true
		title.Text = opening.title
		hint.Text = ""
		stop.Visible = opening.auto.running()

		local count = #opening.animals
		local single = count == 1
		local width = if single then 460 else COLUMN
		local height = if single then 320 else 240
		stage.Size = UDim2.fromOffset(count * width + (count - 1) * GAP, height + 120)

		local views = {}
		local eggs = {}
		for index, animal in opening.animals do
			local middle = (index - 1) * (width + GAP) + width / 2
			local view, lens = viewport(stage, UDim2.fromOffset(width, height), UDim2.fromOffset(middle, 0))
			lens.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, if single then 16 else 18), Vector3.zero)
			local model, egg = buildEgg(view, opening.shell, opening.accent)
			views[index] = { view = view, lens = lens, animal = animal, middle = middle }
			eggs[index] = { model = model, egg = egg }
		end

		local turned: { { model: Model, center: Vector3 } } = {}

		-- La casse : un éclat à la couleur de la rareté, puis l'animal grandit à la place de l'œuf.
		local function show(index: number)
			local entry = views[index]
			local animal = entry.animal

			local flash = Instance.new("Frame")
			flash.AnchorPoint = Vector2.new(0.5, 0.5)
			flash.Position = UDim2.fromOffset(entry.middle, height / 2)
			flash.Size = UDim2.fromOffset(40, 40)
			flash.BackgroundColor3 = animal.color
			flash.BorderSizePixel = 0
			flash.Parent = stage
			Kit.corner(flash, 999)
			local grow = TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(width, width),
				BackgroundTransparency = 1,
			})
			grow:Play()
			grow.Completed:Once(function()
				flash:Destroy()
			end)

			-- Une deuxième vue, dessous les morceaux de coquille qui volent encore.
			local view, lens = viewport(stage, UDim2.fromOffset(width, height), UDim2.fromOffset(entry.middle, 0))
			view.ZIndex = 1
			view.AnchorPoint = Vector2.new(0.5, 0.5)
			view.Position = UDim2.fromOffset(entry.middle, height / 2)
			local model = AnimalModels.build(animal.species, 0)
			model.Parent = view
			local box, size = model:GetBoundingBox()
			local distance = size.Magnitude / 2 / math.tan(math.rad(lens.FieldOfView / 2))
			lens.CFrame = CFrame.lookAt(Vector3.new(0, distance * 0.25, -distance), Vector3.zero)
			model:PivotTo(model:GetPivot() - box.Position)
			table.insert(turned, { model = model, center = Vector3.zero })
			local scale = Instance.new("UIScale")
			scale.Scale = 0.2
			scale.Parent = view
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()

			local name = Kit.label(stage, UDim2.fromOffset(width, 36), UDim2.fromOffset(entry.middle - width / 2, height), if single then 34 else 22)
			name.Text = animal.name
			name.TextColor3 = animal.color
			local body = Kit.label(stage, UDim2.fromOffset(width, 80), UDim2.fromOffset(entry.middle - width / 2, height + 40), if single then 22 else 16)
			body.Text = animal.body
			body.TextYAlignment = Enum.TextYAlignment.Top
		end

		local function revealed()
			breaking = false
			if opening.reveal() then
				shine(opening.color)
			end
			-- Chaque animal tourne sur lui-même, d'abord de face.
			turning = RunService.RenderStepped:Connect(function(dt)
				local step = dt * TURN_SPEED
				for _, each in turned do
					each.model:PivotTo(CFrame.Angles(0, step, 0) * each.model:GetPivot())
				end
			end)
			if opening.auto.running() then
				task.delay(AUTO_HOLD, function()
					if mine ~= token then
						return
					end
					if opening.auto.running() then
						opening.auto.next()
						-- Pas de réponse (achat refusé) : l'écran ne reste pas bloqué.
						task.delay(3, function()
							if mine == token then
								opening.auto.stop()
								close()
							end
						end)
					else
						close()
					end
				end)
			else
				stop.Visible = false
				hint.Text = Locale.text("reveal.continue")
				task.delay(SHOW_SECONDS + (if single then 0 else 3), function()
					if mine == token then
						close()
					end
				end)
			end
		end

		for index, entry in eggs do
			task.spawn(function()
				EggBreak.play(entry.model, entry.egg, CFrame.identity, function(key, speed)
					if mine == token then
						Audio.play(key, speed)
					end
				end, function()
					if mine ~= token then
						return
					end
					show(index)
					if index == count then
						revealed()
					end
				end)
				if mine == token then
					views[index].view:Destroy() -- l'œuf et ses morceaux
				end
			end)
		end
	end

	return {
		play = play,
		busy = function(_): boolean
			return breaking
		end,
		shown = function(_): boolean
			return current ~= nil
		end,
		close = function(_)
			if current then
				close()
			end
		end,
	}
end

return EggScreen
