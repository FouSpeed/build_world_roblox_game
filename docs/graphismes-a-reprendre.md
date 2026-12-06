# Graphismes à reprendre, par thème (point 7 de `a-ameliorer.md`)

Inventaire du 6 décembre 2026, relevé dans le code (pas de mémoire) : `PlanetCatalog`, `GeneratedPlanetConfig`,
`PlanetStyle`, `SceneryModels`, `Models`, `EventModels`, `CreatureModels`, `AnimalView`, `EventConfig`,
`MeshConfig` et les scripts `assets/models/make_*.py`.

**Légende** : ✅ fait en 3D « arrondi premium » (Blender) · 🟡 fait mais ancienne version ou version partielle ·
⬜ encore en blocs (`Shapes`) à reprendre · ➖ rien à reprendre.

**À savoir** : « qualité basse » garde volontairement les blocs ou les anciens modèles légers. Quand une ligne
dit ⬜, la qualité haute est elle aussi en blocs. Les noms entre parenthèses sont ceux du code.

---

## 0. Les 11 thèmes (et les suivants)

| N° | Planète | Clé (`Look`) | Sol, arbre, air |
|----|---------|--------------|-----------------|
| 1 | Terre | `earth` | herbe ; feuillu ; pas de particules |
| 2 | Roche | `rock` | roche ; feuillu ; pas de particules |
| 3 | Désert | `desert` | sable ; cactus |
| 4 | Océan | `ocean` | eau et glace ; pin |
| 5 | Lave | `lava` | lave ; arbre calciné |
| 6 | Bonbons | `candy` | à thème complet |
| 7 | Champignons | `mushroom` | à thème complet |
| 8 | Cristal | `crystal` | à thème complet |
| 9 | Nuages | `cloud` | à thème complet |
| 10 | Jouets | `toy` | à thème complet |
| 11 | Noyau (cosmique) | `cosmic` | change de couleur avec son niveau ; créature `comet` |
| 12+ | Générées | tirage | arbre parmi earth, desert, ocean, lava, cosmic ; sol parmi desert, ocean, lava, cosmic ; machine parmi les 6 ; particules parmi desert, ocean, lava, cosmic |

---

## 1. Éléments propres à CHAQUE thème

Pour chacun des thèmes 1 à 11, ces six familles existent. Détail du statut par thème dans les sections 2 à 12.

1. **Sol** : tuiles, côtés et falaises (`PlanetRenderer`, `PlanetStyle.tileColor`). Plat et à couleurs ; ➖ pas de modèle.
2. **Motif au sol** (`PlanetStyle.decorate`, qualité haute seulement).
3. **Décor posé** (`SceneryModels`, 31 sortes).
4. **Arbre** (`Models`, `TreeMeshes`) et son fruit, son aura de rareté (`TreeAura`).
5. **Machine** (`Models.machine`, `MachineMeshes`).
6. **Créatures** (3 espèces par thème, `CreatureModels` ou `CreatureMeshes`) et **accessoire des animaux** (`AnimalView.dress`).
7. **Événements** : un boss et un happening par planète (`EventModels`, `EventView`).
8. **Ciel** : nuages, anneau ou lune qui tournent (`SceneryModels.sky`), particules (`PlanetStyle.ambiance`).

---

## 2. Terre (`earth`, planète 1)

- Motif au sol : aucun (➖).
- Décor : `bush`, `flower`, `rock`, `pond` — ✅ (`SceneryMeshes`).
- Arbre : feuillu (`leafy`) — ✅ ; fruit — ✅.
- Machine : caisse (`crate`) — ✅.
- Créatures : papillon (`butterfly`), coccinelle (`ladybug`), escargot (`snail`) — ✅.
- Boss : Taupe (`mole`) — ⬜ (animée).  Happening : grand vent (`wind`, feuilles qui volent) — ⬜.
- Ciel : nuages — ⬜ (boules). Particules : aucune.

## 3. Roche (`rock`, planète 2)

- Motif au sol : aucun (➖).
- Décor : `rock`, `boulder`, `crystal` — ✅.
- Arbre : feuillu — ✅.
- Machine : broyeuse (`crusher`) — ✅.
- Créatures : luciole (`firefly`), abeille (`bee`), coccinelle — ✅.
- Boss : Golem (`golem`) — ⬜ (animé).  Happening : géodes (`geodes`, pioche `pickaxe`, `geode`, `geodeColor`) — ⬜.
- Ciel : nuages — ⬜.

## 4. Désert (`desert`, planète 3)

- Motif au sol : rides de sable et petits cailloux — ⬜.
- Décor : `rock`, `dune`, `shrub` — ✅.
- Arbre : cactus — ✅.
- Machine : four (`kiln`) — ✅.
- Créatures : scarabée (`beetle`), grenouille (`frog`), escargot — ✅.
- Boss : Scorpion (`scorpion`) — ⬜ (animé).  Happening : trésor enfoui (`treasure` : pelle `shovel`, coffre `chest`, flèche `arrow`, croix `cross`) — ⬜.
- Ciel : nuages — ⬜. Particules : sable.

