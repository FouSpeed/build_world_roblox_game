--!strict
-- Sur l'île, le meilleur animal de chaque joueur le suit en sautillant, à côté de lui. Le
-- serveur dit lequel (attribut « Pet » du joueur) ; chaque client les dessine tous.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerData = require(Shared.Game.PlayerData)

local AnimalAnimator = require(script.Parent.AnimalAnimator)
local AnimalModels = require(script.Parent.AnimalModels)

local SIDE = 3 -- studs à droite du joueur
local BEHIND = 3.5 -- studs derrière lui
local CATCH_UP = 6 -- plus c'est grand, plus il le rattrape vite
local TURN = 10 -- vitesse à laquelle il se tourne
local TOO_FAR = 40 -- au-delà (téléportation), il réapparaît tout de suite à côté
local MOVING = 0.6 -- en dessous de cet écart, il ne bouge plus
local HOP_HEIGHT = 0.45
local HOPS_PER_SECOND = 3

type Pet = {
	key: string,
	model: Model,
	position: Vector3,
	heading: Vector3,
	elapsed: number,
}

export type PetFollowers = {
	update: (self: PetFollowers, dt: number) -> (),
}

local PetFollowers = {}

-- Ce que voit le joueur `player` sur l'île : la clé de son animal, et sa racine.
local function follow(player: Player): (string?, BasePart?)
	local key = player:GetAttribute("Pet")
	if type(key) ~= "string" or key == "" or player:GetAttribute("Zone") ~= "island" then
		return nil, nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return nil, nil
	end
	return key, root
end

function PetFollowers.new(): PetFollowers
	local folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	local pets: { [Player]: Pet } = {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include

	local function remove(player: Player)
		local pet = pets[player]
		if pet then
			pet.model:Destroy()
			pets[player] = nil
		end
	end

	-- Le sol de l'île sous `point` (le personnage lui-même est ignoré).
	local function ground(point: Vector3, fallback: number): number
		local island = workspace:FindFirstChild("Island")
		if not island then
			return fallback
		end
		params.FilterDescendantsInstances = { island }
		local hit = workspace:Raycast(point + Vector3.yAxis * 6, Vector3.yAxis * -30, params)
		return if hit then hit.Position.Y else fallback
	end

	local function place(player: Player, key: string, root: BasePart, dt: number)
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 1e-3 then flat.Unit else -Vector3.zAxis
		local right = flat:Cross(Vector3.yAxis)
		local spot = root.Position + right * SIDE - flat * BEHIND
		-- Sans sol trouvé : à hauteur des pieds.
		local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		local feet = root.Position.Y - root.Size.Y / 2 - (if humanoid then humanoid.HipHeight else 2)
		local target = Vector3.new(spot.X, ground(spot, feet), spot.Z)

		local pet = pets[player]
		if pet and pet.key ~= key then
			remove(player)
			pet = nil
		end
		if not pet then
			local species, stars = PlayerData.parseAnimal(key)
			local model = AnimalModels.build(species, stars)
			AnimalAnimator.attach(model, species)
			model.Parent = folder
			pet = { key = key, model = model, position = target, heading = flat, elapsed = 0 }
			pets[player] = pet
		end
		local current = pet :: Pet

		local offset = target - current.position
		if offset.Magnitude > TOO_FAR then
			current.position = target
		else
			current.position += offset * (1 - math.exp(-CATCH_UP * dt))
		end
		local walk = Vector3.new(offset.X, 0, offset.Z)
		local hop = 0
		if walk.Magnitude > MOVING then
			current.heading = current.heading:Lerp(walk.Unit, math.min(1, TURN * dt))
			current.elapsed += dt
			hop = math.abs(math.sin(current.elapsed * HOPS_PER_SECOND * math.pi)) * HOP_HEIGHT
		else
			-- Arrêté : il regarde dans le même sens que son joueur.
			current.heading = current.heading:Lerp(flat, math.min(1, TURN * dt))
			current.elapsed = 0
		end
		AnimalAnimator.setWalking(current.model, walk.Magnitude > MOVING)
		local heading = Vector3.new(current.heading.X, 0, current.heading.Z)
		if heading.Magnitude < 1e-3 then
			heading = flat
		end
		local position = current.position
		current.model:PivotTo(CFrame.lookAt(position, position + heading) * CFrame.new(0, hop, 0))
	end

	return {
		update = function(_, dt: number)
			for player in pets do
				if player.Parent == nil then
					remove(player)
				end
			end
			for _, player in Players:GetPlayers() do
				local key, root = follow(player)
				if key and root then
					place(player, key, root, dt)
				else
					remove(player)
				end
			end
		end,
	}
end

return PetFollowers
