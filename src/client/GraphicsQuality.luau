--!strict
-- Qualité de l'affichage sur cet appareil (voir Quality) : le choix gardé dans la partie pour
-- ce type d'appareil, sinon celui par défaut. Un changement (bouton, ou réglage renvoyé par le
-- serveur) est appliqué tout de suite par les dessins qui écoutent `changed`.

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Quality = require(Shared.Game.Quality)

local ClientState = require(script.Parent.ClientState)

local GraphicsQuality = {}

local changed = Instance.new("BindableEvent")
GraphicsQuality.changed = changed.Event

-- "touch" : téléphone ou tablette, sans clavier ; "computer" sinon.
function GraphicsQuality.device(): string
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "computer"
end

function GraphicsQuality.level(): string
	return Quality.resolve(ClientState.data.quality, GraphicsQuality.device())
end

function GraphicsQuality.low(): boolean
	return GraphicsQuality.level() == "low"
end

local applied = GraphicsQuality.level()

-- À appeler quand le réglage reçu du serveur a pu changer.
function GraphicsQuality.refresh()
	local level = GraphicsQuality.level()
	if level ~= applied then
		applied = level
		changed:Fire()
	end
end

-- Choix du joueur : appliqué tout de suite, sans attendre la réponse du serveur.
function GraphicsQuality.set(level: string)
	if not Quality.isLevel(level) then
		return
	end
	local device = GraphicsQuality.device()
	ClientState.data.quality[device] = level
	ClientState.send("setQuality", device, level)
	GraphicsQuality.refresh()
end

return GraphicsQuality
