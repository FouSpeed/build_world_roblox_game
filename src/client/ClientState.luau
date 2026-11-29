--!strict
-- Copie locale de la partie du joueur, telle que le serveur l'envoie. Les noms de champs
-- sont ceux des données sauvegardées : Economy calcule les mêmes prix des deux côtés.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Game.Economy)
local PlayerData = require(Shared.Game.PlayerData)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action") :: RemoteEvent
local updateRemote = remotes:WaitForChild("Update") :: RemoteEvent

local READY_RETRY = 1.5

export type Listeners = {
	snapshot: (snapshot: any) -> (),
	economy: () -> (),
	machines: () -> (),
	trees: () -> (),
	inventory: () -> (),
	animals: (animals: { any }) -> (),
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
	restricted = true, -- tant que le serveur n'a rien dit, aucun tirage n'est proposé
	-- La planète terminée où se trouve le joueur, nil sinon.
	visit = nil :: { planet: number, trees: { PlayerData.Tree } }?,
	-- Les planètes terminées vues de l'observatoire, et l'heure (os.clock) de leur réception.
	observatory = {} :: { { planet: number, trees: { PlayerData.Tree }, waiting: number } },
	observatoryAt = 0,
}

local clockReceived = os.clock()

function ClientState.send(action: string, first: any?, second: any?)
	actionRemote:FireServer(action, first, second)
end

-- L'horloge des arbres, qui avance entre deux nouvelles du serveur.
function ClientState.clock(): number
	local elapsed = os.clock() - clockReceived
	return ClientState.data.clock + elapsed * Economy.growthSpeed(ClientState.data)
end

-- La planète où le joueur plante et ses arbres : celle qu'il visite, sinon celle en cours.
function ClientState.plot(): (number, { PlayerData.Tree })
	local visit = ClientState.visit
	if visit then
		return visit.planet, visit.trees
	end
	return ClientState.data.planet, ClientState.data.trees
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
	if values.clock then
		clockReceived = os.clock()
	end
end

local function applyObservatory(planets: any)
	if planets then
		ClientState.observatory = planets
		ClientState.observatoryAt = os.clock()
	end
end

local function applyInventory(inventory: any)
	local data = ClientState.data :: any
	for key, value in inventory do
		data[key] = value
	end
end

function ClientState.connect(listeners: Listeners)
	updateRemote.OnClientEvent:Connect(function(message: any)
		if message.snapshot then
			local snapshot = message.snapshot
			applyEconomy(snapshot.economy)
			applyInventory(snapshot.inventory)
			ClientState.data.machines = snapshot.machines
			ClientState.data.trees = snapshot.trees
			local visit = snapshot.visit
			ClientState.visit = if visit then { planet = visit.planet, trees = visit.trees } else nil
			ClientState.restricted = snapshot.restricted
			ClientState.slot = snapshot.slot
			ClientState.zone = snapshot.zone
			ClientState.ready = true
			applyObservatory(snapshot.observatory)
			listeners.snapshot(snapshot)
		end
		if not ClientState.ready then
			return
		end
		if message.economy then
			applyEconomy(message.economy)
		end
		if message.inventory then
			applyInventory(message.inventory)
			listeners.inventory()
		end
		if message.machines then
			ClientState.data.machines = message.machines
			listeners.machines()
		end
		if message.trees then
			local visit = ClientState.visit
			if visit then
				visit.trees = message.trees
			else
				ClientState.data.trees = message.trees
			end
			listeners.trees()
		end
		if message.animals then
			listeners.animals(message.animals)
		end
		for _, event in message.events or {} do
			listeners.event(event)
		end
		if message.economy then
			listeners.economy()
		end
		if message.zone then
			applyObservatory(message.observatory)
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
