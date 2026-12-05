# Avancement : Build a Planet Incremental

Dernière mise à jour : 5 décembre 2026 (arbres rares validés)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 4
  de la deuxième liste, planètes 6 à 10, arbres rares. 260 tests sur 260 (05/12).
- **En ligne : la version 63** (04/12, publiée par l'utilisateur). Le cercle des planètes, le décor,
  les planètes 6 à 10 et les arbres rares sont dans `main`, **pas republiés**.
- Jeu privé sur Roblox (classé 13+ faute de questionnaire). GitHub : `main` envoyé le 05/12.

## Prochaine étape

- Liste : `docs/a-ameliorer.md`, à cocher à chaque fusion.
- **Point 6** (branche `feature/evenements-planetes`) : au moins 2 événements par planète, dont au
  moins un **happening unique** à chacune (demandé le 05/12).
- **Pilote sur la Terre codé, à essayer par l'utilisateur** : Taupe géante et Grand vent
  (`Game/PlanetEvents`, `Config/EventConfig`, `World/EventView`). Dans Studio, `TestEvent` = 1 ou 2.
  Jamais essayés : aide d'un ami, fluidité sur téléphone. Ensuite : les neuf autres planètes (table
  des happenings proposée : géodes, trésor, marée, éruption, piñata, trampolines, cristaux
  chantants, course d'anneaux, train jouet).
- Ensuite **point 7** : graphismes en qualité haute, décor des planètes compris. Dans Studio,
  `TestPlanet` choisit la planète, `TestTrees` plante des arbres de toutes raretés.
- DA validée (04/12) : 3 créatures neuves chacune ; sol, arbre, décor, couleurs propres ; animaux des
  œufs : mêmes pouvoirs, accessoire au thème (`Themes` dans `GeneratedPlanetConfig`). Éviter un sol
  qui rappelle une autre planète.
- Les nouvelles créatures empruntent une case de l'Index (`standIns` dans `Collection`) : dessins à
  faire. Les 27 places des statues sont prises : une planète à thème de plus demandera d'agrandir l'île.
- Avant l'ouverture au public (le jeu reste privé) : envoi **à la main** de la vidéo au passage en
  public (`assets/video/out`, `docs/tournage-video.md`) ; questionnaire de maturité (objets
  aléatoires payants). Pass, produits, badges, miniatures, description et icône sont faits.
- Open Cloud tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Les tests ne chargent pas le client : toujours lancer une partie et lire les erreurs avant de publier.
- Rojo peut rater des modifications, le mode Édition garde d'anciens modules : suivre `/tester-studio`.
- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Décor des planètes : fluidité sur téléphone non mesurée ; un arbre ou une machine peut partager la
  case d'un objet du décor.
- Arbres rares (jusqu'à une centaine de pièces en plus) : fluidité sur téléphone non mesurée ; à
  alléger en qualité basse si ça ralentit. L'observatoire ne montre pas leurs ornements.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
  `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Le tas de feuilles des animaux flotte au-dessus de leur dos (mesuré jusqu'au repère des étoiles).
  Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Équilibrage (joueur automatique, sans pass) : Terre en 10 min ; planètes 8 à 10 ralentissent
  (13,6 à 16,9 min) ; aucun œuf acheté sur Terre. 1er rebirth vers 150 min, 2e vers 260 min de plus
  (avant le renfort) ; 3e et 4e non mesurés. Prix des œufs fixes.

## Décisions récentes

- 05/12 : **arbres rares** (`World/TreeAura`), ornements qui s'ajoutent : fleurs (rare), cristaux
  (épique), cercle doré et couronne (légendaire, couronne gardée), comètes (mythique), halo et rayon
  (céleste). Commun et unique inchangés.

## Historique

- 28/11-03/12 : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (v14), GitHub, pass, produits, objets
  3D, miniatures, vidéo ; chantier 8 abandonné.
- 04/12 : badges, boutique, tutoriels, Index, Voyage, compétences, comètes, île des records,
  voyageurs, observatoire en cercle, rebirth renforcé, Auto payant, planètes 6 à 8, décor à thème.
- 05/12 : planètes 9 (nuages) et 10 (jouets) ; la 8 (04/12) est le glacier de gemmes.
