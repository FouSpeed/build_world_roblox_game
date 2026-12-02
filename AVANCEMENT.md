# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2 validés, dans `main`
  (sauvegarde **v13**, pas envoyés sur GitHub depuis `e514bab`). Tests : 222 réussis (02/12).
- Sortie, chantiers **1 (qualité)**, **2 (simplifier ce qu'on voit)** et **3 (graphismes et sons)**
  validés et fusionnés dans `main`.

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1-3. ~~Qualité~~, ~~simplifier ce qu'on voit~~, ~~graphismes et sons~~ : faits.
4. **Créatures au centre** : plus de variété, petits combos, chasse à la rare.
5. **Revenir chaque jour** : cadeau quotidien, série de connexions, badges ; carnet de collection
   (animaux, arbres, créatures rares) avec une récompense par page.
6. **Social, sans échanges** : aider un ami à attraper ses créatures, meilleur animal qui suit sur
   l'île, planètes des autres visibles autour de l'île avec leur pourcentage.
7. **Boutique** (l'utilisateur crée 4 pass et 2 produits, `README.md`).
8. **Faire jouer 3 ou 4 enfants** sans rien leur expliquer, puis corriger ce qui les bloque.

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Créatures : 3 au début (Terre ~1 min plus longue) ; « +1 créature » n'accélère pas leur arrivée.
- Jamais essayés pour de vrai : classements, mesure dans le Creator Dashboard, bonus d'amis et
  visites à plus de 2, boutique (identifiants à 0), téléphone, vraie sauvegarde, manette, anglais.
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : pas encore un son pour chaque action (achats, plantation, pose de blocs, fusion…).
  L'utilisateur veut à terme un son à chaque action ; à faire dans un chantier plus tard.
- Prix des œufs fixes (150 à 90 000) : les chiffres grossissent peu. Portail de l'observatoire
  ouvert dès le début (seul le bouton 🔭 est caché).

## Décisions récentes
- 02/12 : **graphismes et sons** : sons gratuits de Roblox (Pro Sound Effects, APM, DistroKid ;
  liste dans `src/client/Audio.luau`), musique calme en boucle, réglages Musique et Bruitages
  (`muted`, sans changer de version). Fanfare et rayons dès **épique** (pas rare : trop souvent
  avec les œufs automatiques). Flash et secousse au décollage, confettis à la planète terminée.
  Le ramasseur porte 1 à 4 feuilles ; compteur de Poussière dès la première gagnée.
- 02/12 : **v13, moins de bonus mais plus forts** : compétences 9 → 5 (+10 %, sac +15 %, une
  seule page) ; reliques 6 → 4 (+25 % à +125 %, 4 socles) ; marchand 28 → 7 (+20 %, deux « tout
  +5 % » sans fin). Tout est rendu (points, Poussière d'étoile, niveaux de reliques). Chaque
  décollage donne aussi, sans l'afficher, +10 % de portée et +10 % de blocs en bonus (garde le
  rythme : planètes en 10 à 19 min). Robot de test : dépense son surplus dans le ciel.
- 02/12 : **ouverture progressive** (`Unlocks`) : marchand des planètes et observatoire au premier
  décollage, arbre de rebirth à Nexus, compétences au niveau 2, animaux au premier œuf ; panneaux
  fermés avec une ligne 🔒. Chiffres abrégés dès 10 000 (« 12,3 K »), cristaux cachés.
- 02/12 : **qualité basse** = une pièce par tuile et sans motifs ; basse par défaut sur tactile.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8) ; lot 2, chantiers 1 à 10 (v9 à v12) ; 213 tests. Analyse du concept
  (`docs/analyse-jeu.md`). Rojo marche (`rojo serve`) ; tests en mode Play.
- 02/12 : propositions de l'analyse validées ; chantiers 1 (qualité) et 2 (simplifier, v13) de la
  sortie ; 221 tests. Puis chantier 3 (graphismes et sons) ; 222 tests.
