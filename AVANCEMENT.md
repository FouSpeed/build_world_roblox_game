# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo` et **retours de jeu (lot 1)** validés, dans `main`
  (pas envoyés sur GitHub depuis `e514bab`). Tests : 213 réussis (01/12).
- Lot 2 : chantiers 1 à 10 dans `main` (sauvegarde **v12**). Arbre de rebirth essayé en jeu, forme
  refaite en quatre colonnes et validée.

## Prochaine étape : retours lot 2 (une branche et une session par chantier, dans cet ordre)

1-7. ~~Barre de graines, structures E / R / T, œufs et graines par planète, performances,
   animaux, plantation une par une, observatoire~~ : faits. Performances pas essayées en jeu
   sans TestTurbo.
8. ~~Une seule ressource~~ : faite.
9. ~~Arbre de rebirth~~ : fait et validé (racine en haut, 4 colonnes ; `TestRebirthPoints`).
10. ~~Pose automatique des machines~~ : faite et validée (bouton « Poser auto », près des arbres).
11. Tout à la fin : réglage **qualité haute / basse** (téléphone ou ordinateur). Penser à
   l'observatoire : ~14 000 pièces avec les 11 planètes.
   Analyse du concept faite avant (`docs/analyse-jeu.md`) : propositions à trier ensemble.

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
- La Poussière d'étoile ne se voit qu'au marchand et en visite : pas de compteur à l'écran sinon.

## Décisions récentes
- 01/12 : l'arbre de rebirth n'a plus la forme en moulinet (elle rappelait une croix gammée).
  Sans `rojo serve` connecté, Studio garde un code à moitié à jour : on tombe dans le vide.
- 01/12 : **arbre de rebirth** (v12) sur le panneau de l'ancien autel : 1 point par rebirth, 22 cases
  à 1 point (racine +10 % vitesse, branches Vitesse, Animaux, Construction, Planète, en moulinet).
  Arbre complet : +5 % de vitesse par point gardé. Les achats de l'autel sont rendus en points.
- 01/12 : une seule ressource, la **Poussière d'étoile** (planètes terminées et niveaux de Nexus),
  versée tout de suite (`data.stardust`, nombre à virgule). Plus de sacs ; les ramasseurs restent sur
  la planète en cours. Le marchand garde ses 28 améliorations en onglets par planète (`Family`).

- 01/12 : plus de recycleurs (v10 : devenus ramasseurs) ; un ramasseur porte 5 feuilles au plus.
  Une feuille peut en valoir plusieurs (`value`). Déblocage selon `bestPlanet`.
- 01/12 : Rojo marche (`rojo serve`) ; tests en mode Play (en Edit, `require` garde l'ancien code) ;
  jeu pas publié : on peut changer la sauvegarde librement.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8 ; arbre en trop, « Max » ≤ 100, arbres rangés liés à leur planète).
- 01/12 : lot 2, chantiers 1 à 7 (barre de graines, structures E / R / T, œufs et graines par
  planète v9, performances, animaux v10, plantation une par une, observatoire sans pages) ; 209 tests.
- 01/12 : lot 2, chantiers 8 (une seule ressource, v11) et 9 (arbre de rebirth, v12) ; 212 tests.
- 01/12 : lot 2, chantier 10 (bouton « Poser auto » des machines) ; 213 tests.
