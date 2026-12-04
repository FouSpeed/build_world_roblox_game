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

-- Chez un autre joueur, en visite : ce que le serveur montre de sa partie. `data` ne
-- contient que ce qui sert à afficher les mêmes textes que chez lui.
export type Guest = {
	slot: number,
	owner: string,
	place: string, -- "planet" ou "observatory"
	data: PlayerData.Data,
	visit: { planet: number, trees: { PlayerData.Tree } }?,
	placed: number,
	observatory: { { planet: number, trees: { PlayerData.Tree } } },
	observatoryAt: number,
	clockAt: number, -- heure (os.clock) de la dernière horloge reçue
}

export type Listeners = {
	-- Visite : tout redessiner, ou seulement ce qui a changé.
	guestImage: (image: any) -> (),
	guestNews: (news: any) -> (),
	snapshot: (snapshot: any) -> (),
	economy: () -> (),
	machines: () -> (),
	trees: () -> (),
	inventory: () -> (),
	animals: (animals: { any }) -> (),
	zone: (zone: string) -> (),
	event: (event: any) -> (),
	comets: (message: any) -> (), -- pluie de comètes : phase, comètes ajoutées ou attrapées
	friends: (names: { string }) -> (), -- amis présents sur le serveur (bonus d'amis)
	traveler: (message: any) -> (), -- voyageur du ciel : départ, ou bonus reçu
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
	observatory = {} :: { { planet: number, trees: { PlayerData.Tree } } },
	observatoryAt = 0,
	guest = nil :: Guest?, -- nil quand le joueur n'est en visite chez personne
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

-- L'horloge des arbres de celui qu'on visite.
function ClientState.guestClock(guest: Guest): number
	return guest.data.clock + (os.clock() - guest.clockAt) * Economy.growthSpeed(guest.data)
end

local function applyGuest(news: any, listeners: Listeners)
	local image = news.image
	if image then
		local data = PlayerData.template()
		for key, value in image.data do
			(data :: any)[key] = value
		end
		data.trees = image.trees
		data.machines = image.machines
		local visit = image.visit
		ClientState.guest = {
			slot = image.slot,
			owner = image.owner,
			place = image.place,
			data = data,
			visit = if visit then { planet = visit.planet, trees = visit.trees } else nil,
			placed = image.placed,
			observatory = image.observatory or {},
			observatoryAt = os.clock(),
			clockAt = os.clock(),
		}
		listeners.guestImage(image)
		return
	end
	local guest = ClientState.guest
	if not guest then
		return
	end
	for key, value in news.data or {} do
		(guest.data :: any)[key] = value
	end
	if news.clock then
		guest.data.clock = news.clock
		guest.clockAt = os.clock()
	end
	if news.placed then
		guest.placed = news.placed
	end
	if news.machines then
		guest.data.machines = news.machines
	end
	if news.trees then
		local visit = guest.visit
		if visit then
			visit.trees = news.trees
		else
			guest.data.trees = news.trees
		end
	end
	listeners.guestNews(news)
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
			if snapshot.zone ~= "guest" then
				ClientState.guest = nil -- une renaissance ramène chez soi
			end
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
		if message.comets then
			listeners.comets(message.comets)
		end
		if message.traveler then
			listeners.traveler(message.traveler)
		end
		if message.friends then
			listeners.friends(message.friends)
		end
		if message.economy then
			listeners.economy()
		end
		if message.zone then
			applyObservatory(message.observatory)
			ClientState.zone = message.zone
			if message.zone ~= "guest" then
				ClientState.guest = nil
			end
		end
		-- Une nouvelle partie trop tard, la visite finie, est ignorée.
		if message.guest and ClientState.zone == "guest" then
			applyGuest(message.guest, listeners)
		end
		if message.zone then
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
