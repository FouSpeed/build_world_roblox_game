--!strict
-- Le rail du train jouet : un rond à plat sur la planète. Le serveur et le client calculent la place
-- de chaque wagon de la même façon à partir du centre du rail et du temps écoulé, si bien que le
-- serveur n'a rien à envoyer pendant que le train roule.

local EventConfig = require(script.Parent.Parent.Config.EventConfig)
local SphereMath = require(script.Parent.Parent.Planet.SphereMath)
local BossShapes = require(script.Parent.BossShapes)

local TrainTrack = {}

-- Le sens de départ du rail, le même pour tout le monde.
function TrainTrack.forward(center: Vector3): Vector3
	return SphereMath.tangentUnit(Vector3.zAxis, center)
end

-- Où est le wagon `wagon` (1 = la locomotive) après `run` secondes : l'angle sur le rail.
function TrainTrack.angle(run: number, wagon: number): number
	local settings = EventConfig.Train
	return run * settings.Speed - (wagon - 1) * settings.Spacing
end

-- Un point du rail à cet angle ; `radius` est celui de la planète, `reach` la distance au centre
-- du rail (le rail lui-même par défaut).
function TrainTrack.place(planetRadius: number, center: Vector3, angle: number, reach: number?): Vector3
	local away = reach or EventConfig.Train.Radius
	return BossShapes.toWorld(
		planetRadius,
		center,
		TrainTrack.forward(center),
		math.sin(angle) * away,
		math.cos(angle) * away
	)
end

return TrainTrack
