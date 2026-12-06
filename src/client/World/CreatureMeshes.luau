--!strict
-- Chantier 9 : les créatures faites par Blender (famille "Creatures" de MeshConfig). Chaque
-- pièce a un rôle qui dit ici sa couleur, sa lueur et si elle se peint (variantes dorée et
-- arc-en-ciel). Les ailes ("Wing_R", "Wing_L_Spots"...) battent.

local MeshKit = require(script.Parent.MeshKit)

local CreatureMeshes = {}

type Style = MeshKit.Style

local FOLDER = "CreatureMeshes"
local DARK = Color3.fromRGB(40, 30, 45)
local WHITE = Color3.fromRGB(255, 255, 255)

local function paint(r: number, g: number, b: number, extra: { neon: boolean?, transparency: number? }?): Style
	return {
		color = Color3.fromRGB(r, g, b),
		paint = true,
		neon = extra and extra.neon,
		transparency = extra and extra.transparency,
	}
end

-- Les rôles communs à toutes : contours sombres et blancs des yeux, jamais peints.
local COMMON: { [string]: Style } = {
	Dark = { color = DARK },
	EyeWhite = { color = WHITE },
}

-- Les couleurs reprennent celles des créatures en blocs (CreatureModels).
local STYLES: { [string]: { [string]: Style } } = {
	butterfly = { Wing = paint(255, 140, 40), Wing_Spots = paint(255, 240, 200) },
	firefly = { Glow = paint(190, 255, 120, { neon = true }), Wing = paint(220, 240, 255, { transparency = 0.3 }) },
	beetle = { Body = paint(60, 170, 90) },
	fish = { Body = paint(70, 170, 240), Belly = { color = Color3.fromRGB(235, 245, 255) }, Fins = paint(255, 120, 90), Wing = paint(190, 230, 255) },
	salamander = { Body = paint(255, 110, 30), Belly = { color = Color3.fromRGB(255, 225, 160) }, Legs = paint(230, 90, 20) },
	ladybug = { Body = paint(225, 40, 40) },
	snail = { Body = paint(200, 190, 150), Shell = paint(190, 120, 60), Spiral = { color = Color3.fromRGB(150, 85, 40) } },
	bee = { Body = paint(255, 205, 40), Fuzz = { color = Color3.fromRGB(255, 240, 190) }, Wing = paint(230, 245, 255, { transparency = 0.3 }) },
	frog = { Body = paint(90, 200, 70), Belly = { color = Color3.fromRGB(235, 245, 190) }, Legs = paint(70, 170, 55) },
	jelly = {
		Bell = paint(120, 220, 255, { neon = true, transparency = 0.25 }),
		Rim = paint(150, 230, 255, { neon = true, transparency = 0.25 }),
		Strands = paint(190, 160, 255, { neon = true }),
		Core = paint(255, 150, 210, { neon = true }),
	},
	comet = {
		Head = paint(170, 235, 255, { neon = true }),
		Tail = paint(120, 200, 255, { neon = true, transparency = 0.3 }),
		TailOuter = paint(120, 200, 255, { neon = true, transparency = 0.6 }),
	},
	cosmic = { Star = paint(190, 120, 255, { neon = true }) },
}

-- Copie la créature `kind` dans `model`, si le serveur l'a rangée. Renvoie false sinon (les
-- blocs prennent alors le relais). Remplit `wings` et `painted` comme CreatureModels.
function CreatureMeshes.build(
	kind: string,
	model: Model,
	wings: { { part: BasePart, base: CFrame, side: number } },
	painted: { BasePart }
): boolean
	local template = MeshKit.template(FOLDER, kind)
	if not template then
		return false
	end
	local styles = STYLES[kind] or {}
	MeshKit.copy(template, model, CFrame.identity, function(role: string): Style
		local plain = string.gsub(role, "_[RL]", "")
		return styles[plain] or COMMON[plain] or COMMON.Dark
	end, function(part: BasePart, role: string, style: Style)
		if style.paint then
			table.insert(painted, part)
		end
		local side = if string.find(role, "Wing_R", 1, true)
			then 1
			elseif string.find(role, "Wing_L", 1, true) then -1
			else 0
		if side ~= 0 then
			table.insert(wings, { part = part, base = part.CFrame, side = side })
		end
	end)
	return true
end

return CreatureMeshes
