--!strict
-- Chantier 9 : les objets modélisés par Blender (scripts dans assets/models), envoyés sur Roblox
-- un modèle par famille (MeshConfig). Le serveur les charge au démarrage, remet chaque objet à
-- l'origine (tourné vers -Z, sol à y = 0) et le range dans ReplicatedStorage, un dossier par
-- famille. Les clients en font des copies (World/MeshKit) ; sans dossier, ils gardent les blocs.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MeshConfig = require(Shared.Config.MeshConfig)

local MeshLoader = {}

-- Attente au plus (secondes) avant que le serveur ne s'ouvre aux joueurs : leurs premiers objets
-- sont alors déjà en 3D.
local WAIT = 6

local function marker(source: Instance, name: string, role: string): BasePart?
	local part = source:FindFirstChild(`{name}_{role}`, true)
	return if part and part:IsA("BasePart") then part else nil
end

-- Le demi-tour (ou autre) qu'a fait l'import, d'après la boussole de la famille ; nil si elle
-- manque ou si le modèle est retourné comme dans un miroir.
local function findTurn(root: Instance, family: MeshConfig.Family): CFrame?
	local compass = family.Compass
	local source = root:FindFirstChild(compass.Model, true)
	if not source then
		return nil
	end
	local origin = marker(source, compass.Model, "Origin")
	local front = marker(source, compass.Model, compass.Front)
	local right = marker(source, compass.Model, compass.Right)
	if not (origin and front and right) then
		return nil
	end
	local ahead = (front.Position - origin.Position) * Vector3.new(1, 0, 1)
	if ahead.Magnitude < 1e-3 then
		return nil
	end
	local turn = CFrame.lookAt(Vector3.zero, ahead):Inverse()
	if turn:VectorToWorldSpace(right.Position - origin.Position).X <= 0 then
		return nil
	end
	return turn
end

-- Un objet : chaque pièce prend le nom de son rôle ("Body", "Wing_R"...).
local function tidy(source: Instance, name: string, turn: CFrame): Model?
	local origin = marker(source, name, "Origin")
	if not origin then
		return nil
	end
	local shift = turn * CFrame.new(-origin.Position)
	local model = Instance.new("Model")
	model.Name = name
	for _, item in source:GetDescendants() do
		if item:IsA("MeshPart") and item ~= origin then
			local part = item:Clone()
			part:ClearAllChildren()
			part.Name = string.sub(item.Name, #name + 2)
			part.CFrame = shift * item.CFrame
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Parent = model
		end
	end
	return if #model:GetChildren() > 0 then model else nil
end

local function load(key: string, family: MeshConfig.Family)
	local ok, root = pcall(InsertService.LoadAsset, InsertService, family.Asset)
	if not ok then
		warn(`Objets 3D ({key}) : chargement impossible, ils restent en blocs.`, root)
		return
	end
	local turn = findTurn(root, family)
	if not turn then
		warn(`Objets 3D ({key}) : modèle inattendu, ils restent en blocs.`)
		root:Destroy()
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = family.Folder
	for _, source in root:GetDescendants() do
		if source:IsA("Model") and source.Name ~= "compass" and source:FindFirstChild(`{source.Name}_Origin`, true) then
			local model = tidy(source, source.Name, turn)
			if model then
				model.Parent = folder
			end
		end
	end
	root:Destroy()
	folder.Parent = ReplicatedStorage
end

function MeshLoader.start()
	local pending = 0
	for key, family in MeshConfig do
		if family.Asset ~= 0 then
			pending += 1
			task.spawn(function()
				load(key, family)
				pending -= 1
			end)
		end
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < WAIT do
		task.wait(0.1)
	end
end

return MeshLoader
