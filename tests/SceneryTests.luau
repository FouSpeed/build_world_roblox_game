--!strict
-- Décor des planètes : réparti sur toute la planète, toujours pareil, rien au départ.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local CubeSphere = require(Shared.Planet.CubeSphere)
local Scenery = require(Shared.Planet.Scenery)

local Harness = require(script.Parent.Harness)
local check = Harness.check

local suite = Harness.suite("Décor des planètes")

suite:test("sur les six faces de chaque planète, environ une case sur dix, toujours pareil", function()
	for index = 1, 11 do
		local kind = PlanetCatalog.get(index)
		local total = CubeSphere.tileCount(kind.TilesPerEdge)
		local faces, count = {}, 0
		for tile = 1, total do
			local item = Scenery.at(kind, tile, Scenery.Share.high)
			if item then
				count += 1
				faces[(CubeSphere.fromId(tile, kind.TilesPerEdge))] = true
				local again = Scenery.at(kind, tile, Scenery.Share.high) :: Scenery.Item
				check(again.kind == item.kind and again.turn == item.turn, "décor différent au second appel")
			end
		end
		check(#faces == 6, `planète {index} : une face sans décor`)
		check(math.abs(count / total - Scenery.Share.high) < 0.04, `planète {index} : {count} sur {total}`)
	end
end)

suite:test("les cases du départ restent libres", function()
	for index = 1, 11 do
		local kind = PlanetCatalog.get(index)
		local n = kind.TilesPerEdge
		for _, ref in { kind.Spawn, kind.Portal, kind.Board } do
			check(Scenery.reserved(kind, CubeSphere.refId(ref, n)), `planète {index} : case de départ décorée`)
		end
	end
end)

return suite
