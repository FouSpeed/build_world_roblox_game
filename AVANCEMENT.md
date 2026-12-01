# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2 validés, dans `main`
  (sauvegarde **v13**, pas envoyés sur GitHub depuis `e514bab`). Tests : 221 réussis (02/12).
- Sortie, chantiers **1 (qualité haute / basse)** et **2 (simplifier ce qu'on voit)** validés et
  fusionnés dans `main`.

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1. ~~Qualité haute / basse~~ : fait. Mesure sur téléphone à faire après la publication.
2. ~~Simplifier ce qu'on voit~~ : fait (systèmes qui apparaissent au bon moment, chiffres abrégés,
   cristaux cachés, 41 bonus au lieu de 68).
3. **Graphismes et sons** ensemble (sons gratuits de Roblox), animations aux moments forts.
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
- Le ramasseur ne montre pas les feuilles qu'il porte (pour les graphismes).
- La Poussière d'étoile ne se voit qu'au marchand et en visite : pas de compteur à l'écran sinon.
- Prix des œufs fixes tout le jeu (150 à 90 000) : les chiffres ne grossissent pas assez (à régler
  avec l'économie, plus tard). Le portail de l'observatoire reste ouvert dès le début (seul le
  bouton 🔭 est caché).

## Décisions récentes
- 02/12 : **v13, moins de bonus mais plus forts** : compétences 9 → 5 (+10 %, sac +15 %, une
  seule page) ; reliques 6 → 4 (+25 % à +125 %, 4 socles) ; marchand 28 → 7 (+20 %, deux « tout
  +5 % » sans fin). Tout est rendu (points, Poussière d'étoile, niveaux de reliques). Chaque
  décollage donne aussi, sans l'afficher, +10 % de portée et +10 % de blocs en bonus (garde le
  rythme : planètes en 10 à 19 min). Robot de test : dépense son surplus dans le ciel.
- 02/12 : **ouverture progressive** (`Unlocks`) : marchand des planètes et observatoire au premier
  décollage, arbre de rebirth à Nexus, compétences au niveau 2, animaux au premier œuf ; panneaux
  fermés avec une ligne 🔒. Chiffres abrégés dès 10 000 (« 12,3 K »), cristaux cachés.
- 02/12 : **qualité basse** = une pièce par tuile et sans motifs ; basse par défaut sur tactile.
- 01/12 : arbre de rebirth (v12) et une seule ressource, la Poussière d'étoile (v11).

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8) ; lot 2, chantiers 1 à 10 (v9 à v12) ; 213 tests. Analyse du concept
  (`docs/analyse-jeu.md`). Rojo marche (`rojo serve`) ; tests en mode Play.
- 02/12 : propositions de l'analyse validées ; chantiers 1 (qualité) et 2 (simplifier, v13) de la
  sortie ; 221 tests.
