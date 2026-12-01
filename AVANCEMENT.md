# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2 (chantiers 1 à 10) validés,
  dans `main` (sauvegarde **v12**, pas envoyés sur GitHub depuis `e514bab`). Tests : 217 réussis (02/12).
- Analyse du concept (`docs/analyse-jeu.md`) : **toutes les propositions validées** le 02/12.
- Chantier 1 de la sortie, **qualité haute / basse**, validé ; branche `feature/qualite-graphique`
  pas encore fusionnée (fusion à proposer).

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1. ~~Qualité haute / basse~~ : faite et validée (Paramètres → Affichage). Mesure sur téléphone à
   faire après la publication.
2. **Simplifier ce qu'on voit** : chaque système apparaît quand il devient utile (marchand au premier
   décollage, arbre au premier rebirth…) ; moins de bonus mais plus forts, gros chiffres abrégés ;
   un seul mot pour le rebirth, cristaux cachés ou supprimés ; titre « Build a Planet ».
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
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Le ramasseur ne montre pas les feuilles qu'il porte (pour les graphismes).
- La Poussière d'étoile ne se voit qu'au marchand et en visite : pas de compteur à l'écran sinon.

## Décisions récentes
- 02/12 : **qualité basse** = une pièce par tuile (4 sinon) et sans motifs, observatoire en grandes
  tuiles (6 par arête). Basse par défaut sur appareil tactile ; choix gardé par type d'appareil
  (`data.quality`, sans changer de version). Nexus : 12 300 → 5 100 pièces ; observatoire
  15 900 → 6 600.
- 02/12 : toutes les propositions de `docs/analyse-jeu.md` validées ; ordre ci-dessus.
- 01/12 : **arbre de rebirth** (v12) : 1 point par rebirth, 22 cases à 1 point, quatre colonnes (plus
  de moulinet, il rappelait une croix gammée). Arbre complet : +5 % de vitesse par point gardé.
- 01/12 : une seule ressource, la **Poussière d'étoile** (`data.stardust`, nombre à virgule), versée
  tout de suite. Le marchand garde ses 28 améliorations en onglets par planète (`Family`).
- 01/12 : Rojo marche (`rojo serve`) ; sans lui connecté, Studio garde un code à moitié à jour. Tests
  en mode Play (en Edit, `require` garde l'ancien code). Jeu pas publié : sauvegarde modifiable.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8 ; arbre en trop, « Max » ≤ 100, arbres rangés liés à leur planète).
- 01/12 : lot 2, chantiers 1 à 7 (barre de graines, structures, œufs et graines par planète v9,
  performances, animaux v10, plantation une par une, observatoire sans pages) ; 209 tests.
- 01/12 : lot 2, chantiers 8 (une seule ressource, v11), 9 (arbre de rebirth, v12) et 10 (« Poser
  auto ») ; 213 tests. Analyse du concept (`docs/analyse-jeu.md`).
- 02/12 : propositions de l'analyse validées ; chantier 1 de la sortie (qualité haute / basse) ;
  217 tests.
