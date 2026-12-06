# Avancement : Build a Planet Incremental

Dernière mise à jour : 6 décembre 2026 (objets détaillés fusionnés dans `main`)

## Où on en est

- Dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 5 de la
  deuxième liste, arbres rares, événements des planètes 1 à 10, combat refait, **objets détaillés en style A
  « arrondi premium »** (296 tests, 06/12). **En ligne : la version 63** (04/12) ; ce qui a suivi n'est ni
  republié ni envoyé sur GitHub. Jeu privé.

## Prochaine étape

- **Objets détaillés : fusionnés (06/12).** Machines (animées : `World/MachineAnimator`), arbres (anciens arbres
  légers gardés en qualité basse : `TreesLite`), animaux (animés : `World/AnimalAnimator`), créatures (rôles
  `Belly`, `Fuzz`, `Core`), reliques, île (`make_island.py`). Scripts Blender dans `assets/models/make_*.py` ;
  assets v2/v3 dans `MeshConfig` (les v1 restent celles de la version en ligne). Rendus validés, sauf l'**île à
  regarder en jeu** (portails, anneau, socles d'œufs, piédestaux des records).
- **Arbres à thème en 3D (06/12, branche `feature/arbres-a-theme`)** : 5 modèles Blender faits (`make_trees.py` : sucette, champignon, gerbe de cristal, arbre-nuage, pile de cubes) et branchés dans `TreeMeshes` (blocs gardés en qualité basse, et tant que `trees.glb` n'est pas envoyé). `trees.glb` envoyé (asset 80566057254142, dans `MeshConfig.Trees`). Vérifié en partie (06/12) : les 5 arbres se chargent sur les planètes 6 à 10 (rôles lus) ; capture Bonbons OK. **À faire : un coup d'œil à chaque planète 7 à 10 par l'utilisateur, puis fusionner.**
- **Machines à thème en 3D (06/12, branche `feature/machines-a-theme`)** : 5 nouvelles machines dans `make_machines.py` (chaudron de
  bonbons, bac à champignons, géode, cuve en nuages, coffre à jouets), animées ; `machines.glb` envoyé (asset 107420149950751,
  `MeshConfig.Machines`). 296 tests passent, les 5 modèles se chargent côté client (lus par texte). **À regarder en jeu
  (planètes 6 à 10) par l'utilisateur, puis fusionner.** Les blocs (qualité basse) gardent la caisse pour ces planètes.
- **Décor des planètes en 3D (06/12, fusionné dans `main`)** : 31 modèles Blender
  (`make_scenery.py`, asset 115507833770492, famille `Scenery`, `World/SceneryMeshes`) en qualité haute ; blocs gardés en
  qualité basse et à l'observatoire. Vérifié par texte sur la planète Lave (pics, mares, braises) ; capture blanche : **à
  regarder en vrai** sur chaque planète, puis cocher le point 7 et fusionner.
- **Fluidité (mesure Studio, 06/12)** : qualité haute, planète Lave, 10 vues : ~540 000 triangles et ~100 appels de
  dessin (repère Roblox : 800 000 / 600), ~14 000 instances. Le compteur est celui de toute la scène, pas de la vue.
  Les arbres ne se redessinent pas quand on change de qualité en cours de partie : mesurer la qualité basse en
  la réglant avant de lancer.
- **À faire** : essai sur un vrai téléphone (planète 10, la plus chargée) ; alléger en qualité basse si ça ralentit
  (reliques et île n'ont pas de version basse). Pas fait : arbres à thème en blocs (bonbons, champignons, cristal, nuages, jouets),
  tête/oreilles/respiration des animaux, pattes et antennes des créatures, qualité basse des reliques et de l'île.

- Liste : `docs/a-ameliorer.md`, à cocher à chaque fusion. Point 6 terminé (animations des boss faites,
  06/12) ; reste le **point 7**, graphismes en qualité haute, décor compris (`TestPlanet`, `TestTrees`).
- **Point 6** : 2 événements par planète au moins, dont un **happening unique**.
  **Faits** (`Game/PlanetEvents`) : Terre (Taupe, grand vent), Roche (Golem,
  géodes), Désert (Scorpion, trésor à flèche), Océan (Pieuvre, marée), Lave (Dragon, éruption). Dans
  Studio, `TestPlanet` 6 (avant toute visite), `TestVisit` 1 à 5, `TestEvent` 1 (boss) ou 2.
  Bonbons : Ours gélatine, piñata. Combat (05/12) : le bras manie l'outil (`World/ToolSwing`), une
  zone d'attaque par boss (`Game/BossShapes` ; un nouveau boss doit y avoir la sienne).
  Champignons : Crapaud géant (animé, quatre flaques) et trampolines (`TestPlanet` 7, `TestFill`
  0.8, `TestEvent` 1 ou 2). Cristal : Renard de cristal (trois files de pointes) et cristaux
  chantants (mélodie à rejouer), `TestPlanet` 8. Nuages : Nuage d'orage (zone en cible) et course
  d'anneaux (dix anneaux dans l'ordre, du temps en plus à chacun), `TestPlanet` 9.
  Jouets : Robot à clé (zone en ligne + barre) et train jouet (les wagons lancent des jouets à
  ramasser en courant ; position des wagons commune serveur/client dans `Game/TrainTrack`),
  `TestPlanet` 10. **Animations** (demandé) : Pieuvre, Dragon faits ; Taupe, Golem, Scorpion faits et
  fusionnés (06/12) ; pas encore vus en vrai combat (`TestPlanet` 6, `TestEvent` 1).
  Les tests ne chargent pas le client : après un nouveau modèle, lancer une partie et lire la console.
- DA validée (04/12) : 3 créatures neuves chacune ; sol (qui ne rappelle aucune autre planète), arbre,
  décor, couleurs propres ; animaux des œufs : mêmes pouvoirs, accessoire au thème (`Themes`).
- Nouvelles créatures : case de l'Index empruntée (`standIns` dans `Collection`), dessins à faire. Les
  27 places de statues sont prises : une planète à thème de plus demandera d'agrandir l'île.
- Avant l'ouverture au public (le jeu reste privé) : envoi **à la main** de la vidéo au passage en
  public (`assets/video/out`, `docs/tournage-video.md`) ; questionnaire de maturité (objets
  aléatoires payants). Pass, produits, badges, miniatures, description, icône faits. Open Cloud tout
  autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Les tests ne chargent pas le client : lancer une partie avant de publier. Rojo peut rater des
  modifications, le mode Édition garde d'anciens modules : suivre `/tester-studio`.
- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Événements : « Va au composteur » (partie neuve) passe derrière le bandeau. Éruption : immobile, on
  est assommé la moitié du temps (à surveiller). Captures de Studio blanches le 05/12 : juger à l'œil.
- Fluidité sur téléphone non mesurée (décor ; arbres rares, à alléger en qualité basse si besoin). Un
  arbre ou une machine peut partager la case d'un décor. L'observatoire ignore les ornements rares.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
  `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Le tas de feuilles des animaux flotte au-dessus de leur dos (mesuré jusqu'au repère des étoiles). Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Équilibrage (joueur automatique, sans pass) : Terre en 10 min ; planètes 8 à 10 ralentissent
  (13,6 à 16,9 min) ; aucun œuf acheté sur Terre. 1er rebirth vers 150 min, 2e vers 260 min de plus
  (avant le renfort) ; 3e et 4e non mesurés. Prix des œufs fixes.

## Historique

- 28/11-03/12 : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (v14), GitHub, pass, produits, objets
  3D, miniatures, vidéo ; chantier 8 abandonné.
- 04/12 : badges, boutique, tutoriels, Index, Voyage, compétences, comètes, île des records,
  voyageurs, observatoire en cercle, rebirth renforcé, Auto payant, planètes 6 à 8, décor à thème.
- 05-06/12 : planètes 9 et 10, arbres rares (`World/TreeAura`), événements 1 à 9, combat refait.
