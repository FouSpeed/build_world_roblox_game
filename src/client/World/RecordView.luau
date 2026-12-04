--!strict
-- La petite île des records, au bout du pont (chantier 4) : sur chaque statue, la créature record de la
-- semaine, à sa taille (deux fois plus grande que sur les planètes), qui tourne doucement, et
-- dessus le nom de la sorte, du joueur et la longueur. Le serveur publie les records dans
-- l'attribut « Records » (voir SizeRecords).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)
local Locale = require(Shared.Locale)
local WorldConfig = require(Shared.Config.WorldConfig)

local CreatureModels = require(script.Parent.CreatureModels)
local Shapes = require(script.Parent.Shapes)

local DISPLAY = 2 -- les statues montrent les créatures deux fois plus grandes
local TURN_SPEED = 0.6 -- tours par seconde, en radians
local NAME_COLOR = Color3.fromRGB(255, 255, 255)
local RECORD_COLOR = Color3.fromRGB(255, 215, 80)
local MINE_COLOR = Color3.fromRGB(120, 255, 140)

local RecordView = {}

type Statue = { top: BasePart, built: CreatureModels.Built?, shown: string? }

function RecordView.start()
	local island = workspace:WaitForChild("Island")
	local model = island:WaitForChild("Records")
	local folder = Instance.new("Folder")
	folder.Name = "RecordCreatures"
	folder.Parent = workspace

	-- Le titre sur l'arche du pont, lisible depuis le centre de l'île principale.
	local arch = model:WaitForChild("ArchSign") :: BasePart
	local archTitle = Shapes.sign(arch, Locale.text("records.title"), 12, 150)
	archTitle.TextColor3 = RECORD_COLOR

	-- Le panneau du milieu.
	local sign = model:WaitForChild("Sign") :: BasePart
	local title = Shapes.sign(sign, Locale.text("records.title"), 12, 120)
	title.TextColor3 = RECORD_COLOR
	local subtitle = Shapes.sign(sign, Locale.text("records.subtitle"), 10, 120)
	local subtitleBoard = subtitle.Parent :: BillboardGui
	subtitleBoard.StudsOffset = Vector3.new(0, -2.2, 0)

	local statues: { [string]: Statue } = {}
	local labels: { [string]: { name: TextLabel, record: TextLabel } } = {}
	for _, species in CreatureConfig.All do
		local statue = model:WaitForChild(species)
		local top = statue:WaitForChild("Top") :: BasePart
		statues[species] = { top = top }
		-- Vus du pont, les noms du fond sont posés plus haut pour passer au-dessus des premiers.
		local depth = WorldConfig.recordsCFrame():PointToObjectSpace(top.Position).Z
		local raise = math.max(0, depth + WorldConfig.Records.StatueRadius * 0.7) * 0.18
		-- La rangée du dehors passe au-dessus de celle du dedans.
		local out = (top.Position - WorldConfig.recordsCFrame().Position) * Vector3.new(1, 0, 1)
		if out.Magnitude > WorldConfig.Records.InnerStatueRadius + 2 then
			raise += 2.5
		end
		local name = Shapes.sign(top, Locale.text(`creature.{species}`), 6, 90)
		name.TextColor3 = NAME_COLOR;
		(name.Parent :: BillboardGui).StudsOffset = Vector3.new(0, 7.5 + raise, 0)
		local record = Shapes.sign(top, "", 7, 90)
		record.TextColor3 = RECORD_COLOR;
		(record.Parent :: BillboardGui).StudsOffset = Vector3.new(0, 5.8 + raise, 0)
		labels[species] = { name = name, record = record }
	end

	-- Pose la créature (à la taille du record, ×1 sans record) et écrit qui l'a attrapée.
	local function show(species: string, record: any?)
		local statue = statues[species]
		local size = if record then tonumber(record.size) or 1 else 1
		local key = if record then `{record.id}:{size}` else "none"
		if statue.shown ~= key then
			statue.shown = key
			if statue.built then
				statue.built.model:Destroy()
			end
			local built = CreatureModels.build(species, "normal", 0, size * DISPLAY)
			built.model.Parent = folder
			statue.built = built
		end
		local label = labels[species].record
		if record then
			local mine = tonumber(record.id) == Players.LocalPlayer.UserId
			label.Text = Locale.text(if mine then "records.mine" else "records.holder", {
				name = tostring(record.name),
				size = Locale.length(species, size),
			})
			label.TextColor3 = if mine then MINE_COLOR else RECORD_COLOR
		else
			label.Text = Locale.text("records.none")
			label.TextColor3 = RECORD_COLOR
		end
	end

	local function redraw()
		local raw = ReplicatedStorage:GetAttribute("Records")
		local records = {}
		if type(raw) == "string" then
			local ok, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if ok and type(decoded) == "table" and type(decoded.records) == "table" then
				records = decoded.records
			end
		end
		for _, species in CreatureConfig.All do
			show(species, records[species])
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Records"):Connect(redraw)
	redraw()

	-- Les créatures tournent sur leur statue (les volantes flottent au-dessus).
	local angle = 0
	RunService.Heartbeat:Connect(function(dt: number)
		angle += dt * TURN_SPEED
		for _, statue in statues do
			local built = statue.built
			if built then
				local top = statue.top
				local ground = CFrame.new(top.Position + Vector3.new(0, top.Size.X / 2, 0))
				built.model:PivotTo(ground * CFrame.new(0, built.height, 0) * CFrame.Angles(0, angle, 0))
			end
		end
	end)
end

return RecordView
