--!strict
-- Chantier 9 : les créatures modélisées par Blender (assets/models/make_creatures.py), envoyées
-- sur Roblox en un seul modèle (CreatureConfig.MeshAsset). Le serveur le charge au démarrage,
-- remet chaque créature à l'origine (tournée vers -Z, sol à y = 0, comme CreatureModels) et la
-- range dans ReplicatedStorage.CreatureMeshes. Les clients en font des copies
-- (World/CreatureMeshes) ; sans ce dossier, ils gardent les créatures en blocs.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared.Config.CreatureConfig)

local CreatureMeshLoader = {}

local function marker(source: Instance, kind: string, role: string): BasePart?
	local part = source:FindFirstChild(`{kind}_{role}`, true)
	return if part and part:IsA("BasePart") then part else nil
end

-- Le demi-tour (ou autre) qu'a fait l'import : les yeux du papillon doivent regarder vers -Z,
-- et son aile droite rester à +X (sinon le modèle serait retourné comme dans un miroir).
local function findTurn(root: Instance): CFrame?
	local source = root:FindFirstChild("butterfly", true)
	if not source then
		return nil
	end
	local origin, eyes, wing = marker(source, "butterfly", "Origin"), marker(source, "butterfly", "EyeWhite"), marker(source, "butterfly", "Wing_R")
	if not (origin and eyes and wing) then
		return nil
	end
	local ahead = (eyes.Position - origin.Position) * Vector3.new(1, 0, 1)
	if ahead.Magnitude < 1e-3 then
		return nil
	end
	local turn = CFrame.lookAt(Vector3.zero, ahead):Inverse()
	if turn:VectorToWorldSpace(wing.Position - origin.Position).X <= 0 then
		return nil
	end
	return turn
end

-- Une créature : chaque pièce prend le nom de son rôle ("Body", "Wing_R"...).
local function tidy(source: Instance, kind: string, turn: CFrame): Model?
	local origin = marker(source, kind, "Origin")
	if not origin then
		return nil
	end
	local shift = turn * CFrame.new(-origin.Position)
	local model = Instance.new("Model")
	model.Name = kind
	for _, item in source:GetDescendants() do
		if item:IsA("MeshPart") and item ~= origin then
			local part = item:Clone()
			part:ClearAllChildren()
			part.Name = string.sub(item.Name, #kind + 2)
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

local function load()
	local ok, root = pcall(InsertService.LoadAsset, InsertService, CreatureConfig.MeshAsset)
	if not ok then
		warn("Créatures 3D : chargement impossible, elles restent en blocs.", root)
		return
	end
	local turn = findTurn(root)
	if not turn then
		warn("Créatures 3D : modèle inattendu, elles restent en blocs.")
		root:Destroy()
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "CreatureMeshes"
	for _, source in root:GetDescendants() do
		if source:IsA("Model") and source:FindFirstChild(`{source.Name}_Origin`, true) then
			local model = tidy(source, source.Name, turn)
			if model then
				model.Parent = folder
			end
		end
	end
	root:Destroy()
	folder.Parent = ReplicatedStorage
end

-- Attend le chargement (au plus WAIT secondes) avant que le serveur ne s'ouvre aux joueurs :
-- leurs premières créatures sont alors déjà en 3D.
local WAIT = 6

function CreatureMeshLoader.start()
	if CreatureConfig.MeshAsset == 0 then
		return
	end
	local done = false
	task.spawn(function()
		load()
		done = true
	end)
	local start = os.clock()
	while not done and os.clock() - start < WAIT do
		task.wait(0.1)
	end
end

return CreatureMeshLoader
