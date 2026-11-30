# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0 à 3** (gravité, boucle de base, animaux et arbres, compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (planètes terminées, marchand, observatoire, reliques, planètes sans fin) : validée, dans
  `main` et sur GitHub (29/11, fusion `b31907e`).
- Phase **5** (visites entre joueurs) : validée, dans `main` et sur GitHub (29/11, fusion `e558754`).
- Phase **6** (boutique Robux) : validée, dans `main` et sur GitHub (29/11, fusion `1ea6cfc`).
  Identifiants des pass et produits pas encore remplis.
- Derniers tests : 158 réussis (29/11, sauvegarde en version 5 : `passes`, `boost`, `voidSeeds`,
  `receipts`). Boutique d'essai en jeu (Studio, 1 joueur, français) : pass pièces, boost, achat et
  plantation d'une graine du vide, arbre unique, joueur concerné, hors ligne 12 h ; aucune erreur.

- Phase **7** (refonte « dopamine », `PROMPT.md` section 13), branche `phase-7`. Étape 1 codée (30/11) :
  dix planètes de 486 à 1 944 tuiles, composteur seule machine (les autres remboursées, sauvegarde v6),
  décollage qui garde pièces, composteur et sac, feuilles ×2, aimant 7 studs, sac 50, cristal +60 % de
  vitesse, panneau « 🍂/s → 🧱/s ». 154 tests réussis ; joueur automatique : Terre en 11-12 min, puis
  11 à 17 min par planète, de 38 à 117 tuiles/min. Essayée par l'utilisateur (30/11) : bien, Terre en
  10-15 min (temps à revoir quand les créatures donneront les pièces, étape 3).
- Étape 2 codée (30/11) : barre de graines en bas (toucher une graine, puis une case verte ; on
  enchaîne), « Planter tout », une case d'écart entre arbres et composteur, portée de pose 24 studs,
  « Équiper les meilleurs », équipement automatique après un œuf, « Tout fusionner », puissance des
  animaux, outil d'essai `TestSeeds`. 157 tests réussis ; « Planter tout » vérifié en jeu (Studio).

- Étape 3 codée (30/11) : créatures à attraper, seule source de pièces (papillons, lucioles, scarabées,
  poissons volants, salamandres, lucioles cosmiques ; 8 à 15 à la fois). Attrapées en passant à 7 studs
  ou en appuyant dessus (16 studs, vérifié par le serveur) ; dorée ×10 (1/50), arc-en-ciel ×50
  (1/500) ; 15 pièces sur la Terre, ×2 par planète ; les ramasseurs en attrapent (seul revenu hors
  ligne). Plus de pièces des arbres. 157 tests réussis ; joueur automatique : Terre 10 min, planètes
  9 à 21 min (marges du test élargies : 9-15 et 8-22 min).

## Prochaine étape

1. L'utilisateur essaie les étapes 2 et 3 (`TestSeeds` pour des graines). Puis étape 4 : planète 11 à
   niveaux et Éclats de noyau.
2. Après la phase 7 : identifiants de la boutique (`README.md`, « Boutique Robux ») dans
   `src/shared/Config/StoreConfig.luau`, puis vraie fenêtre d'achat de test (`TestStore` retiré).

## Problèmes ouverts

- Boutique : vraie fenêtre d'achat, vrais reçus Roblox, prix affichés par Roblox et vrai contrôle de pays
  jamais essayés (identifiants à 0 : « Bientôt »). La glisse des feuilles du ramassage automatique n'a pas
  été jugée à l'œil. Un pass acheté sur le site pendant une partie ne s'active qu'à la connexion suivante.
- Avec `TestStore` et l'accès de Studio aux API activé, les achats d'essai vont dans la vraie sauvegarde.
- Le boost fait tomber plus de graines par minute (voulu, `PROMPT.md` 9) sans changer les chances.
- Durées, prix du marchand et production des ressources calculés sur des parties simulées : à confirmer en
  jouant (le joueur automatique n'achète aucune amélioration de planète).
- À partir de la planète 9, les feuilles freinent la construction : un atout « feuilles » n'a pas été
  mesuré. Changer les listes de `GeneratedPlanetConfig` change des planètes existantes : à figer avant
  publication.
- Studio n'affiche plus le bouton Rojo : reconstruire avec `rojo build` et rouvrir, ou recopier les scripts
  par le serveur MCP ; vérifier avant de tester que Studio a le nouveau code.
- Observatoire et flèches pas essayés au doigt ; une page de cinq planètes fait jusqu'à 10 000 éléments.
- Visites : « amis » jamais essayé avec de vrais amis ; jamais plus de 2 joueurs. Un client trafiqué
  pourrait approcher une planète fermée, sans rien recevoir ni modifier.
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- 30/11, phase 7 : 10 planètes puis une planète 11 à niveaux ; rebirth = retour planète 1 (niveaux
  demandés 1, 5, 10, 15…) avec points de rebirth ; pièces par créatures à attraper ; composteur seule
  machine ; jeu non publié, conversion des sauvegardes simple. Détails : `PROMPT.md` section 13.

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée perdue. Détails : `PROMPT.md` 6 à 9.
- 29/11, boutique : graines toujours directement en inventaire (le ramassage automatique n'agit que sur
  les feuilles et ressources) ; arbre unique = 2 × céleste, ressource comprise, mêmes graines qu'un
  céleste ; joueur concerné : graines du vide gardées mais non plantables ; « arbre du vide » violet à
  anneau tournant ; bouton « Boutique » en haut à gauche, temps du boost dessous ; le boost accélère aussi
  la marche des animaux ; sans le pass, les animaux 4 et 5 restent enregistrés mais au repos.

## Historique

- 28/11 : phases 0 à 3 dans `main`. 29/11 : phases 4 (sauvegarde v4), 5 et 6 (sauvegarde v5)
  validées.
