--!strict
-- Qualité de l'affichage (haute ou basse) : choix gardé par type d'appareil, basse par défaut
-- sur un appareil tactile, choix vérifié par le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerData = require(Shared.Game.PlayerData)
local Quality = require(Shared.Game.Quality)

local Harness = require(script.Parent.Harness)
local Helpers = require(script.Parent.Helpers)
local check = Harness.check

local suite = Harness.suite("Qualité de l'affichage")

suite:test("basse par défaut sur téléphone, haute sur ordinateur, le choix gardé l'emporte", function()
	check(Quality.resolve({}, "touch") == "low", "téléphone sans choix")
	check(Quality.resolve({}, "computer") == "high", "ordinateur sans choix")
	check(Quality.resolve(nil, "touch") == "low", "sans réglage du tout")
	local saved = { touch = "high", computer = "low" }
	check(Quality.resolve(saved, "touch") == "high", "choix du téléphone")
	check(Quality.resolve(saved, "computer") == "low", "choix de l'ordinateur")
	check(Quality.resolve({ touch = "ultra" }, "touch") == "low", "niveau inconnu gardé")
end)

suite:test("le serveur garde un choix par appareil et refuse le reste", function()
	local sim = Helpers.newSim()
	check(next(sim.data.quality) == nil, "nouvelle partie sans choix")
	check(sim:setQuality("touch", "high"), "choix refusé")
	check(sim:setQuality("computer", "low"), "choix refusé")
	check(sim.data.quality.touch == "high" and sim.data.quality.computer == "low", "choix mal gardés")
	check(not sim:setQuality("console", "low"), "appareil inconnu accepté")
	check(not sim:setQuality("touch", "ultra"), "niveau inconnu accepté")
	check(not sim:setQuality("touch", 3), "nombre accepté")
	check(not sim:setQuality(nil, nil), "rien accepté")
	check(sim.data.quality.touch == "high", "choix écrasé par un refus")
end)

suite:test("une ancienne sauvegarde reçoit un réglage vide", function()
	local data = PlayerData.template()
	;(data :: any).quality = nil
	PlayerData.migrate(data)
	check(type(data.quality) == "table" and next(data.quality) == nil, "réglage manquant")
end)

suite:test("son : musique et bruitages coupés ou remis, le reste refusé", function()
	local sim = Helpers.newSim()
	check(next(sim.data.muted) == nil, "nouvelle partie avec un son coupé")
	check(sim:setMuted("music", true), "musique pas coupée")
	check(sim:setMuted("effects", true), "bruitages pas coupés")
	check(sim.data.muted.music == true and sim.data.muted.effects == true, "réglage mal gardé")
	check(sim:setMuted("music", false), "musique pas remise")
	check(sim.data.muted.music == nil, "musique encore coupée")
	check(not sim:setMuted("voices", true), "sorte inconnue acceptée")
	check(not sim:setMuted("effects", "oui"), "texte accepté")
	check(not sim:setMuted(nil, nil), "rien accepté")
	check(sim.data.muted.effects == true, "réglage écrasé par un refus")
	local old = PlayerData.template()
	;(old :: any).muted = nil
	PlayerData.migrate(old)
	check(type(old.muted) == "table" and next(old.muted) == nil, "ancienne sauvegarde sans réglage")
end)

suite:test("observatoire en qualité basse : de plus grandes tuiles", function()
	check(Quality.observatoryEdge(20, false) == 20, "qualité haute changée")
	check(Quality.observatoryEdge(20, true) == Quality.ObservatoryEdgeLow, "qualité basse")
	check(Quality.observatoryEdge(4, true) == 4, "plus de tuiles que la planète")
end)

return suite
