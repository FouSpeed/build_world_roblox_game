--!strict
-- Le tutoriel guide la première boucle avec une consigne courte et une flèche. L'étape
-- est décidée par le serveur ; ici on choisit quoi dire et quoi montrer selon l'endroit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LootConfig = require(Shared.Config.LootConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Economy = require(Shared.Game.Economy)
local PlayerData = require(Shared.Game.PlayerData)
local Skills = require(Shared.Game.Skills)
local Unlocks = require(Shared.Game.Unlocks)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)

-- `target` : "leaf", "composter", "ghost", "portal", "creature", "starter" sur la planète ; "islandPortal",
-- "planetMerchant", "eggStand" sur l'île. `highlight` : bouton de menu à faire clignoter.
export type Advice = { text: string?, target: string?, highlight: string? }

local Tutorial = {}

-- Vrai si le joueur a de quoi planter alors qu'il n'a encore aucun arbre issu d'une graine.
local function canPlantMore(): boolean
	local data = ClientState.data
	local trees = data.trees
	if #trees > 1 or (#trees == 1 and trees[1].kind ~= "basic") then
		return false
	end
	for _, stored in data.storedTrees do
		if PlayerData.sameHome(stored.planet, data.planet) then
			return true
		end
	end
	for _, count in data.seeds do
		if count > 0 then
			return true
		end
	end
	return false
end

-- `starter` : la dorée garantie de la première partie est sur la planète, à attraper vite.
function Tutorial.advice(starter: boolean?): Advice
	local data = ClientState.data
	local onIsland = ClientState.zone == "island"
	local step = data.tutorial

	local function advise(key: string?, target: string?, values: { [string]: any }?, highlight: string?): Advice
		return {
			text = if key then Locale.text(key, values) else nil,
			target = target,
			highlight = highlight,
		}
	end

	if starter then
		return advise("tutorial.golden", "starter")
	end
	if canPlantMore() and (#data.trees == 0 or step >= 6) then
		if onIsland then
			return advise("tutorial.home", "islandPortal")
		end
		return advise("tutorial.plant", nil, nil, "trees")
	end
	if step >= 6 then
		-- La première amélioration à la Poussière d'étoile, chez le marchand de l'île.
		if Unlocks.stardustGuide(data) then
			if onIsland then
				return advise("tutorial.stardustBuy", "planetMerchant")
			end
			return advise("tutorial.stardustGo", "portal")
		end
		-- La première fois qu'un point attend d'être dépensé.
		if next(data.skills) == nil and Skills.points(data) > 0 then
			return advise("tutorial.skills", nil, nil, "skills")
		end
		-- Le premier œuf, dès que les pièces suffisent (pas là où les tirages sont interdits).
		if data.eggsTotal == 0 and not ClientState.restricted and data.coins >= LootConfig.Tiers[1].EggPrice then
			if onIsland then
				return advise("tutorial.eggBuy", "eggStand")
			end
			return advise("tutorial.eggGo", "portal")
		end
		return advise(nil, nil)
	end
	if step <= 3 and onIsland then
		return advise("tutorial.home", "islandPortal")
	end
	if step == 1 then
		return advise("tutorial.collect", "leaf")
	elseif step == 2 then
		return advise("tutorial.deposit", "composter")
	elseif step == 3 then
		-- Tant qu'aucun bloc n'est prêt, il faut continuer à nourrir le composteur.
		if data.blocks < 1 and data.hopper == 0 then
			return advise("tutorial.collect", "leaf")
		end
		return advise("tutorial.build", "ghost")
	elseif step == 4 then
		-- La première amélioration du composteur, sur le panneau du ciel de la planète.
		local level = 1
		for _, machine in data.machines do
			if machine.kind == "basic" then
				level = machine.level
			end
		end
		local price = Economy.upgradePrice("basic", level) or 0
		if onIsland then
			return advise("tutorial.home", "islandPortal")
		end
		if data.coins >= price then
			return advise("tutorial.buy")
		end
		-- Les pièces viennent des créatures : la flèche montre la plus proche.
		local creature = PlanetCatalog.get(data.planet).Creature
		return advise("tutorial.earn", "creature", {
			coins = math.floor(data.coins),
			price = price,
			creature = Locale.text(`creature.{creature}`),
		})
	end
	if onIsland then
		return advise("tutorial.home", "islandPortal")
	end
	return advise("tutorial.place", nil, nil, "machines")
end

return Tutorial
