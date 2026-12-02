--!strict
-- Les planètes vues de loin : forme simplifiée de celle de chaque joueur du serveur, avec son
-- nom et son avancement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local WorldConfig = require(Shared.Config.WorldConfig)
local CoarsePlanet = require(Shared.Planet.CoarsePlanet)
local PlanetSurface = require(Shared.Planet.PlanetSurface)
local Locale = require(Shared.Locale)

local PlanetRenderer = require(script.Parent.PlanetRenderer)
local Shapes = require(script.Parent.Shapes)

export type DistantPlanets = {
	-- Cache la planète dessinée en détail par ailleurs (nil : tout montrer).
	hide: (self: DistantPlanets, slot: number?) -> (),
	-- Les cache toutes (observatoire) jusqu'au prochain appel de `hide`.
	hideAll: (self: DistantPlanets) -> (),
}

local DistantPlanets = {}

function DistantPlanets.new(): DistantPlanets
	local board = ReplicatedStorage:WaitForChild("PlanetBoard")
	local models: { [number]: Model } = {}
	local hidden: number? = nil
	local all = false

	local function draw(slot: number, entry: Instance)
		local old = models[slot]
		if old then
			old:Destroy()
			models[slot] = nil
		end
		local index = entry:GetAttribute("Planet")
		local coarse = entry:GetAttribute("Coarse")
		local kind = PlanetCatalog.get(index :: number)
		if not kind or type(coarse) ~= "string" then
			return
		end

		local tiles = {}
		for tile = 1, #coarse do
			if string.sub(coarse, tile, tile) == "1" then
				table.insert(tiles, tile)
			end
		end
		local center = WorldConfig.planetCenter(slot)
		local model = Instance.new("Model")
		model.Name = `Planet{slot}`
		PlanetRenderer.new(PlanetSurface.new(kind.Radius, CoarsePlanet.TilesPerEdge, tiles), kind, center, model)

		local anchor = Shapes.block(
			model,
			Vector3.one,
			CFrame.new(center + Vector3.yAxis * (kind.Radius + 16)),
			Color3.new(1, 1, 1)
		)
		anchor.Transparency = 1
		local owner = entry:GetAttribute("OwnerName")
		local percent = entry:GetAttribute("Percent") or 0
		Shapes.sign(anchor, Locale.text("sign.playerPercent", { name = owner, percent = percent }), 44, 900)

		models[slot] = model
		model.Parent = if all or hidden == slot then nil else workspace
	end

	for slot = 1, WorldConfig.SlotCount do
		local entry = board:WaitForChild(`Slot{slot}`)
		local pending = false
		-- Plusieurs attributs changent ensemble : on ne redessine qu'une fois.
		entry.AttributeChanged:Connect(function()
			if not pending then
				pending = true
				task.defer(function()
					pending = false
					draw(slot, entry)
				end)
			end
		end)
		draw(slot, entry)
	end

	return {
		hide = function(_, slot: number?)
			hidden, all = slot, false
			for index, model in models do
				model.Parent = if index == slot then nil else workspace
			end
		end,
		hideAll = function(_)
			all = true
			for _, model in models do
				model.Parent = nil
			end
		end,
	}
end

return DistantPlanets
