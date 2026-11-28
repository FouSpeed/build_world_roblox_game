--!strict
-- Ce que chaque joueur ajoute à l'île : panneaux dans sa langue, portail personnel mis en
-- évidence et bouton d'action près du marchand.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local Locale = require(Shared.Locale)

local Shapes = require(script.Parent.Shapes)

local OWN_VEIL = Color3.fromRGB(90, 255, 170)

local IslandView = {}

function IslandView.setup(ownSlot: number, openShop: () -> ())
	local island = workspace:WaitForChild("Island")
	local board = ReplicatedStorage:WaitForChild("PlanetBoard")

	local merchant = island:WaitForChild("Merchant")
	local merchantSign = merchant:WaitForChild("Sign") :: BasePart
	Shapes.sign(merchantSign, Locale.text("sign.merchant"), 11, 250)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Locale.text("sign.merchant")
	prompt.ActionText = Locale.text("prompt.shop")
	prompt.MaxActivationDistance = GameConfig.Reach.Merchant
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = merchant:WaitForChild("Counter")
	prompt.Triggered:Connect(openShop)

	for slot = 1, WorldConfig.SlotCount do
		local portal = island:WaitForChild(`Portal{slot}`)
		local sign = portal:WaitForChild("Sign") :: BasePart
		local label = Shapes.sign(sign, "", 9, 160)
		local entry = board:WaitForChild(`Slot{slot}`)
		local function refresh()
			local name = entry:GetAttribute("OwnerName")
			if slot == ownSlot then
				label.Text = Locale.text("sign.myPlanet")
				label.TextColor3 = OWN_VEIL
			elseif name and name ~= "" then
				label.Text = Locale.text("sign.playerPlanet", { name = name })
			else
				label.Text = Locale.text("sign.free")
			end
		end
		entry:GetAttributeChangedSignal("OwnerName"):Connect(refresh)
		refresh()
		if slot == ownSlot then
			local veil = portal:WaitForChild("Veil") :: BasePart
			veil.Color = OWN_VEIL
			veil.Transparency = 0.3
		end
	end
end

-- Endroit où arrive le joueur quand il vient de sa planète : devant son portail.
function IslandView.arrival(ownSlot: number): CFrame
	local portal = WorldConfig.portalCFrame(ownSlot)
	-- Assez loin du portail pour que la caméra, derrière le joueur, ne soit pas dedans.
	local position = (portal * CFrame.new(0, 3.5, -20)).Position
	return CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
end

return IslandView
