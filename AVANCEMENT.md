# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8**, **mode Auto** et ses réglages validés, dans `main` et sur GitHub (`e514bab`).
  Phase 7 : 10 planètes puis Nexus à niveaux, créatures seule source de pièces, rebirth et autel.
  Phase 8 (`PROMPT.md` section 14), sauvegarde v7 : dorée garantie, rares qui s'enfuient, comètes,
  amis, classements, mesure des premières minutes. Aides Studio : pense-bête `COMMANDES.md`.
- Mode Auto : déblocage par 👍 + ⭐ favori (`AutoUnlock`, gardé dans `autoUnlocked`), pilote
  automatique (`Autopilot`, module pur) qui contourne arbres, machines et panneau.
- Réglages Auto (fusionnés) :
  - le pilote n'entre jamais dans le portail (`PlanetSim.autoForbidden`, zone réservée au pilote) ;
  - le bouton Auto ouvre une fenêtre de choix (`AutoMenu`) : 🧱 blocs, 🍂 feuilles et composteur,
    🦋 créatures, ✨ tout (qui chasse aussi les créatures), ⏹ arrêter ; choix gardé le temps de la partie ;
  - créatures proportionnelles à la part de planète complétée (`Creatures.luau`, `CreatureConfig`) :
    au moins 3, 1 pour 25 cases à 100 %, au plus 60. Terre : 3 → 4 (20 %) → 12 (60 %) → 19.
- Branche **`feature/test-rapide`**, pas encore fusionnée : aide Studio **`TestTurbo`** (module
  `Turbo`) : tout ×N (machines, animaux, feuilles, ressources, pièces, XP, arbres, créatures), marche
  ×3 au plus ; coupée pendant les tests (`RunAll`). Vérifiée en partie (marche 16 → 48).
- Tests : 196 réussis (01/12). Auto « tout » 10 min sur la Terre : 240 cases, jamais bloqué, jamais
  dans le portail. Joueur automatique : Terre 10,6 à 11,5 min, planètes 9 à 18,5 min.

## Prochaine étape

1. **L'utilisateur** essaie `TestTurbo` en jouant (`COMMANDES.md`), puis dit oui à la fusion de
   `feature/test-rapide` ; **Claude** la fait (`git merge --no-ff`) et supprime la branche.
2. **Graphismes** à améliorer : à préciser avec l'utilisateur (nouvelle branche `feature/graphismes`).
3. Ensuite seulement, boutique : **l'utilisateur** crée 4 pass et 2 produits (`README.md`, « Boutique
   Robux ») ; **Claude** met leurs identifiants dans `StoreConfig.luau`, vraie fenêtre d'achat
   (`TestStore` retiré).

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script (on croit le joueur) ; la vraie
  fenêtre de favori (`PromptSetFavorite` avec `game.PlaceId`) jamais essayée, jeu pas publié.
- Créatures : 3 au début, donc moins de pièces au départ (Terre ~1 min plus longue). L'amélioration
  « +1 créature » n'accélère pas leur arrivée : +10 achetées au début mettent ~1 min à venir.
- Classement réel (magasins triés de Roblox) jamais essayé : Studio n'a pas accès aux données.
- Mesure : chiffres jamais vus dans le Creator Dashboard (jeu pas publié). Dans Studio, `TestCoins`
  fait partir « première créature » trop tôt.
- Bonus d'amis et visites jamais essayés avec de vrais amis ; jamais plus de 2 joueurs.
- Boutique : vraie fenêtre d'achat, reçus, prix et contrôle de pays jamais essayés (identifiants à 0) ;
  avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Nexus (jusqu'à 60 créatures) jamais mesuré sur téléphone. Rythme réel des planètes 2 à 11 et gain
  d'un rebirth à confirmer en jouant.
- Studio n'affiche plus le bouton Rojo : `rojo build` puis rouvrir. Un module déjà chargé reste en
  mémoire : pour relancer des tests modifiés sans rouvrir, en lancer une copie (`Tests:Clone()`).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : Auto « tout » chasse aussi les créatures (la plus proche entre feuille et créature).
  Le choix du mode n'est pas sauvegardé (« tout » à chaque partie).
- 01/12 : créatures selon la part de planète complétée (minimum 3) ; vitesse d'apparition pareil,
  même délai par créature qu'avant (2,5 s pour 8).
- 01/12 : graphismes et réglages du mode Auto avant les objets payants.
- 01/12 : Auto bloqué tant que le favori n'est pas accepté (demande de l'utilisateur, prévenu que les
  règles de Roblox interdisent de gonfler artificiellement les J'aime). Auto = pilote automatique
  (vitesse normale), pas un ramassage à distance. Pas de rejoindre la communauté.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (sauvegarde v6).
- 30/11 : récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`), cahier de la phase 8.
- 01/12 : phase 8 (sauvegarde v7, mesure, amis, classements) validée, fusionnée et envoyée ; 186 tests.
- 01/12 : mode Auto (J'aime + favori, pilote automatique), validé ; 192 tests.
- 01/12 : réglages Auto (sans portail, au choix) et créatures selon l'avancement, validés, fusionnés
  et envoyés ; 195 tests. Puis aide `TestTurbo` (branche `feature/test-rapide`) ; 196 tests.
