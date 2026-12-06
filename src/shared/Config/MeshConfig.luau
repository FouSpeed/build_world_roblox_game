--!strict
-- Chantier 9 : les objets modélisés par Blender (scripts dans assets/models), envoyés sur Roblox
-- un modèle par famille. Le serveur les charge au démarrage (MeshLoader) et les range dans
-- ReplicatedStorage, un dossier par famille. Un numéro à 0 : la famille reste en blocs.
--
-- `Compass` : le groupe du modèle qui dit comment l'import l'a tourné : sa pièce `Front` doit
-- se retrouver devant (-Z) et sa pièce `Right` à droite (+X) de son repère "Origin".

export type Family = {
	Asset: number,
	Folder: string,
	Compass: { Model: string, Front: string, Right: string },
}

local MeshConfig: { [string]: Family } = {
	-- Les 12 créatures (make_creatures.py).
	Creatures = {
		Asset = 132186511671735, -- v2 arrondi premium (12/2026) ; la v1 (113632555569787, repère butterfly/EyeWhite/Wing_R) est celle de la version en ligne
		Folder = "CreatureMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les 6 formes de la machine offerte et la feuille posée dessus (make_machines.py).
	Machines = {
		Asset = 107420149950751, -- v4 : + 5 machines à thème, planètes 6 à 10 (06/12) ; la v3 (95652535276930) avait les 6 formes de base, la v1 (109658784550506) reste celle de la version en ligne
		Folder = "MachineMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les 5 formes d'arbre, l'arbre du vide et le fruit (make_trees.py).
	Trees = {
		Asset = 80566057254142, -- v3 : + 5 arbres à thème (12/2026) ; la v2 (134309844309427) n'a pas ces 5 arbres ; la v1 (117229078837809) sert à TreesLite
		Folder = "TreeMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les arbres d'avant le style arrondi premium : moins de triangles, pour la qualité basse
	-- (client/World/TreeMeshes). Mêmes noms de modèles.
	TreesLite = {
		Asset = 117229078837809,
		Folder = "TreeLiteMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Le décor de l'île : rochers, portails, anneau de l'observatoire, socle, pot, statue
	-- (make_island.py ; posés par client/World/IslandMeshes).
	Island = {
		Asset = 83192176065174, -- v2 « arrondi premium » (la v1 en ligne : 97816552967420)
		Folder = "IslandMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Le décor naturel des planètes : 31 sortes, en qualité haute (make_scenery.py ; posé par
	-- client/World/SceneryMeshes).
	Scenery = {
		Asset = 115507833770492, -- envoyé le 06/12/2026 (assets/models/scenery.glb)
		Folder = "SceneryMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les 12 animaux, avec leur panier ou leur bloc de terre (make_animals.py).
	Animals = {
		Asset = 93366505127191, -- v3 arrondi premium, pièces mobiles (12/2026) ; v2 sans pièces mobiles : 100406026308369 ; v1 (version en ligne) : 76008702631007
		Folder = "AnimalMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les 5 voyageurs du ciel (make_travelers.py ; leur vol : client/World/TravelerFlight).
	Travelers = {
		Asset = 123154533152343,
		Folder = "TravelerMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
	-- Les 4 reliques, centrées sur l'origine (make_relics.py).
	Relics = {
		Asset = 124019924614545, -- v2 arrondi premium (12/2026) ; la v1 (87931223139945) est celle de la version en ligne
		Folder = "RelicMeshes",
		Compass = { Model = "compass", Front = "Front", Right = "Right" },
	},
}

return MeshConfig