## 5. Océan (`ocean`, planète 4)

- Motif au sol : écume sur l'eau, flocons sur la glace — ⬜.
- Décor : `ice`, `mound`, `pond` — ✅.
- Arbre : pin — ✅.
- Machine : presse (`press`) — ✅.
- Créatures : poisson (`fish`), grenouille, abeille — ✅.
- Boss : Pieuvre (`kraken`) — ⬜ (animée).  Happening : marée (`tide` : `sea`, coquillage `shell`) — ⬜.
- Ciel : nuages — ⬜. Particules : bulles ou flocons.

## 6. Lave (`lava`, planète 5)

- Motif au sol : fissure qui brille — ⬜.
- Décor : `spike`, `boulder`, `pool` — ✅.
- Arbre : arbre calciné (`charred`) — ✅.
- Machine : forge (`forge`) — ✅.
- Créatures : salamandre (`salamander`), scarabée, luciole — ✅.
- Boss : Dragon (`dragon`) — ⬜ (animé).  Happening : éruption (`eruption` : volcan `volcano`, braise `ember`) — ⬜.
- Ciel : nuages — ⬜. Particules : braises.

## 7. Bonbons (`candy`, planète 6)

- Motif au sol : vermicelles de sucre — ⬜.
- Décor : `lollipop`, `gumdrop`, `candycane` — ✅.
- Arbre : sucette (`lollipop`, en blocs) — ⬜. Son fruit et son aura : ✅ (fruit de Blender).
- Machine : chaudron de confiseur (`sweetpot`, animé) — ✅.
- Créatures : ourson gélifié (`gummy`), souris en sucre (`sugarmouse`), cupcake — ⬜ (blocs, dans `CreatureModels`). La case de l'Index est **empruntée** (`standIns`) : dessin d'Index à faire aussi.
- Animaux : accessoire (boule blanche et cerise sur la tête) — ⬜ (blocs).
- Boss : Ours gélatine (`gummyking`) — ⬜.  Happening : piñata (`pinata` : `pinataStand`, `pinata`, `candy`, bâton `stick`) — ⬜.
- Ciel : nuages ; particules de paillettes roses et bleues.

## 8. Champignons (`mushroom`, planète 7)

