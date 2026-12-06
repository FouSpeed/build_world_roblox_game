# Avancement : Build a Planet Incremental

Dernière mise à jour : 6 décembre 2026 (animations des boss, dans `main`)

## Où on en est

- Dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 5 de la
  deuxième liste, arbres rares, événements des planètes 1 à 10, combat refait (296 tests, 06/12).
  **En ligne : la version 63** (04/12) ; ce qui a suivi n'est ni republié ni envoyé sur GitHub (événements). Jeu privé.

## Prochaine étape

- **En cours (branche `feature/machines-detaillees`, 06/12)** : objets plus détaillés, style A « arrondi premium »
  choisi. Les 6 machines sont refaites (`make_machines.py`, 4 000 à 12 000 triangles) et envoyées sur Roblox
  (asset v3 `95652535276930` dans `MeshConfig` ; la v1 reste celle de la version en ligne). Style validé (06/12).
  **Animations faites** (`World/MachineAnimator`, appelé par `PlanetView`) : pièces mobiles (rouleaux, volant,
  anneaux du réacteur, soufflet, glaçon), flammes, lumière, fumée, étincelles, givre, vapeur ; calme au repos,
  plus vite quand des feuilles attendent (`setQueue`) ; lumière et particules coupées en qualité basse.
  Contrôle automatique OK (tout bouge) ; **rendu à voir en partie** (forge = `TestPlanet 5`). Ensuite, même
  style pour créatures, reliques, île ; mesurer la fluidité sur téléphone.
- **Arbres refaits (branche `feature/arbres-detailles`, 06/12, empilée sur la précédente)** : même style A (`make_trees.py`),
  envoyés sur Roblox (asset v2 `134309844309427`). Les anciens arbres légers (v1 `117229078837809`) servent en qualité
  basse (famille `TreesLite`, dossier `TreeLiteMeshes`). Code synchronisé, 296 tests OK, aucune erreur en console ;
  **rendu validé par l'utilisateur (06/12)** (`TestPlanet` n'avance que vers l'avant : `TestVisit N` pour revenir ;
  `TestRare`, `TestTrees`). Arbres à thème en blocs (bonbons, champignons, cristal, nuages, jouets) pas refaits.
- **Animaux refaits et animés (branche `feature/animaux-detailles`, 06/12, empilée sur les deux autres)** : style A
  (`make_animals.py`, 3 000 à 6 000 triangles), envoyés sur Roblox (asset v3 `93366505127191`, v2 sans animation
  `100406026308369`, v1 en ligne `76008702631007`). Pièces mobiles (queues, ailes, pattes) : pivot dans le nom
  (`Rôle_Genre_x_y_z`), animées par `World/AnimalAnimator` (AnimalView et PetFollowers) ; calme à l'arrêt, pattes en
  marche, rien en qualité basse. 296 tests OK, aucune erreur ; contrôle auto : 25 pièces mobiles bougent. **Rendu validé
  par l'utilisateur (06/12).** Reste : tête, oreilles, respiration ; reliques, île.
- **Créatures refaites (branche `feature/creatures-detaillees`, 06/12, empilée sur les trois autres)** : style A
  (`make_creatures.py`, 1 400 à 3 200 triangles), envoyées sur Roblox (asset v2 `132186511671735`, repère `compass` ;
  v1 en ligne `113632555569787`). Nouveaux rôles de couleur `Belly`, `Fuzz`, `Core` (`CreatureMeshes`). 296 tests OK ;
  en partie : 12 modèles chargés, orientation et ailes bonnes, aucune erreur liée. **Rendu validé par l'utilisateur
  (06/12)** ; ailes seules animées pour l'instant (pas de pattes ni d'antennes mobiles).
- **Reliques refaites (branche `feature/reliques-detaillees`, 06/12, empilée sur les quatre autres)** : style A
  (`make_relics.py` : pièce cannelée à perles, feuille à liseré, engrenages à rayons, truelle à gemme ; 1 400 à
  11 900 triangles), envoyées sur Roblox (asset v2 `124019924614545`, v1 en ligne `87931223139945`). 296 tests OK,
  les 4 modèles se chargent (`RelicMeshes`). **Rendu validé par l'utilisateur (06/12)** ; pas de version
  légère pour la qualité basse.
- **Île refaite (branche `feature/ile-detaillee`, 06/12, empilée sur les cinq autres)** : style A (`make_island.py` : portails à
  colonnes cannelées, anneau nervuré, socles/piédestaux perlés, pot à côtes, cailloux arrondis ; 570 à 9 900 triangles ;
  socle 3 800, piédestal 3 000, ×27 chacun), envoyée sur Roblox (asset v2 `83192176065174`, v1 en ligne `97816552967420`).
  296 tests OK, les 8 modèles se chargent, 72 objets habillés, aucune erreur liée. **Rendu à voir par l'utilisateur** (lancer
  une partie). Reste : fluidité sur téléphone (socles/piédestaux ×27 à surveiller) et fusion des six branches dans `main`.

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
