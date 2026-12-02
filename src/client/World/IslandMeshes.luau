--!strict
-- Chantier 9 : le décor de l'île (et l'anneau de retour des observatoires) en 3D. Le serveur
-- laisse dans chaque objet une « Dress » (Build.dress) : le modèle à poser, son repère, son
-- échelle et la couleur de chaque rôle. Si le modèle est chargé, on le pose et on cache les blocs
-- qu'il remplace (marqués par Build.block, ils gardent leurs collisions) ; sinon, les blocs restent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeshKit = require(script.Parent.MeshKit)

local IslandMeshes = {}

local GREY = Color3.fromRGB(128, 128, 128)

-- Pose l'objet d'une Dress ; false si son modèle n'est pas (encore) chargé.
local function dress(item: Configuration): boolean
	local folder = item:GetAttribute("Folder") or "IslandMeshes"
	local name = item:GetAttribute("Mesh")
	local pivot = item:GetAttribute("Pivot")
	local scale = item:GetAttribute("Scale")
	local holder = item.Parent
	if typeof(folder) ~= "string" or typeof(name) ~= "string" or typeof(pivot) ~= "CFrame" or not holder then
		return true -- mal formée : les blocs restent
	end
	local template = MeshKit.template(folder, name)
	if not template then
		return false
	end
	MeshKit.copy(template, holder, pivot, function(role: string): MeshKit.Style
		local color = item:GetAttribute(`Color_{role}`)
		return {
			color = if typeof(color) == "Color3" then color else GREY,
			neon = item:GetAttribute(`Neon_{role}`) == true,
		}
	end, nil, if typeof(scale) == "number" then scale else 1)
	for _, part in holder:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("Block") == name then
			part.Transparency = 1
		end
	end
	return true
end

local started = false

function IslandMeshes.start()
	if started then
		return
	end
	started = true
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local roots: { Instance } = { workspace:WaitForChild("Island") }
	local observatories = workspace:FindFirstChild("Observatories")
	if observatories then
		table.insert(roots, observatories)
	end
	local waiting: { Configuration } = {}
	for _, root in roots do
		for _, item in root:GetDescendants() do
			if item:IsA("Configuration") and item.Name == "Dress" and not dress(item) then
				table.insert(waiting, item)
			end
		end
	end
	if #waiting == 0 then
		return
	end
	-- Des modèles arrivent après nous : on réessaie à chaque famille rangée par le serveur.
	local connection: RBXScriptConnection
	connection = ReplicatedStorage.ChildAdded:Connect(function()
		for index = #waiting, 1, -1 do
			if dress(waiting[index]) then
				table.remove(waiting, index)
			end
		end
		if #waiting == 0 then
			connection:Disconnect()
		end
	end)
end

return IslandMeshes
