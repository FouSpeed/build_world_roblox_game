--!strict
-- Les créatures à attraper, en pièces simples : une par sorte. Construites à l'origine,
-- tournées vers -Z, le sol à y = 0. Les variantes rares sont dorées ou arc-en-ciel, et
-- scintillent. Chacune a sa taille.

local CreatureMeshes = require(script.Parent.CreatureMeshes)
local Shapes = require(script.Parent.Shapes)

local CreatureModels = {}

local GOLD = Color3.fromRGB(255, 200, 40)
local DARK = Color3.fromRGB(40, 30, 45)

-- Hauteur de vol de chaque sorte (0 : au sol) et si elle avance par bonds ; l'étoile sinon.
local MOTION: { [string]: { height: number, hops: boolean? } } = {
	butterfly = { height = 1.6 },
	firefly = { height = 1.9 },
	beetle = { height = 0 },
	fish = { height = 0.6, hops = true },
	salamander = { height = 0 },
	ladybug = { height = 0 },
	snail = { height = 0 },
	bee = { height = 1.7 },
	frog = { height = 0.1, hops = true },
	jelly = { height = 2.1 },
	comet = { height = 2 },
	cosmic = { height = 1.8 },
	gummy = { height = 0, hops = true },
	sugarmouse = { height = 0 },
	cupcake = { height = 1.8 },
	shroomling = { height = 0, hops = true },
	hedgehog = { height = 0 },
	moth = { height = 1.7 },
	gemmouse = { height = 0 },
	geodeturtle = { height = 0 },
	crystalfox = { height = 0 },
	cloudsheep = { height = 0 },
	swallow = { height = 1.9 },
	skywhale = { height = 2.2 },
	teddy = { height = 0 },
	windupbot = { height = 0 },
	paperplane = { height = 2 },
}

-- Un modèle et ce qui s'anime : ailes (battent), parties colorées (arc-en-ciel), hauteur de vol.
export type Built = {
	model: Model,
	hitbox: BasePart,
	wings: { { part: BasePart, base: CFrame, side: number } },
	painted: { BasePart },
	height: number, -- hauteur au-dessus du sol
	hops: boolean, -- avance par bonds (poisson)
}

