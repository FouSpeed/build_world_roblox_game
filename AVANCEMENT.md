# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, retours de jeu lots 1 et 2, chantiers de sortie **1 à 7**
  (qualité, simplifier, graphismes et sons, créatures au centre, revenir chaque jour, social,
  boutique) dans `main` (sauvegarde **v14** + champs des chantiers 5 et 7).
- `main` envoyé sur GitHub le 02/12 (`44a58b4`). Tests : 244 réussis (02/12).

## Prochaine étape : chantier 8 de la sortie

- **L'utilisateur** fait jouer 3 ou 4 enfants sans rien leur expliquer, avec la fiche
  `docs/fiche-observation-enfants.md`, et rapporte ses notes (lignes « non », blocages, ennui,
  réponses 1, 3 et 4).
- **Claude** corrige ensuite ce qui les bloque, une correction à la fois, chacune essayée.
- Avant la séance si l'utilisateur le veut : la liste des joueurs cache le bouton « Machines ».
- Après publication, l'utilisateur crée 5 pass, 3 produits et 10 badges (`README.md`).

## Problèmes ouverts

- Interface : la liste des joueurs de Roblox (en haut à droite) recouvre le bouton « Machines ».
- Jamais essayés pour de vrai : classements et records entre serveurs, Creator Dashboard, bonus
  d'amis et visites à plus de 2, aide entre amis et animal qui suit à 2 joueurs, boutique (pas
  essayée par l'utilisateur ; dorées vues seulement en tests), badges (identifiants à 0),
  téléphone, vraie sauvegarde (cadeau du jour compris), manette, anglais.
- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Boutons 🎁 et 📖 : le clic n'a pas pu être essayé par Claude (souris simulée sans effet).
- Avec `TestStore`/`TestBuy` et l'accès de Studio aux API, les achats d'essai vont dans la vraie
  sauvegarde (un boost de 30 min et 100 de poussière d'étoile ajoutés le 02/12).
- Manette : E et R utilisent le même bouton X aux structures.
- Sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : l'utilisateur veut à terme un son à chaque action (achats, plantation, pose, fusion…).
- Prix des œufs fixes (150 à 90 000) : les chiffres grossissent peu. Portail de l'observatoire
  ouvert dès le début (seul le bouton 🔭 est caché).
- Rythme : la Terre en 10,4 min, les planètes 9 et 10 à peine 2× plus rapides (test à la limite).

## Décisions récentes

- 02/12 : colonne de gauche du HUD empilée : « Aller à » et 👥 se rangent sous le boost et la
  créature recherchée (`Menus.leftColumn` → `TravelBar:place`, `FriendBadge:place`).
- 02/12 : **boutique à 8 articles** (`PROMPT.md` § 9) : les 6 prêts, plus la **pluie dorée**
  (99 R, 3 min, tout le serveur) et le pass **grosses créatures** (149 R, taille tirée deux fois).
- 02/12 : **social** : en visite, on attrape les créatures de l'ami (pièces à l'ami, 50 % au
  visiteur, `CreatureConfig.HelperShare`) ; le meilleur animal suit son joueur (`PetFollowers`).

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  conseils de 20 vidéos (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) ; mode Auto ; `TestTurbo` ; lots 1 et 2 de
  retours (v8 à v12) ; 213 tests ; analyse du concept (`docs/analyse-jeu.md`) ; Rojo marche.
- 02/12 : chantiers 1 à 7 (qualité v13, sons, créatures au centre v14, cadeau du jour 🎁 sans
  série, carnet 📖 à 5 pages, 10 badges, social, boutique) ; 244 tests.
- 02/12 : panneaux « Aller à » / 👥 qui ne chevauchent plus le boost ; fiche d'observation pour
  les enfants ; `main` envoyé sur GitHub.
