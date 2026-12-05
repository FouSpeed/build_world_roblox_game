# Avancement : Build a Planet Incremental

Dernière mise à jour : 5 décembre 2026 (arbres rares validés)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9, points 1 à 4
  de la deuxième liste, planètes 6 à 10, arbres rares. 260 tests sur 260 (05/12).
- **En ligne : la version 63** (04/12, publiée par l'utilisateur). Le cercle des planètes, le décor,
  les planètes 6 à 10 et les arbres rares sont dans `main`, **pas republiés**.
- Jeu privé sur Roblox (classé 13+ faute de questionnaire). GitHub : `main` envoyé le 05/12.

## Prochaine étape

- **Point 7** : améliorer le graphisme du décor des planètes (Claude, nouvelle branche ; demandé le
  04/12). Dans Studio, `TestPlanet` choisit la planète, `TestTrees` plante des arbres de toutes
  raretés.
- DA validée (04/12) : 3 créatures neuves chacune ; sol, arbre, décor, couleurs propres ; animaux des
  œufs : mêmes pouvoirs, accessoire au thème (`Themes` dans `GeneratedPlanetConfig`). Éviter un sol
  qui rappelle une autre planète.
- Les nouvelles créatures empruntent une case de l'Index (`standIns` dans `Collection`) : dessins à
  faire. Les 27 places des statues sont prises : une planète à thème de plus demandera d'agrandir l'île.
- Avant l'ouverture au public (le jeu reste privé) :
  - Faits sur roblox.com : pass, produits, badges, miniatures, description et icône (fr et en).
  - **À la main, au moment du passage en public** : envoi de la vidéo (`assets/video/out`,
    `docs/tournage-video.md`).
  - Plus tard : questionnaire de maturité (objets aléatoires payants), passage en public.
- Open Cloud tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Les tests ne chargent pas le client : toujours lancer une partie et lire les erreurs avant de publier.
- Rojo peut rater des modifications, le mode Édition garde d'anciens modules : suivre
  `/tester-studio` : sa comparaison disque / Studio a bien repéré une ligne ratée (05/12).
- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Décor des planètes : fluidité sur téléphone non mesurée ; un arbre ou une machine peut partager la
  case d'un objet du décor.
- Arbres rares (jusqu'à une centaine de pièces en plus) : fluidité sur téléphone non mesurée ; à
  alléger en qualité basse si ça ralentit. L'observatoire ne montre pas leurs ornements.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Le tas de feuilles des animaux flotte au-dessus de leur dos (mesuré jusqu'au repère des étoiles).
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Équilibrage (joueur automatique, sans pass) : Terre en 10 min ; planètes 8 à 10 ralentissent
  (13,6 à 16,9 min) ; aucun œuf acheté sur Terre. 1er rebirth vers 150 min, 2e vers 260 min de plus
  (avant le renfort) ; 3e et 4e non mesurés. Prix des œufs fixes.

## Décisions récentes

- 05/12 : **arbres rares** (`World/TreeAura`), ornements qui s'ajoutent : fleurs (rare), cristaux
  (épique), cercle doré et couronne (légendaire, couronne gardée), comètes (mythique), halo et rayon
  (céleste). Commun et unique inchangés.
- 05/12 : **planète 10** : coffre à jouets (damier jaune et bleu vif), arbres en tour de cubes ;
  ourson, robot à clé, avion en papier ; casquette à hélice (immobile) sur les animaux.
- 05/12 : **planète 9** : nuages au coucher du soleil (sol abricot et pêche, ombres mauves, or),
  arbres-nuages ; mouton-nuage, hirondelle, baleine du ciel ; petit nuage sur les animaux.
- 04/12 : **planète 8** : glacier de gemmes (blanc nacré, turquoise, rose), arbres en gerbe de
  cristaux ; souris, tortue-géode et renard de cristal ; corne de cristal sur les animaux.

## Historique

- 28/11-02/12 : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (v14), GitHub, pass, objets 3D.
- 03/12 : pass, produits, miniatures, vidéo ; chantier 8 abandonné.
- 04/12 : badges, boutique en ligne, œufs, tutoriels, Sommaire, Index, Voyage, arbre des compétences,
  comètes, accueil aéré, île des records, grands carreaux, voyageurs (`Config/TravelerConfig`).
- 04/12 : observatoire en cercle, écran de chargement, vidage par les arbres, rebirth renforcé, Auto
  payant, planètes 6, 7 (conte, champignons) et 8 ; statues sur deux rangées ; décor selon le
  thème, nuages, anneau ou lune (`Planet/Scenery`, `World/SceneryModels`).