-- `size` : sa taille (×1 si absente), qui agrandit tout le modèle.
function CreatureModels.build(kind: string, variant: string, id: number, size: number?): Built
	local model = Instance.new("Model")
	model.Name = kind
	local wings = {}
	local painted: { BasePart } = {}
	local motion = MOTION[kind] or MOTION.cosmic
	local height, hops = motion.height, motion.hops == true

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

	if CreatureMeshes.build(kind, model, wings, painted) then
		-- Faite par Blender (chantier 9) ; les blocs ci-dessous servent de secours.
	elseif kind == "butterfly" then
		block(Vector3.new(0.22, 0.22, 1), CFrame.identity, DARK)
		wing(Vector3.new(1.1, 0.06, 1), Vector3.new(0.62, 0, 0), 1, Color3.fromRGB(255, 140, 40))
		wing(Vector3.new(1.1, 0.06, 1), Vector3.new(-0.62, 0, 0), -1, Color3.fromRGB(255, 140, 40))
		ball(0.18, Vector3.new(0.8, 0.05, -0.2), Color3.fromRGB(255, 240, 200), true)
		ball(0.18, Vector3.new(-0.8, 0.05, -0.2), Color3.fromRGB(255, 240, 200), true)
	elseif kind == "firefly" then
		ball(0.45, Vector3.new(0, 0, -0.2), DARK)
		local glow = ball(0.6, Vector3.new(0, 0, 0.3), Color3.fromRGB(190, 255, 120), true)
		glow.Material = Enum.Material.Neon
		wing(Vector3.new(0.6, 0.04, 0.4), Vector3.new(0.35, 0.18, -0.1), 1, Color3.fromRGB(220, 240, 255))
		wing(Vector3.new(0.6, 0.04, 0.4), Vector3.new(-0.35, 0.18, -0.1), -1, Color3.fromRGB(220, 240, 255))
	elseif kind == "beetle" then
		block(Vector3.new(1.1, 0.6, 1.4), CFrame.new(0, 0.4, 0.1), Color3.fromRGB(60, 170, 90), true)
		ball(0.55, Vector3.new(0, 0.35, -0.75), DARK)
		ball(0.25, Vector3.new(0.3, 0.72, 0.2), DARK)
		ball(0.25, Vector3.new(-0.3, 0.72, 0.4), DARK)
		block(Vector3.new(0.05, 0.62, 1.42), CFrame.new(0, 0.42, 0.1), DARK)
	elseif kind == "fish" then
		block(Vector3.new(0.6, 0.8, 1.4), CFrame.identity, Color3.fromRGB(70, 170, 240), true)
		block(Vector3.new(0.1, 0.8, 0.6), CFrame.new(0, 0, 0.95), Color3.fromRGB(255, 120, 90), true)
		ball(0.2, Vector3.new(0.3, 0.15, -0.45), DARK)
		ball(0.2, Vector3.new(-0.3, 0.15, -0.45), DARK)
		wing(Vector3.new(0.9, 0.05, 0.5), Vector3.new(0.55, 0.1, 0), 1, Color3.fromRGB(190, 230, 255))
		wing(Vector3.new(0.9, 0.05, 0.5), Vector3.new(-0.55, 0.1, 0), -1, Color3.fromRGB(190, 230, 255))
	elseif kind == "salamander" then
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
		ball(1, Vector3.new(0, 0.42, 0.05), Color3.fromRGB(225, 40, 40), true)
		ball(0.45, Vector3.new(0, 0.3, -0.55), DARK)
		block(Vector3.new(0.04, 0.5, 1), CFrame.new(0, 0.42, 0.08), DARK)
		for _, spot in { Vector3.new(0.25, 0.6, -0.1), Vector3.new(-0.25, 0.6, 0.15), Vector3.new(0.22, 0.55, 0.35), Vector3.new(-0.2, 0.55, -0.2) } do
			ball(0.2, spot, DARK)
		end
	elseif kind == "snail" then -- escargot : coquille en spirale sur un corps mou
		block(Vector3.new(0.45, 0.3, 1.5), CFrame.new(0, 0.15, 0), Color3.fromRGB(200, 190, 150), true)
		ball(0.95, Vector3.new(0, 0.7, 0.2), Color3.fromRGB(190, 120, 60), true)
		ball(0.45, Vector3.new(0.3, 0.72, 0.2), Color3.fromRGB(150, 85, 40))
		ball(0.45, Vector3.new(-0.3, 0.72, 0.2), Color3.fromRGB(150, 85, 40))
		block(Vector3.new(0.08, 0.45, 0.08), CFrame.new(0.12, 0.45, -0.65), Color3.fromRGB(200, 190, 150), true)
		block(Vector3.new(0.08, 0.45, 0.08), CFrame.new(-0.12, 0.45, -0.65), Color3.fromRGB(200, 190, 150), true)
		ball(0.14, Vector3.new(0.12, 0.7, -0.65), DARK)
		ball(0.14, Vector3.new(-0.12, 0.7, -0.65), DARK)
	elseif kind == "bee" then -- abeille : rayée jaune et noir, ailes claires
		block(Vector3.new(0.55, 0.55, 0.9), CFrame.identity, Color3.fromRGB(255, 205, 40), true)
		block(Vector3.new(0.57, 0.57, 0.16), CFrame.new(0, 0, 0.05), DARK)
		block(Vector3.new(0.57, 0.57, 0.16), CFrame.new(0, 0, 0.32), DARK)
		ball(0.4, Vector3.new(0, 0.02, -0.55), DARK)
		wing(Vector3.new(0.7, 0.04, 0.45), Vector3.new(0.4, 0.3, 0), 1, Color3.fromRGB(230, 245, 255))
		wing(Vector3.new(0.7, 0.04, 0.45), Vector3.new(-0.4, 0.3, 0), -1, Color3.fromRGB(230, 245, 255))
	elseif kind == "frog" then -- grenouille : avance par bonds
		block(Vector3.new(0.9, 0.5, 1), CFrame.new(0, 0.3, 0), Color3.fromRGB(90, 200, 70), true)
		ball(0.35, Vector3.new(0.25, 0.65, -0.35), Color3.fromRGB(90, 200, 70), true)
		ball(0.35, Vector3.new(-0.25, 0.65, -0.35), Color3.fromRGB(90, 200, 70), true)
		ball(0.18, Vector3.new(0.25, 0.72, -0.48), DARK)
		ball(0.18, Vector3.new(-0.25, 0.72, -0.48), DARK)
		block(Vector3.new(0.3, 0.2, 0.6), CFrame.new(0.5, 0.1, 0.25), Color3.fromRGB(70, 170, 55), true)
		block(Vector3.new(0.3, 0.2, 0.6), CFrame.new(-0.5, 0.1, 0.25), Color3.fromRGB(70, 170, 55), true)
	elseif kind == "jelly" then -- méduse de l'espace : une cloche lumineuse et ses filaments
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
	elseif kind == "gummy" then -- ourson gélifié, un peu transparent
		local jelly = Color3.fromRGB(235, 55, 80)
		for _, part in
			{
				block(Vector3.new(0.7, 0.8, 0.5), CFrame.new(0, 0.55, 0), jelly, true),
				ball(0.75, Vector3.new(0, 1.2, -0.05), jelly, true),
				ball(0.3, Vector3.new(0.28, 1.55, 0), jelly, true),
				ball(0.3, Vector3.new(-0.28, 1.55, 0), jelly, true),
				ball(0.35, Vector3.new(0.42, 0.65, -0.1), jelly, true),
				ball(0.35, Vector3.new(-0.42, 0.65, -0.1), jelly, true),
				ball(0.4, Vector3.new(0.23, 0.18, -0.1), jelly, true),
				ball(0.4, Vector3.new(-0.23, 0.18, -0.1), jelly, true),
			}
		do
			part.Transparency = 0.15
		end
		ball(0.12, Vector3.new(0.14, 1.3, -0.4), DARK)
		ball(0.12, Vector3.new(-0.14, 1.3, -0.4), DARK)
	elseif kind == "sugarmouse" then -- souris en sucre : corps blanc, oreilles et queue roses
		local sugar, pink = Color3.fromRGB(252, 246, 250), Color3.fromRGB(255, 140, 185)
		ball(0.75, Vector3.new(0, 0.38, 0.15), sugar, true)
		ball(0.5, Vector3.new(0, 0.35, -0.35), sugar, true)
		ball(0.35, Vector3.new(0.25, 0.7, -0.25), pink)
		ball(0.35, Vector3.new(-0.25, 0.7, -0.25), pink)
		ball(0.14, Vector3.new(0, 0.32, -0.62), pink)
		ball(0.1, Vector3.new(0.13, 0.45, -0.56), DARK)
		ball(0.1, Vector3.new(-0.13, 0.45, -0.56), DARK)
		block(Vector3.new(0.08, 0.08, 0.8), CFrame.new(0, 0.2, 0.85), pink)
	elseif kind == "cupcake" then -- cupcake volant : caissette, glaçage, cerise et ailes
		block(Vector3.new(0.7, 0.45, 0.7), CFrame.new(0, -0.2, 0), Color3.fromRGB(110, 205, 235))
		ball(0.85, Vector3.new(0, 0.12, 0), Color3.fromRGB(255, 150, 200), true)
		ball(0.55, Vector3.new(0, 0.45, 0), Color3.fromRGB(255, 185, 218), true)
		ball(0.25, Vector3.new(0, 0.77, 0), Color3.fromRGB(215, 25, 55))
		ball(0.12, Vector3.new(0.17, -0.15, -0.36), DARK)
		ball(0.12, Vector3.new(-0.17, -0.15, -0.36), DARK)
		wing(Vector3.new(0.65, 0.05, 0.45), Vector3.new(0.65, 0, 0.1), 1, Color3.fromRGB(255, 255, 255))
		wing(Vector3.new(0.65, 0.05, 0.45), Vector3.new(-0.65, 0, 0.1), -1, Color3.fromRGB(255, 255, 255))
	elseif kind == "shroomling" then -- petit champignon à pattes : chapeau rouge à pois
		local cream, red = Color3.fromRGB(244, 232, 204), Color3.fromRGB(222, 48, 42)
		local boot = Color3.fromRGB(124, 88, 60)
		ball(0.3, Vector3.new(0.18, 0.13, -0.05), boot)
		ball(0.3, Vector3.new(-0.18, 0.13, -0.05), boot)
		block(Vector3.new(0.55, 0.6, 0.5), CFrame.new(0, 0.5, 0), cream)
		table.insert(painted, Shapes.ellipsoid(model, Vector3.new(1.15, 0.75, 1.15), CFrame.new(0, 1.05, 0), red))
		ball(0.2, Vector3.new(0, 1.41, 0), cream)
		ball(0.2, Vector3.new(0.38, 1.24, -0.25), cream)
		ball(0.2, Vector3.new(-0.4, 1.24, 0.15), cream)
		ball(0.12, Vector3.new(0.13, 0.57, -0.27), DARK)
		ball(0.12, Vector3.new(-0.13, 0.57, -0.27), DARK)
	elseif kind == "hedgehog" then -- hérisson : dos brun à piquants, museau clair
		local brown, tan = Color3.fromRGB(122, 82, 52), Color3.fromRGB(232, 196, 148)
		ball(0.85, Vector3.new(0, 0.46, 0.15), brown, true)
		ball(0.5, Vector3.new(0, 0.34, -0.33), tan)
		ball(0.14, Vector3.new(0, 0.34, -0.6), DARK)
		ball(0.1, Vector3.new(0.14, 0.45, -0.52), DARK)
		ball(0.1, Vector3.new(-0.14, 0.45, -0.52), DARK)
		for _, x in { 0.25, -0.25 } do
			ball(0.2, Vector3.new(x, 0.1, -0.15), tan)
			ball(0.2, Vector3.new(x, 0.1, 0.4), tan)
		end
		-- Les piquants, en rangées sur le dos, penchés vers l'arrière.
		local center = Vector3.new(0, 0.46, 0.15)
		for _, lift in { 0.35, 0.85 } do
			for turn = -2, 2 do
				local out = Vector3.new(math.sin(turn * 0.6) * math.cos(lift), math.sin(lift), math.cos(turn * 0.6) * math.cos(lift))
				local spot = CFrame.lookAt(center + out * 0.48, center + out * 2)
				block(Vector3.new(0.1, 0.1, 0.3), spot, Color3.fromRGB(80, 52, 36), true)
			end
		end
	elseif kind == "moth" then -- papillon de nuit : corps duveteux, quatre ailes pâles
		local fluff, dust = Color3.fromRGB(242, 232, 214), Color3.fromRGB(196, 168, 216)
		ball(0.5, Vector3.new(0, 0, -0.25), fluff, true)
		ball(0.42, Vector3.new(0, -0.02, 0.1), fluff, true)
		ball(0.32, Vector3.new(0, -0.04, 0.38), fluff, true)
		ball(0.13, Vector3.new(0.14, 0.05, -0.47), DARK)
		ball(0.13, Vector3.new(-0.14, 0.05, -0.47), DARK)
		for _, side in { 1, -1 } do
			wing(Vector3.new(0.95, 0.06, 0.65), Vector3.new(side * 0.65, 0.05, -0.2), side, dust)
			wing(Vector3.new(0.65, 0.06, 0.5), Vector3.new(side * 0.5, 0, 0.35), side, fluff)
			local feeler = CFrame.new(side * 0.17, 0.35, -0.5) * CFrame.Angles(-0.5, 0, -side * 0.45)
			block(Vector3.new(0.06, 0.45, 0.06), feeler, DARK)
			ball(0.14, feeler:PointToWorldSpace(Vector3.new(0, 0.24, 0)), fluff)
		end
	elseif kind == "gemmouse" then -- souris blanche aux grandes oreilles de cristal
		local fur, pink = Color3.fromRGB(228, 226, 244), Color3.fromRGB(255, 140, 200)
		ball(0.7, Vector3.new(0, 0.38, 0.15), fur, true)
		ball(0.5, Vector3.new(0, 0.5, -0.3), fur, true)
		ball(0.12, Vector3.new(0, 0.46, -0.57), pink)
		for _, side in { 1, -1 } do
			ball(0.11, Vector3.new(side * 0.14, 0.6, -0.5), DARK)
			local foot = CFrame.new(side * 0.17, 0.66, -0.2) * CFrame.Angles(0.15, 0, -side * 0.5)
			local body, tip = Shapes.crystal(model, foot, 0.2, 0.42, Color3.fromRGB(80, 215, 220))
			table.insert(painted, body)
			table.insert(painted, tip)
			ball(0.18, Vector3.new(side * 0.24, 0.09, -0.1), pink)
		end
		block(Vector3.new(0.08, 0.08, 0.7), CFrame.new(0, 0.28, 0.75) * CFrame.Angles(-0.3, 0, 0), pink)
	elseif kind == "geodeturtle" then -- tortue : une carapace de roche d'où sortent des cristaux
		local skin, rock = Color3.fromRGB(130, 214, 180), Color3.fromRGB(120, 112, 142)
		table.insert(painted, Shapes.ellipsoid(model, Vector3.new(1.2, 0.8, 1.35), CFrame.new(0, 0.45, 0.1), rock))
		ball(0.46, Vector3.new(0, 0.42, -0.72), skin)
		for _, side in { 1, -1 } do
			ball(0.11, Vector3.new(side * 0.12, 0.53, -0.92), DARK)
			ball(0.32, Vector3.new(side * 0.48, 0.16, -0.3), skin)
			ball(0.32, Vector3.new(side * 0.48, 0.16, 0.5), skin)
		end
		for _, spike in {
			{ x = 0, z = 0.1, tiltX = 0, tiltZ = 0, height = 0.55, color = Color3.fromRGB(190, 110, 255) },
			{ x = 0.3, z = -0.15, tiltX = -0.3, tiltZ = -0.6, height = 0.36, color = Color3.fromRGB(80, 225, 225) },
			{ x = -0.3, z = 0.3, tiltX = 0.3, tiltZ = 0.6, height = 0.4, color = Color3.fromRGB(80, 225, 225) },
			{ x = -0.15, z = -0.25, tiltX = -0.55, tiltZ = 0.3, height = 0.3, color = Color3.fromRGB(255, 130, 200) },
		} do
			local foot = CFrame.new(spike.x, 0.72, spike.z) * CFrame.Angles(spike.tiltX, 0, spike.tiltZ)
			local body, tip = Shapes.crystal(model, foot, 0.22, spike.height, spike.color)
			body.Material, tip.Material = Enum.Material.Neon, Enum.Material.Neon
		end
	elseif kind == "crystalfox" then -- renard : turquoise clair, oreilles pointues, queue de cristal
		local coat, white = Color3.fromRGB(120, 222, 232), Color3.fromRGB(245, 248, 255)
		local pink = Color3.fromRGB(255, 130, 200)
		block(Vector3.new(0.6, 0.55, 1), CFrame.new(0, 0.62, 0.1), coat, true)
		ball(0.42, Vector3.new(0, 0.58, -0.35), white)
		ball(0.66, Vector3.new(0, 1, -0.55), coat, true)
		ball(0.34, Vector3.new(0, 0.9, -0.86), white)
		ball(0.12, Vector3.new(0, 0.94, -1.03), DARK)
		for _, side in { 1, -1 } do
			ball(0.12, Vector3.new(side * 0.17, 1.09, -0.85), DARK)
			local ear = CFrame.new(side * 0.2, 1.22, -0.5) * CFrame.Angles(0, 0, -side * 0.35)
			Shapes.crystal(model, ear, 0.22, 0.38, pink)
			block(Vector3.new(0.17, 0.4, 0.17), CFrame.new(side * 0.2, 0.2, -0.25), white)
			block(Vector3.new(0.17, 0.4, 0.17), CFrame.new(side * 0.2, 0.2, 0.45), white)
		end
		local tail = CFrame.new(0, 0.72, 0.55) * CFrame.Angles(0.85, 0, 0)
		local body, tip = Shapes.crystal(model, tail, 0.45, 0.8, pink)
		body.Material, tip.Material = Enum.Material.Neon, Enum.Material.Neon
	elseif kind == "cloudsheep" then -- mouton-nuage : une laine en boules de nuage, tête mauve
		local wool, face = Color3.fromRGB(255, 248, 240), Color3.fromRGB(112, 84, 112)
		for _, x in { 0.25, -0.25 } do
			for _, z in { -0.3, 0.35 } do
				block(Vector3.new(0.16, 0.4, 0.16), CFrame.new(x, 0.2, z), face)
			end
		end
		ball(0.95, Vector3.new(0, 0.75, 0.05), wool, true)
		for _, spot in { Vector3.new(0.3, 0.82, 0.35), Vector3.new(-0.3, 0.82, 0.35), Vector3.new(0.3, 0.82, -0.25), Vector3.new(-0.3, 0.82, -0.25) } do
			ball(0.6, spot, wool, true)
		end
		ball(0.55, Vector3.new(0, 1.12, 0.1), wool, true)
		ball(0.45, Vector3.new(0, 0.85, -0.6), face)
		ball(0.3, Vector3.new(0, 1.08, -0.56), wool, true)
		for _, side in { 1, -1 } do
			ball(0.12, Vector3.new(side * 0.12, 0.9, -0.79), Color3.new(1, 1, 1))
			ball(0.07, Vector3.new(side * 0.12, 0.9, -0.85), DARK)
			block(Vector3.new(0.28, 0.08, 0.14), CFrame.new(side * 0.28, 0.9, -0.55) * CFrame.Angles(0, 0, -side * 0.4), face)
		end
	elseif kind == "swallow" then -- hirondelle : dos bleu nuit, ventre blanc, gorge rousse, queue fourchue
		local navy, white, rust = Color3.fromRGB(40, 52, 110), Color3.fromRGB(250, 248, 244), Color3.fromRGB(222, 112, 70)
		table.insert(painted, Shapes.ellipsoid(model, Vector3.new(0.42, 0.38, 0.8), CFrame.identity, navy))
		Shapes.ellipsoid(model, Vector3.new(0.34, 0.28, 0.6), CFrame.new(0, -0.08, -0.05), white)
		ball(0.36, Vector3.new(0, 0.08, -0.42), navy, true)
		ball(0.2, Vector3.new(0, -0.03, -0.55), rust)
		block(Vector3.new(0.07, 0.07, 0.16), CFrame.new(0, 0.06, -0.66), DARK)
		for _, side in { 1, -1 } do
			ball(0.1, Vector3.new(side * 0.14, 0.13, -0.52), white)
			ball(0.06, Vector3.new(side * 0.16, 0.13, -0.56), DARK)
			block(Vector3.new(0.08, 0.04, 0.55), CFrame.new(side * 0.1, 0, 0.6) * CFrame.Angles(0, side * 0.3, 0), navy, true)
			wing(Vector3.new(0.9, 0.05, 0.35), Vector3.new(side * 0.6, 0.05, -0.1), side, navy)
		end
	elseif kind == "skywhale" then -- petite baleine volante : ventre crème, nageoires qui battent, jet de nuage
		local blue, cream = Color3.fromRGB(150, 168, 236), Color3.fromRGB(255, 240, 226)
		table.insert(painted, Shapes.ellipsoid(model, Vector3.new(0.95, 0.85, 1.6), CFrame.identity, blue))
		Shapes.ellipsoid(model, Vector3.new(0.75, 0.45, 1.3), CFrame.new(0, -0.22, -0.05), cream)
		block(Vector3.new(0.3, 0.28, 0.6), CFrame.new(0, 0.05, 0.95), blue, true)
		block(Vector3.new(0.95, 0.06, 0.35), CFrame.new(0, 0.1, 1.3), blue, true)
		for _, side in { 1, -1 } do
			ball(0.12, Vector3.new(side * 0.4, 0.05, -0.55), DARK)
			wing(Vector3.new(0.6, 0.05, 0.35), Vector3.new(side * 0.6, -0.12, -0.15), side, blue)
		end
		ball(0.28, Vector3.new(0, 0.58, -0.3), Color3.new(1, 1, 1))
		ball(0.2, Vector3.new(0.14, 0.7, -0.24), Color3.new(1, 1, 1))
		ball(0.2, Vector3.new(-0.13, 0.68, -0.36), Color3.new(1, 1, 1))
	elseif kind == "teddy" then -- ourson en peluche : debout, ventre et museau clairs
		local fur, tan = Color3.fromRGB(176, 120, 72), Color3.fromRGB(236, 200, 150)
		ball(0.8, Vector3.new(0, 0.65, 0), fur, true)
		ball(0.45, Vector3.new(0, 0.6, -0.22), tan)
		ball(0.65, Vector3.new(0, 1.25, -0.05), fur, true)
		ball(0.28, Vector3.new(0, 1.18, -0.33), tan)
		ball(0.1, Vector3.new(0, 1.24, -0.47), DARK)
		for _, side in { 1, -1 } do
			ball(0.25, Vector3.new(side * 0.25, 1.52, -0.02), fur, true)
			ball(0.13, Vector3.new(side * 0.25, 1.52, -0.12), tan)
			ball(0.09, Vector3.new(side * 0.13, 1.33, -0.32), DARK)
			ball(0.3, Vector3.new(side * 0.42, 0.75, -0.1), fur, true)
			ball(0.34, Vector3.new(side * 0.2, 0.17, -0.1), fur, true)
		end
	elseif kind == "windupbot" then -- robot à clé : corps rouge en fer-blanc, tête argent, clé dans le dos
		local red, silver, gold = Color3.fromRGB(220, 58, 54), Color3.fromRGB(200, 206, 218), Color3.fromRGB(230, 184, 60)
		block(Vector3.new(0.7, 0.7, 0.5), CFrame.new(0, 0.75, 0), red, true)
		block(Vector3.new(0.5, 0.42, 0.42), CFrame.new(0, 1.32, 0), silver)
		ball(0.18, Vector3.new(0, 0.85, -0.26), gold)
		block(Vector3.new(0.05, 0.25, 0.05), CFrame.new(0, 1.65, 0), silver)
		ball(0.13, Vector3.new(0, 1.8, 0), red, true)
		for _, side in { 1, -1 } do
			ball(0.12, Vector3.new(side * 0.12, 1.36, -0.21), Color3.fromRGB(255, 230, 90)).Material = Enum.Material.Neon
			block(Vector3.new(0.2, 0.4, 0.25), CFrame.new(side * 0.18, 0.2, 0), silver)
			block(Vector3.new(0.14, 0.45, 0.14), CFrame.new(side * 0.44, 0.75, 0), silver)
			block(Vector3.new(0.26, 0.2, 0.05), CFrame.new(side * 0.15, 0.8, 0.5), gold)
		end
		block(Vector3.new(0.08, 0.08, 0.25), CFrame.new(0, 0.8, 0.37), gold)
	elseif kind == "paperplane" then -- avion en papier : deux ailes en V, une bande bleue, des yeux au nez
		local paper, blue = Color3.fromRGB(250, 250, 246), Color3.fromRGB(70, 130, 230)
		block(Vector3.new(0.06, 0.25, 1.2), CFrame.new(0, -0.08, 0), paper)
		for _, side in { 1, -1 } do
			local spot = CFrame.new(side * 0.3, 0.05, 0.1) * CFrame.Angles(0, side * 0.3, side * 0.15)
			block(Vector3.new(0.55, 0.04, 1.1), spot, paper, true)
			block(Vector3.new(0.1, 0.05, 0.9), spot * CFrame.new(side * 0.12, 0.01, 0), blue)
			ball(0.08, Vector3.new(side * 0.06, 0.06, -0.5), DARK)
		end
	else -- cosmic : une petite étoile lumineuse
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

	-- Sa taille : tout est agrandi, ailes et hauteur de vol comprises.
	local scale = size or 1
	if math.abs(scale - 1) > 1e-3 then
		model:ScaleTo(scale)
		height *= scale
		for _, entry in wings do
			entry.base = CFrame.new(entry.base.Position * scale) * entry.base.Rotation
		end
	end
	if variant ~= "normal" then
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