- Motif au sol : brins d'herbe en éventail, points crème — ⬜.
- Décor : `toadstool`, `moss`, `fern` — ✅.
- Arbre : champignon géant (`toadstool`, en blocs) — ⬜.
- Machine : bac de mousse sous un grand chapeau (`shroombin`, animé) — ✅.
- Créatures : `shroomling`, hérisson (`hedgehog`), phalène (`moth`) — ⬜ (blocs ; cases d'Index empruntées).
- Animaux : accessoire — ⬜.
- Boss : Crapaud géant (`toad`, animé) — ⬜.  Happening : trampolines (`trampolines` : `trampoline`) — ⬜.

## 9. Cristal (`crystal`, planète 8)

- Motif au sol : gemmes en losange dans la glace — ⬜.
- Décor : `cluster`, `diamond`, `pearlrock`, `frozenpond` — ✅.
- Arbre : arbre de cristal (`sheaf`, en blocs) — ⬜. À ne pas confondre avec l'arbre `crystal` de Blender, qui sert au thème cosmique.
- Machine : géode ouverte (`geode`, animée) — ✅.
- Créatures : souris-gemme (`gemmouse`), tortue-géode (`geodeturtle`), renard de cristal (`crystalfox`) — ⬜ (cases d'Index empruntées).
- Animaux : accessoire (corne de cristal) — ⬜.
- Boss : Renard de cristal (`crystalfox`) — ⬜.  Happening : cristaux chantants (`crystals` : `songCrystal`, `lightCrystal`) — ⬜.

## 10. Nuages (`cloud`, planète 9)

- Motif au sol : flocons de nuage et éclats dorés — ⬜.
- Décor : `cloudpuff`, `cloudtower`, `sunpool`, `feather` — ✅.
- Arbre : arbre-nuage (`cloudTree`, en blocs) — ⬜.
- Machine : cuve en nuages et arc-en-ciel (`cloudtub`, animée) — ✅.
- Créatures : mouton-nuage (`cloudsheep`), hirondelle (`swallow`), baleine du ciel (`skywhale`) — ⬜ (cases d'Index empruntées).
- Animaux : accessoire (petit nuage flottant) — ⬜.
- Boss : Nuage d'orage (`stormcloud`) — ⬜.  Happening : course d'anneaux (`rings` : `ring`, `lightRing`, `star`) — ⬜.
- Ciel : deux fois plus de nuages, teintés coucher de soleil — ⬜.

## 11. Jouets (`toy`, planète 10)

- Motif au sol : pions ronds et dominos de couleur — ⬜.
- Décor : `blocks`, `toyball`, `spinningtop`, `crayon` — ✅.
- Arbre : pile de cubes (`cubeStack`, en blocs) — ⬜.
- Machine : coffre à jouets à roulettes (`toybox`, animé) — ✅.
- Créatures : ours en peluche (`teddy`), robot à clé (`windupbot`), avion en papier (`paperplane`) — ⬜ (cases d'Index empruntées).
- Animaux : accessoire (casquette à hélice) — ⬜.
- Boss : Robot à clé (`robot`) — ⬜.  Happening : train jouet (`train` : `locomotive`, `wagon`, jouets `toy`, `rail`) — ⬜.

## 12. Noyau cosmique (`cosmic`, planète 11) et planètes générées (12+)

- Motif au sol : petites étoiles à huit branches — ⬜.
- Décor : `crystal`, `rock`, `mushroom` — ✅.
- Arbre : cristal cosmique (`crystal`) — ✅ ; **arbre du vide** (arbre unique) — ✅.
- Machine : réacteur (`reactor`) — ✅.
- Créatures : cosmique (`cosmic`), gelée (`jelly`), comète (`comet`) — ✅.
- Boss et happening : **aucun** (les événements s'arrêtent à la planète 10) — ➖.
- Particules : étoiles. Anneau ou lune dans le ciel — ⬜.
- Planètes 12 et suivantes : mêmes formes que ci-dessus, tirées au hasard ; rien de plus.

---

## 13. Éléments NON liés à un thème

| Élément | Où | Statut |
|---------|----|--------|
| 12 espèces d'animaux (hamster, écureuil, raton laveur, renard, griffon, phénix ; fourmi, castor, taupe, ours, golem, titan), animés | `make_animals.py` | ✅ |
| 4 reliques (pièces, feuilles, recyclage, construction) | `make_relics.py` | ✅ (sans version basse) |
| Île principale (portails, anneau de l'observatoire, socles d'œufs, pot, piédestaux de records) | `make_island.py` | ✅ **à regarder en jeu** (sans version basse) |
| 5 voyageurs du ciel (vaisseau, fusée, soucoupe, satellite, astéroïde) | `make_travelers.py` | 🟡 ancienne version, pas refaite |
| Œufs et graines des structures (forme de l'œuf, graine qui germe) | `StandView` | ⬜ à vérifier : seuls les socles sont en 3D |
| Panneaux (marchand, autel du rebirth, classement, records, améliorations) | `BoardView`, `RebirthTreeView`, `LeaderboardView`, `RecordView` | ➖ interface, sur une pièce plate |
| Portail de chaque planète, flèche, `Models.spinner` | `Models.portal`, `Models.arrow` | ⬜ |
| Outils : épée, bâton, pioche, pelle | `ToolSwing`, `EventModels` | ⬜ |
| Comètes, étoile filante, ciel de nuit | `CometView`, `ShootingStar`, `NightSky` | ⬜ (comète) ; ➖ (ciel : images faites exprès) |
| Planètes lointaines (vues d'une autre planète) | `DistantPlanets` | ⬜ forme simplifiée voulue |
| Décor de l'observatoire | `ObservatoryView` | ⬜ garde les blocs (beaucoup de planètes à la fois) |
| Animaux qui suivent le joueur | `PetFollowers` | ✅ (mêmes modèles que les animaux) |
| Personnage du joueur, effets | `PlanetCharacter`, `Effects` | ➖ à confirmer |

---

## 14. Ce qui reste à faire, par ordre de poids

1. ~~**Arbres à thème**~~ (5) : faits le 06/12.
2. ~~**Machines à thème**~~ (5 : planètes 6 à 10) : faites le 06/12 (branche `feature/machines-a-theme`).
3. **Créatures à thème** (15) : trois par thème, plus les 15 dessins d'Index à faire.
4. **Boss** (10) : leurs modèles sont en blocs (Taupe, Golem, Scorpion, Pieuvre, Dragon, Ours gélatine, Crapaud, Renard de cristal, Nuage d'orage, Robot à clé), avec leurs animations.
5. **Objets des happenings** (10 événements) : feuilles, géodes, coffre, coquillage, volcan, piñata, trampoline, cristaux, anneaux, train.
6. **Motifs au sol** (9 thèmes : désert, océan, lave, bonbons, champignons, cristal, nuages, jouets, cosmique).
7. **Accessoires des animaux** (5 thèmes).
8. **Ciel** : nuages en boules, anneau, lune.
9. **Voyageurs** (5), **outils** (4), **portail et flèche**, **œufs et graines**, **comètes**.
10. **Qualité basse** pour les reliques et l'île ; mesure sur un vrai téléphone, planète 10.

## 15. Vérification de la liste

Pour ne rien oublier lors d'une mise à jour : relancer ces recherches.

- Planètes et thèmes : `GeneratedPlanetConfig.Themes`, `PlanetCatalog` (les `made(...)`).
- Décor posé : `Scenery.KINDS` (31 sortes, toutes en 3D).
- Motifs au sol : clés de `motifs` dans `PlanetStyle`.
- Événements : `EventConfig` (les paires `Boss` / `Happening`).
- Créatures : `CreatureConfig.Species` et `All` (27 sortes : 12 en Blender, 15 en blocs).
- Objets en Blender : `MeshConfig` (une famille par script `make_*.py`).
