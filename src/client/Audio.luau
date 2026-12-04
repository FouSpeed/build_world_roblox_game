--!strict
-- Sons du jeu : un bruitage par action et une musique de fond calme. Deux origines :
-- - la bibliothèque gratuite de Roblox (Pro Sound Effects, APM Music), utilisable par tout jeu ;
-- - nos propres sons, fabriqués par `assets/sounds/make_sounds.py` puis envoyés sur Roblox
--   (numéro à 0 tant qu'ils ne sont pas envoyés : le son est alors simplement muet).
-- Joués sur cet écran seulement ; chacun peut être coupé dans les Paramètres (réglage `muted`).

local SoundService = game:GetService("SoundService")

local ClientState = require(script.Parent.ClientState)

local Audio = {}

type Effect = { id: number, volume: number, gap: number? }

-- `gap` : temps minimum entre deux fois le même son (une pluie d'attrapes reste agréable).
local EFFECTS: { [string]: Effect } = {
	click = { id = 9119717523, volume = 0.35, gap = 0.06 }, -- bouton
	pop = { id = 9112872058, volume = 0.6, gap = 0.08 }, -- créature, comète, éclosion
	rare = { id = 1840076509, volume = 0.55 }, -- animal rare et mieux, relique, arbre épique
	done = { id = 9048749902, volume = 0.6 }, -- planète terminée
	launch = { id = 9126010351, volume = 0.7 }, -- décollage
	arrival = { id = 1848281810, volume = 0.5 }, -- nouvelle planète, rebirth
	place = { id = 9120871244, volume = 0.45 }, -- machine ou relique posée
	pickup = { id = 9125715783, volume = 0.5 }, -- objet ramassé ou retiré, animal au repos
	plant = { id = 9114083746, volume = 0.5, gap = 0.1 }, -- graine ou arbre planté
	hatch = { id = 9113959343, volume = 0.55 }, -- œuf qui éclot
	knock = { id = 9117482548, volume = 0.6 }, -- l'œuf qui se balance
	crack = { id = 9117458008, volume = 0.45 }, -- la coquille se fissure
	-- Nos sons (assets/sounds) :
	buy = { id = 95293031785153, volume = 0.45, gap = 0.08 }, -- achat réussi
	upgrade = { id = 132252781949270, volume = 0.45, gap = 0.1 }, -- amélioration, compétence
	equip = { id = 106030305066057, volume = 0.5 }, -- animal mis au travail
	fuse = { id = 101868183522774, volume = 0.5 }, -- fusion d'animaux
	teleport = { id = 72885163151387, volume = 0.4 }, -- voyage vers un autre lieu
	error = { id = 107797628901903, volume = 0.4, gap = 0.4 }, -- action refusée
	collect = { id = 108376291224645, volume = 0.3, gap = 0.04 }, -- feuille ramassée
	seedDrop = { id = 127346606683389, volume = 0.4 }, -- graine tombée du ciel
}
local MUSIC_ID = 106345640140355 -- « Soothing Cosmic Drift »
local MUSIC_VOLUME = 0.22

local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Parent = SoundService
local templates: { [string]: Sound } = {}
for key, effect in EFFECTS do
	if effect.id == 0 then
		continue -- pas encore envoyé sur Roblox
	end
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = `rbxassetid://{effect.id}`
	sound.Volume = effect.volume
	sound.SoundGroup = group
	sound.Parent = group
	templates[key] = sound
end

local music = Instance.new("Sound")
music.Name = "Music"
music.SoundId = `rbxassetid://{MUSIC_ID}`
music.Volume = MUSIC_VOLUME
music.Looped = true
music.Parent = SoundService

local lastPlayed: { [string]: number } = {}

local function muted(kind: string): boolean
	local settings = ClientState.data.muted
	return settings ~= nil and settings[kind] == true
end

-- Joue un bruitage ; `speed` le rend plus aigu (> 1) ou plus grave (< 1).
function Audio.play(key: string, speed: number?)
	local template = templates[key]
	if not template or muted("effects") then
		return
	end
	local now = os.clock()
	local gap = EFFECTS[key].gap or 0.2
	if now - (lastPlayed[key] or -math.huge) < gap then
		return
	end
	lastPlayed[key] = now
	local sound = template:Clone()
	sound.PlaybackSpeed = speed or 1
	sound.Parent = group
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	task.delay(8, function() -- au cas où `Ended` n'arrive pas (son pas chargé)
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

-- À appeler quand le réglage a pu changer (image du serveur, bouton des Paramètres).
function Audio.refresh()
	if muted("music") then
		if music.IsPlaying then
			music:Pause()
		end
	elseif not music.IsPlaying then
		if music.TimePosition > 0 then
			music:Resume()
		else
			music:Play()
		end
	end
end

function Audio.muted(kind: string): boolean
	return muted(kind)
end

-- Choix du joueur : appliqué tout de suite, sans attendre la réponse du serveur.
function Audio.setMuted(kind: string, on: boolean)
	ClientState.data.muted[kind] = if on then true else nil
	ClientState.send("setMuted", kind, on)
	Audio.refresh()
end

return Audio
