--!strict
-- Animation des animaux faits par Blender (AnimalMeshes). Les pièces qui bougent portent leur genre et leur
-- pivot dans leur nom : "<Rôle>_<Genre>_<x>_<y>_<z>" (voir assets/models/make_animals.py), le pivot dans le
-- repère de l'animal à l'échelle 1. Genres : Tail (queue qui remue), WingL et WingR (ailes qui battent),
-- LegA et LegB (pattes qui se balancent en alternance, seulement quand l'animal marche).
-- Calme à l'arrêt, plus vif en marche (setWalking). Rien n'est animé en qualité basse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalConfig = require(Shared.Config.AnimalConfig)

local GraphicsQuality = require(script.Parent.Parent.GraphicsQuality)

local AnimalAnimator = {}

local LEG_SWING = 0.55 -- radians, en marche
local LEG_RATE = 9.4 -- 3 pas par seconde, comme les sauts d'AnimalView

type Tracked = {
	part: BasePart,
	rest: CFrame, -- repère de la pièce dans celui de l'animal
	kind: string,
	pivot: Vector3, -- dans le repère de l'animal, à sa taille
}

type Entry = {
	model: Model,
	tracked: { Tracked },
	t: number,
	walk: number, -- 0 à l'arrêt, 1 en marche (progressif)
	target: number,
}

local entries: { [Model]: Entry } = {}
local connection: RBXScriptConnection? = nil

-- Le genre et le pivot d'après le nom d'une pièce, ou nil si elle ne bouge pas.
local function parse(name: string): (string?, Vector3?)
	local _, kind, x, y, z = table.unpack(string.split(name, "_"))
	local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
	if kind and px and py and pz then
		return kind, Vector3.new(px, py, pz)
	end
	return nil, nil
end

local function angle(kind: string, t: number, walk: number): (Vector3, number)
	if kind == "Tail" then
		return Vector3.yAxis, (0.22 + 0.22 * walk) * math.sin(t * (4 + 5 * walk))
	elseif kind == "WingR" or kind == "WingL" then
		local flap = (0.12 + 0.5 * walk) * math.sin(t * (3 + 7 * walk))
		return Vector3.zAxis, if kind == "WingR" then flap else -flap
	end
	-- Pattes : diagonales ensemble.
	local phase = if kind == "LegA" then 0 else math.pi
	return Vector3.xAxis, LEG_SWING * walk * math.sin(t * LEG_RATE + phase)
end

local function step(dt: number)
	if GraphicsQuality.low() then
		return
	end
	local alive = 0
	for model, entry in entries do
		if not model.Parent then
			entries[model] = nil
			continue
		end
		alive += 1
		entry.walk += (entry.target - entry.walk) * math.min(1, dt * 8)
		entry.t += dt
		local pivot = model:GetPivot()
		for _, item in entry.tracked do
			local axis, radians = angle(item.kind, entry.t, entry.walk)
			item.part.CFrame = pivot * CFrame.new(item.pivot) * CFrame.fromAxisAngle(axis, radians) * CFrame.new(-item.pivot) * item.rest
		end
	end
	if alive == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Anime `model` (construit à l'origine par AnimalModels) s'il vient de AnimalMeshes ; rien pour les blocs.
function AnimalAnimator.attach(model: Model, species: string)
	local look = AnimalConfig.Looks[species]
	if not look then
		return
	end
	local tracked: { Tracked } = {}
	local pivot = model:GetPivot()
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local kind, at = parse(child.Name)
			if kind and at then
				table.insert(tracked, { part = child, rest = pivot:ToObjectSpace(child.CFrame), kind = kind, pivot = at * look.Size })
			end
		end
	end
	if #tracked == 0 then
		return
	end
	entries[model] = { model = model, tracked = tracked, t = math.random() * 10, walk = 0, target = 0 }
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

-- L'animal marche (true) ou attend (false).
function AnimalAnimator.setWalking(model: Model, walking: boolean)
	local entry = entries[model]
	if entry then
		entry.target = if walking then 1 else 0
	end
end

return AnimalAnimator
