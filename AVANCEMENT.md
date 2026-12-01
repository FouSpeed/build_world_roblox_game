# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo` et **retours de jeu (lot 1)** validés, dans `main`
  (pas envoyés sur GitHub depuis `e514bab`). Sauvegarde **v10**. Tests : 209 réussis (01/12).
- Lot 2 : chantiers 1 à 7 faits et dans `main` (voir l'historique).

## Prochaine étape : retours lot 2 (une branche et une session par chantier, dans cet ordre)

1-7. ~~Barre de graines, structures E / R / T, œufs et graines par planète, performances,
   animaux, plantation une par une, observatoire~~ : faits. Performances pas essayées en jeu
   sans TestTurbo.
8. **Une seule ressource** commune, versée directement dans l'inventaire (plus de tas à ramasser).
9. **Arbre de rebirth** à la place de l'autel : 1 point par rebirth, racine puis cases voisines
   (bonus de l'autel, plus d'animaux sur la planète, vitesse et portée de pose des blocs,
   composteurs en plus…). Règle aussi le premier rebirth où rien n'est achetable.
10. Tout à la fin : réglage **qualité haute / basse** (téléphone ou ordinateur). Penser à
   l'observatoire : ~14 000 pièces avec les 11 planètes.

Ensuite : graphismes, puis boutique (l'utilisateur crée 4 pass et 2 produits, `README.md`).

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Créatures : 3 au début (Terre ~1 min plus longue) ; « +1 créature » n'accélère pas leur arrivée.
- Jamais essayés pour de vrai : classements, mesure dans le Creator Dashboard, bonus d'amis et
  visites à plus de 2, boutique (identifiants à 0), téléphone, vraie sauvegarde, manette, anglais.
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Le ramasseur ne montre pas les feuilles qu'il porte (idée pour les graphismes).

## Décisions récentes

- 01/12 : planète pleine, « Planter tout » tire une graine toutes les `Tree.ExtraDelay` (0,8 s), la
  meilleure d'abord, sans les graines du vide. Échange auto : part tout de suite ; sinon une
  question d'abord, et chaque échange proposé met la suite en pause. Le bouton devient « Arrêter ».
- 01/12 : plus de recycleurs (v10 : devenus ramasseurs, même rareté et étoiles). Le ramasseur porte
  au plus `AnimalConfig.CarryLeaves` (5) feuilles puis les vide au composteur le plus proche ; il
  garde son élan sur le trajet (rendement inchangé).
- 01/12 : une feuille peut valoir plusieurs feuilles (`value`) ; le maximum au sol, le sac et
  les ramasseurs comptent en feuilles ; le niveau des arbres n'est pas plafonné.
- 01/12 : déblocage selon `bestPlanet` (planète la plus loin atteinte) ; graines limitées aux types ouverts.
- 01/12 : Rojo marche (`rojo serve`) ; tests en mode Play (en Edit, `require` garde l'ancien code) ;
  jeu pas publié : on peut changer la sauvegarde librement.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8 ; arbre en trop, « Max » ≤ 100, arbres rangés liés à leur planète).
- 01/12 : lot 2, chantiers 1 à 3 (barre de graines, structures E / R / T : R ouvre 3 œufs payés
  ensemble, T s'arrête sans pièces ; œufs et graines par planète, v9) ; 205 tests.
- 01/12 : lot 2, chantiers 4 (performances), 5 (animaux, v10) et 6 (planète pleine : graines
  plantées une par une) ; 210 tests.
- 01/12 : lot 2, chantier 7 (observatoire : toutes les planètes d'un coup sur deux arcs, plus de
  pages) ; 209 tests.
