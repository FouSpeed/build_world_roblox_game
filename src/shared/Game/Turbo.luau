--!strict
-- Aide de test (Studio seulement) : tout le jeu va `Turbo.value` fois plus vite, pour essayer une
-- partie entière en quelques minutes. Machines, animaux, feuilles, ressources, pièces, XP, pousse
-- des arbres et retour des créatures. La marche aussi, mais au plus `MaxWalk` fois (au-delà, le
-- personnage n'est plus pilotable).
-- Réglé par le serveur (attribut `TestTurbo` de ServerStorage, recopié dans ReplicatedStorage
-- pour le client) ; vaut toujours 1 dans le jeu publié. Les tests le remettent à 1 le temps de
-- tourner (voir RunAll).

local Turbo = {
	value = 1,
	MaxWalk = 3,
}

function Turbo.factor(): number
	return Turbo.value
end

function Turbo.walk(): number
	return math.min(Turbo.value, Turbo.MaxWalk)
end

-- Une valeur d'attribut : un nombre d'au moins 1, sinon 1.
function Turbo.set(value: any)
	Turbo.value = if type(value) == "number" and value >= 1 then value else 1
end

return Turbo
