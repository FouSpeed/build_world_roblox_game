--!strict
-- Copie locale de la partie du joueur, telle que le serveur l'envoie. Les noms de champs
-- sont ceux des données sauvegardées : Economy calcule les mêmes prix des deux côtés.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerData = require(Shared.Game.PlayerData)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action") :: RemoteEvent
local updateRemote = remotes:WaitForChild("Update") :: RemoteEvent

local READY_RETRY = 1.5

export type Listeners = {
	snapshot: (snapshot: any) -> (),
	economy: () -> (),
	machines: () -> (),
	zone: (zone: string) -> (),
	event: (event: any) -> (),
}

local ClientState = {
	-- `data` ne contient que ce dont le client a besoin.
	data = PlayerData.template(),
	placed = 0,
	slot = 0,
	zone = "planet",
	ready = false,
}

function ClientState.send(action: string, first: any?, second: any?)
	actionRemote:FireServer(action, first, second)
end

local function applyEconomy(values: any)
	local data = ClientState.data :: any
	for key, value in values do
		if key == "placed" then
			ClientState.placed = value
		else
			data[key] = value
		end
	end
end

function ClientState.connect(listeners: Listeners)
	updateRemote.OnClientEvent:Connect(function(message: any)
		if message.snapshot then
			local snapshot = message.snapshot
			applyEconomy(snapshot.economy)
			ClientState.data.machines = snapshot.machines
			ClientState.data.trees = snapshot.trees
			ClientState.slot = snapshot.slot
			ClientState.zone = snapshot.zone
			ClientState.ready = true
			listeners.snapshot(snapshot)
		end
		if not ClientState.ready then
			return
		end
		if message.machines then
			ClientState.data.machines = message.machines
			listeners.machines()
		end
		for _, event in message.events or {} do
			listeners.event(event)
		end
		if message.economy then
			applyEconomy(message.economy)
			listeners.economy()
		end
		if message.zone then
			ClientState.zone = message.zone
			listeners.zone(message.zone)
		end
	end)
	-- Le serveur ignore la demande tant que la sauvegarde charge : on la répète.
	task.spawn(function()
		while not ClientState.ready do
			ClientState.send("ready")
			task.wait(READY_RETRY)
		end
	end)
end

return ClientState
