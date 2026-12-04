# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (planète 8 écrite, à tester)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 4
  de la deuxième liste, planètes 6 et 7. 260 tests sur 260 (04/12, avant le sol lilas).
- **En ligne : la version 63** (04/12, publiée par l'utilisateur). Le cercle des planètes, le décor et
  les planètes 6 et 7 sont dans `main`, **pas republiés**.
- Jeu privé sur Roblox (classé 13+ faute de questionnaire). GitHub : à jour (envoyé le 04/12).

## Prochaine étape

- **Point 5** : planète 8 « Cristal » sur `feature/planete-cristal`, **à tester par l'utilisateur**
  (260 tests sur 260), puis 9 « Nuages » et 10 « Jouets ». Dans Studio, `TestPlanet` choisit la planète d'arrivée.
- DA validée (04/12) : 3 créatures neuves chacune ; sol, arbre, décor, couleurs propres ; animaux des
  œufs : mêmes pouvoirs, accessoire au thème (`Themes` dans `GeneratedPlanetConfig`). Éviter un sol
  qui rappelle une autre planète.
- Les nouvelles créatures empruntent une case de l'Index (`standIns` dans `Collection`) : dessins à
  faire. Les statues ont déjà la place pour les 27.
- **À améliorer** (demandé le 04/12) :
  - plus un arbre est rare, plus il doit être stylé (aujourd'hui seule la couleur change) ;
  - point 7 : le graphisme du décor des planètes.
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

- 04/12 : **planète 8** : glacier de gemmes (blanc nacré, turquoise, rose), arbres en gerbe de
  cristaux ; souris, tortue-géode et renard de cristal ; corne de cristal sur les animaux.
- 04/12 : **planète 7** : conte joyeux (sol lilas, chapeaux rouges à pois) ; champignon sauteur,
  hérisson, papillon de nuit ; mini chapeau sur les animaux. Costumes posés sur la tête.
- 04/12 : statues des records sur **deux rangées** (île de même taille).
- 04/12 : **décor** selon le thème, nuages, anneau ou lune (`Planet/Scenery`, `World/SceneryModels`).

## Historique

- 28/11-02/12 : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (v14), GitHub, pass, objets 3D.
- 03/12 : pass, produits, miniatures, vidéo ; chantier 8 abandonné.
- 04/12 : badges, boutique en ligne, œufs, tutoriels, Sommaire, Index, Voyage, arbre des compétences,
  comètes, accueil aéré, île des records, grands carreaux, voyageurs (`Config/TravelerConfig`).
- 04/12 : observatoire en cercle, écran de chargement, vidage par les arbres, rebirth renforcé, Auto
  payant, planètes 6 et 7.
