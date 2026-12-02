--!strict
-- Les créatures à attraper, en pièces simples : une par sorte. Construites à l'origine,
-- tournées vers -Z, le sol à y = 0. Les variantes rares sont dorées ou arc-en-ciel, et
-- scintillent ; la géante est deux fois plus grande.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.CreatureConfig)
local Shapes = require(script.Parent.Shapes)

local CreatureModels = {}

local GOLD = Color3.fromRGB(255, 200, 40)
local DARK = Color3.fromRGB(40, 30, 45)

-- Un modèle et ce qui s'anime : ailes (battent), parties colorées (arc-en-ciel), hauteur de vol.
export type Built = {
	model: Model,
	hitbox: BasePart,
	wings: { { part: BasePart, base: CFrame, side: number } },
	painted: { BasePart },
	height: number, -- hauteur au-dessus du sol
	hops: boolean, -- avance par bonds (poisson)
}

function CreatureModels.build(kind: string, variant: string, id: number): Built
	local model = Instance.new("Model")
	model.Name = kind
	local wings = {}
	local painted: { BasePart } = {}
	local height, hops = 0, false

	local function block(size: Vector3, cframe: CFrame, color: Color3, paint: boolean?): Part
		local part = Shapes.block(model, size, cframe, color)
		if paint then
			table.insert(painted, part)
		end
		return part
	end
	local function ball(diameter: number, position: Vector3, color: Color3, paint: boolean?): Part
		local part = Shapes.ball(model, diameter, position, color)
		if paint then
			table.insert(painted, part)
		end
		return part
	end
	local function wing(size: Vector3, offset: Vector3, side: number, color: Color3)
		local base = CFrame.new(offset)
		local part = block(size, base, color, true)
		table.insert(wings, { part = part, base = base, side = side })
	end

	if kind == "butterfly" then
		height = 1.6
		block(Vector3.new(0.22, 0.22, 1), CFrame.identity, DARK)
		wing(Vector3.new(1.1, 0.06, 1), Vector3.new(0.62, 0, 0), 1, Color3.fromRGB(255, 140, 40))
		wing(Vector3.new(1.1, 0.06, 1), Vector3.new(-0.62, 0, 0), -1, Color3.fromRGB(255, 140, 40))
		ball(0.18, Vector3.new(0.8, 0.05, -0.2), Color3.fromRGB(255, 240, 200), true)
		ball(0.18, Vector3.new(-0.8, 0.05, -0.2), Color3.fromRGB(255, 240, 200), true)
	elseif kind == "firefly" then
		height = 1.9
		ball(0.45, Vector3.new(0, 0, -0.2), DARK)
		local glow = ball(0.6, Vector3.new(0, 0, 0.3), Color3.fromRGB(190, 255, 120), true)
		glow.Material = Enum.Material.Neon
		wing(Vector3.new(0.6, 0.04, 0.4), Vector3.new(0.35, 0.18, -0.1), 1, Color3.fromRGB(220, 240, 255))
		wing(Vector3.new(0.6, 0.04, 0.4), Vector3.new(-0.35, 0.18, -0.1), -1, Color3.fromRGB(220, 240, 255))
	elseif kind == "beetle" then
		height = 0
		block(Vector3.new(1.1, 0.6, 1.4), CFrame.new(0, 0.4, 0.1), Color3.fromRGB(60, 170, 90), true)
		ball(0.55, Vector3.new(0, 0.35, -0.75), DARK)
		ball(0.25, Vector3.new(0.3, 0.72, 0.2), DARK)
		ball(0.25, Vector3.new(-0.3, 0.72, 0.4), DARK)
		block(Vector3.new(0.05, 0.62, 1.42), CFrame.new(0, 0.42, 0.1), DARK)
	elseif kind == "fish" then
		height = 0.6
		hops = true
		block(Vector3.new(0.6, 0.8, 1.4), CFrame.identity, Color3.fromRGB(70, 170, 240), true)
		block(Vector3.new(0.1, 0.8, 0.6), CFrame.new(0, 0, 0.95), Color3.fromRGB(255, 120, 90), true)
		ball(0.2, Vector3.new(0.3, 0.15, -0.45), DARK)
		ball(0.2, Vector3.new(-0.3, 0.15, -0.45), DARK)
		wing(Vector3.new(0.9, 0.05, 0.5), Vector3.new(0.55, 0.1, 0), 1, Color3.fromRGB(190, 230, 255))
		wing(Vector3.new(0.9, 0.05, 0.5), Vector3.new(-0.55, 0.1, 0), -1, Color3.fromRGB(190, 230, 255))
	elseif kind == "salamander" then
		height = 0
		block(Vector3.new(0.5, 0.35, 1.3), CFrame.new(0, 0.25, 0), Color3.fromRGB(255, 110, 30), true)
		ball(0.55, Vector3.new(0, 0.3, -0.85), Color3.fromRGB(255, 130, 50), true)
		block(Vector3.new(0.25, 0.2, 1), CFrame.new(0, 0.18, 1.1), Color3.fromRGB(255, 110, 30), true)
		ball(0.18, Vector3.new(0.15, 0.45, 0.1), DARK)
		ball(0.18, Vector3.new(-0.12, 0.45, -0.3), DARK)
		for _, x in { 0.32, -0.32 } do
			for _, z in { -0.45, 0.45 } do
				block(Vector3.new(0.2, 0.25, 0.2), CFrame.new(x, 0.12, z), Color3.fromRGB(230, 90, 20), true)
			end
		end
	elseif kind == "ladybug" then -- coccinelle : demi-boule rouge à points noirs
		height = 0
		ball(1, Vector3.new(0, 0.42, 0.05), Color3.fromRGB(225, 40, 40), true)
		ball(0.45, Vector3.new(0, 0.3, -0.55), DARK)
		block(Vector3.new(0.04, 0.5, 1), CFrame.new(0, 0.42, 0.08), DARK)
		for _, spot in { Vector3.new(0.25, 0.6, -0.1), Vector3.new(-0.25, 0.6, 0.15), Vector3.new(0.22, 0.55, 0.35), Vector3.new(-0.2, 0.55, -0.2) } do
			ball(0.2, spot, DARK)
		end
	elseif kind == "snail" then -- escargot : coquille en spirale sur un corps mou
		height = 0
		block(Vector3.new(0.45, 0.3, 1.5), CFrame.new(0, 0.15, 0), Color3.fromRGB(200, 190, 150), true)
		ball(0.95, Vector3.new(0, 0.7, 0.2), Color3.fromRGB(190, 120, 60), true)
		ball(0.45, Vector3.new(0.3, 0.72, 0.2), Color3.fromRGB(150, 85, 40))
		ball(0.45, Vector3.new(-0.3, 0.72, 0.2), Color3.fromRGB(150, 85, 40))
		block(Vector3.new(0.08, 0.45, 0.08), CFrame.new(0.12, 0.45, -0.65), Color3.fromRGB(200, 190, 150), true)
		block(Vector3.new(0.08, 0.45, 0.08), CFrame.new(-0.12, 0.45, -0.65), Color3.fromRGB(200, 190, 150), true)
		ball(0.14, Vector3.new(0.12, 0.7, -0.65), DARK)
		ball(0.14, Vector3.new(-0.12, 0.7, -0.65), DARK)
	elseif kind == "bee" then -- abeille : rayée jaune et noir, ailes claires
		height = 1.7
		block(Vector3.new(0.55, 0.55, 0.9), CFrame.identity, Color3.fromRGB(255, 205, 40), true)
		block(Vector3.new(0.57, 0.57, 0.16), CFrame.new(0, 0, 0.05), DARK)
		block(Vector3.new(0.57, 0.57, 0.16), CFrame.new(0, 0, 0.32), DARK)
		ball(0.4, Vector3.new(0, 0.02, -0.55), DARK)
		wing(Vector3.new(0.7, 0.04, 0.45), Vector3.new(0.4, 0.3, 0), 1, Color3.fromRGB(230, 245, 255))
		wing(Vector3.new(0.7, 0.04, 0.45), Vector3.new(-0.4, 0.3, 0), -1, Color3.fromRGB(230, 245, 255))
	elseif kind == "frog" then -- grenouille : avance par bonds
		height = 0.1
		hops = true
		block(Vector3.new(0.9, 0.5, 1), CFrame.new(0, 0.3, 0), Color3.fromRGB(90, 200, 70), true)
		ball(0.35, Vector3.new(0.25, 0.65, -0.35), Color3.fromRGB(90, 200, 70), true)
		ball(0.35, Vector3.new(-0.25, 0.65, -0.35), Color3.fromRGB(90, 200, 70), true)
		ball(0.18, Vector3.new(0.25, 0.72, -0.48), DARK)
		ball(0.18, Vector3.new(-0.25, 0.72, -0.48), DARK)
		block(Vector3.new(0.3, 0.2, 0.6), CFrame.new(0.5, 0.1, 0.25), Color3.fromRGB(70, 170, 55), true)
		block(Vector3.new(0.3, 0.2, 0.6), CFrame.new(-0.5, 0.1, 0.25), Color3.fromRGB(70, 170, 55), true)
	elseif kind == "jelly" then -- méduse de l'espace : une cloche lumineuse et ses filaments
		height = 2.1
		local bell = ball(1.1, Vector3.zero, Color3.fromRGB(120, 220, 255), true)
		bell.Material = Enum.Material.Neon
		bell.Transparency = 0.25
		for index = 0, 3 do
			local angle = index * math.pi / 2 + math.pi / 4
			local strand = block(
				Vector3.new(0.08, 0.8, 0.08),
				CFrame.new(math.cos(angle) * 0.3, -0.55, math.sin(angle) * 0.3),
				Color3.fromRGB(190, 160, 255),
				true
			)
			strand.Material = Enum.Material.Neon
		end
	elseif kind == "comet" then -- planète 11 : une petite comète et sa queue
		height = 2
		local head = ball(0.8, Vector3.zero, Color3.fromRGB(170, 235, 255), true)
		head.Material = Enum.Material.Neon
		for index = 1, 3 do
			local tail = block(
				Vector3.new(0.5 - index * 0.1, 0.5 - index * 0.1, 0.6),
				CFrame.new(0, 0, 0.3 + index * 0.55),
				Color3.fromRGB(120, 200, 255),
				true
			)
			tail.Material = Enum.Material.Neon
			tail.Transparency = 0.15 * index
		end
	else -- cosmic : une petite étoile lumineuse
		height = 1.8
		local color = Color3.fromRGB(190, 120, 255)
		local a = block(Vector3.new(1.2, 0.3, 0.3), CFrame.identity, color, true)
		local b = block(Vector3.new(0.3, 1.2, 0.3), CFrame.identity, color, true)
		local c = block(Vector3.new(0.85, 0.3, 0.3), CFrame.Angles(0, 0, math.rad(45)), color, true)
		local d = block(Vector3.new(0.85, 0.3, 0.3), CFrame.Angles(0, 0, math.rad(-45)), color, true)
		for _, part in { a, b, c, d } do
			part.Material = Enum.Material.Neon
		end
		ball(0.5, Vector3.zero, Color3.fromRGB(255, 255, 255))
	end

	-- Les variantes rares.
	if variant == "golden" then
		for _, part in painted do
			part.Color = GOLD
			part.Material = Enum.Material.Neon
		end
	end

	-- Le repère du modèle, invisible (l'appui se calcule sans lui, voir CreatureView.pick).
	local hitbox = Shapes.block(model, Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Color3.new(1, 1, 1))
	hitbox.Transparency = 1
	hitbox.Name = "Hitbox"
	hitbox:SetAttribute("CreatureId", id)
	model.PrimaryPart = hitbox

	-- La géante : tout deux fois plus grand, ailes et hauteur de vol comprises.
	if variant == "giant" then
		local scale = CreatureConfig.GiantScale
		model:ScaleTo(scale)
		height *= scale
		for _, entry in wings do
			entry.base = CFrame.new(entry.base.Position * scale) * entry.base.Rotation
		end
	elseif variant ~= "normal" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = if variant == "golden" then GOLD else Color3.fromRGB(255, 120, 220)
		sparkles.Parent = hitbox
	end

	-- Le sol à y = 0 pour toutes : on monte le modèle de sa hauteur de vol au moment de le poser.
	return {
		model = model,
		hitbox = hitbox,
		wings = wings,
		painted = painted,
		height = height,
		hops = hops,
	}
end

return CreatureModels
