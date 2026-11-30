--!strict
-- Ce que chaque joueur ajoute à l'île : panneaux dans sa langue, portail personnel mis en
-- évidence, portails fermés grisés et bouton d'action près du marchand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldConfig = require(Shared.Config.WorldConfig)
local Guests = require(Shared.Game.Guests)
local Locale = require(Shared.Locale)

local Shapes = require(script.Parent.Shapes)

local OWN_VEIL = Color3.fromRGB(90, 255, 170)
local CLOSED_VEIL = Color3.fromRGB(105, 105, 112)
local CLOSED_TRANSPARENCY = 0.1

local IslandView = {}

-- Le panneau et le bouton d'action d'un marchand de l'île.
local function merchant(island: Instance, name: string, textKey: string, open: () -> ())
	local model = island:WaitForChild(name)
	local sign = model:WaitForChild("Sign") :: BasePart
	Shapes.sign(sign, Locale.text(textKey), 11, 250)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Locale.text(textKey)
	prompt.ActionText = Locale.text("prompt.shop")
	prompt.MaxActivationDistance = GameConfig.Reach.Merchant
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = model:WaitForChild("Counter")
	prompt.Triggered:Connect(open)
end

function IslandView.setup(ownSlot: number, openShop: () -> (), openPlanetShop: () -> (), openAltar: () -> ())
	local island = workspace:WaitForChild("Island")
	local board = ReplicatedStorage:WaitForChild("PlanetBoard")

	merchant(island, "Merchant", "sign.merchant", openShop)
	merchant(island, "PlanetMerchant", "sign.planetMerchant", openPlanetShop)
	merchant(island, "Altar", "sign.altar", openAltar)

	local localPlayer = Players.LocalPlayer
	for slot = 1, WorldConfig.SlotCount do
		local portal = island:WaitForChild(`Portal{slot}`)
		local sign = portal:WaitForChild("Sign") :: BasePart
		local label = Shapes.sign(sign, "", 9, 160)
		local entry = board:WaitForChild(`Slot{slot}`)
		local veil = portal:WaitForChild("Veil") :: BasePart
		local openColor, openTransparency = veil.Color, veil.Transparency
		local function refresh()
			local name = entry:GetAttribute("OwnerName")
			local closed = false
			if slot == ownSlot then
				label.Text = Locale.text("sign.myPlanet")
				label.TextColor3 = OWN_VEIL
				return
			elseif name and name ~= "" then
				closed = not Guests.isOpen(localPlayer:GetAttribute("Doors"), slot)
				label.Text = Locale.text(if closed then "sign.closedPlanet" else "sign.playerPlanet", { name = name })
			else
				label.Text = Locale.text("sign.free")
			end
			veil.Color = if closed then CLOSED_VEIL else openColor
			veil.Transparency = if closed then CLOSED_TRANSPARENCY else openTransparency
		end
		entry:GetAttributeChangedSignal("OwnerName"):Connect(refresh)
		localPlayer:GetAttributeChangedSignal("Doors"):Connect(refresh)
		if slot == ownSlot then
			veil.Color = OWN_VEIL
			veil.Transparency = 0.3
		end
		refresh()
	end
end

-- Endroit où arrive le joueur quand il vient d'une planète : devant le portail de cet
-- emplacement, le sien ou celui qu'il vient de visiter.
function IslandView.arrival(slot: number): CFrame
	local portal = WorldConfig.portalCFrame(slot)
	-- Assez loin du portail pour que la caméra, derrière le joueur, ne soit pas dedans.
	local position = (portal * CFrame.new(0, 3.5, -20)).Position
	return CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
end

-- Au retour de l'observatoire : devant son portail.
function IslandView.observatoryArrival(): CFrame
	local portal = WorldConfig.observatoryPortalCFrame()
	local position = (portal * CFrame.new(0, 3.5, -18)).Position
	return CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
end

return IslandView
