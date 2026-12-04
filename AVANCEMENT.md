# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (décor des planètes validé)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 4
  de la deuxième liste. Tous les tests passent (04/12).
- **En ligne : la version 63** (04/12, publiée par l'utilisateur). Le cercle des planètes à
  l'observatoire et le décor des planètes sont dans `main`, **pas republiés**.
- Jeu enregistré sur Roblox (privé, nom « Build a Planet », classé 13+ faute de questionnaire).
- GitHub : envoyé le 04/12, sans les changements depuis la version 56.

## Prochaine étape

- **Point 5** : planète 6 « Bonbons » validée, dans `main`, pas republiée. Planète 7 « Champignons géants »
  sur `feature/planete-champignons` : 260 tests passés (04/12), **à tester par l'utilisateur**
  (Studio : `TestPlanet` = 7 déjà réglé). Reste : planètes 8 à 10.
- DA validée (04/12) : planètes 6 à 10 = Bonbons, Champignons géants, Cristal, Nuages, Jouets ;
  3 créatures neuves chacune ; sol, arbre, décor, couleurs propres ; animaux des œufs : mêmes
  pouvoirs, accessoire au thème (`Themes` dans `GeneratedPlanetConfig`).
- Pour les planètes 7 à 10 : dessins de l'Index à faire (les nouvelles créatures empruntent une case,
  `standIns` dans `Collection`). Les statues ont déjà la place pour les 27 (deux rangées).
- Point 7 : le graphisme du décor des planètes est aussi à améliorer (demandé le 04/12).
- Avant l'ouverture au public (le jeu reste privé) :
  - Faits sur roblox.com : pass, produits, badges, miniatures, description et icône (fr et en).
  - **À la main, au moment du passage en public** : envoi de la vidéo (`assets/video/out`,
    `docs/tournage-video.md`).
  - Plus tard : questionnaire de maturité (objets aléatoires payants), passage en public.
- Open Cloud tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Les tests ne chargent pas le client : toujours lancer une partie et lire les erreurs avant de publier.
- Dans Studio, vérifier que le code est à jour (Rojo peut en rater) et tester pendant une partie, côté
  Server : en mode Édition (comme `/tester-studio`), d'anciens modules restent en mémoire.
- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Décor des planètes : fluidité sur téléphone non mesurée ; un arbre ou une machine peut partager la
  case d'un objet du décor.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Le tas de feuilles des animaux flotte au-dessus de leur dos (mesuré jusqu'au repère des étoiles).
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Équilibrage (joueur automatique, sans pass) : Terre en 10 min ; planètes 8 à 10 ralentissent
  (13,6 à 16,9 min) ; aucun œuf acheté sur Terre. 1er rebirth vers 150 min, 2e vers 260 min de plus
  (avant le renfort) ; 3e et 4e non mesurés. Prix des œufs fixes.

## Décisions récentes

- 04/12 : **planète 7** : conte joyeux (sol mousse, chapeaux rouges à pois) ; champignon sauteur,
  hérisson, papillon de nuit ; arbre champignon ; mini chapeau sur les animaux. Statues des records
  sur **deux rangées** (île de même taille). Costumes désormais posés sur la tête (cerise comprise).
- 04/12 : **décor** : naturel selon le thème, nuages, anneau ou lune ; visible aussi en marchant
  (`Planet/Scenery`, `World/SceneryModels`).
- 04/12 : **observatoire** : planètes en cercle à 420 studs (au-delà de 500 environ, Roblox ne les
  affiche plus en qualité automatique).
- 04/12 : **chargement** : écran étoilé (`src/first`), qualité demandée à la première visite.
- 04/12 : **arbres** : chaque arbre planté accélère le vidage du sac (2 à 60 %, +100 % au plus).
- 04/12 : **rebirth** : course +25 % (+50 % au plus) et vidage +50 % à chaque fois.
- 04/12 : **mode Auto payant** (pass `auto`, 149 R$) ; `autoEggs` à part. Ciel à images plates abandonné.

## Historique

- 28/11-02/12 : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (v14), GitHub, pass, objets 3D.
- 03/12 : pass, produits, miniatures, vidéo ; chantier 8 abandonné.
- 04/12 : badges, boutique en ligne, œufs, tutoriels, Sommaire, Index, Voyage, arbre des compétences,
  comètes, accueil aéré, île des records, grands carreaux, voyageurs (`Config/TravelerConfig`).
