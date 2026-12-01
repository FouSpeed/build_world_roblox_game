# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8** validées, dans `main` et sur GitHub (dernière fusion envoyée `484ed57`, phase 8).
  Phase 7 : 10 planètes puis Nexus à niveaux, créatures seule source de pièces, rebirth et autel.
- Phase **8** (`PROMPT.md` section 14), sauvegarde v7 : dorée garantie, premier œuf Rare, rares qui
  s'enfuient, créatures 1 pour 40 cases, pluie de comètes (`CometShower`), compétences en un appui,
  barre « Aller à », bonus d'amis (`FriendBonus`, badge 👥 toujours visible), classements
  (`Leaderboards`), mesure des premières minutes (`Onboarding`, `[Mesure] …` dans le journal de Studio).
  Aides Studio `TestRare`, `TestComets`, `TestBoard` ; pense-bête `COMMANDES.md`.
- **Mode Auto** validé, fusionné dans `main` et envoyé (`976a9ed`) : bouton
  🔒 Auto à côté de la Boutique ; fenêtre « 👍 Tu aimes le jeu ? Oui » + « ⭐ favori ? Oui »
  (`AutoUnlock`, vrai favori Roblox, simulé dans Studio) ; débloqué pour toujours (`autoUnlocked`,
  champ ajouté sans changer de version). Pilote automatique (`Autopilot`, module pur) : pose les blocs,
  ramasse les feuilles, vide tout le sac au composteur, contourne arbres, machines et panneau ; les
  commandes du joueur reprennent la main ; seulement sur sa planète en cours.
- Tests : 192 réussis (01/12). Auto seul 10 min sur la Terre : 243 cases, jamais bloqué. Joueur
  automatique : Terre 9-10 min, planètes 9 à 16 min.

## Prochaine étape

Branche `feature/auto-reglages` déjà créée (seul ce carnet y est modifié). Dans l'ordre :

1. **Mode Auto, portail** : le pilote entre parfois dans le portail et part sur la planète principale.
   Il doit éviter le portail (comme les arbres et machines) et ne jamais changer de planète.
2. **Mode Auto, au choix** : le joueur choisit ce qu'il automatise : poser les blocs ; ramasser les
   feuilles et les recycler au composteur ; attraper les papillons (créatures) ; ou tout (mode actuel).
3. **Créatures selon l'avancement** : aujourd'hui `Creatures.luau` fait cases posées ÷ 40, avec au
   moins 8 (`MinCount`) et au plus 60. Sous 320 cases, c'est toujours 8 (sans doute toute
   la Terre : à vérifier) : l'utilisateur ne voit pas de différence. Voulu : nombre et vitesse d'apparition proportionnels au
   % de planète complétée (60 % ⇒ environ 3 fois plus qu'à 20 %), sur chaque planète. Revoir le
   minimum (petit au début) et le maximum ; garder la limite de fluidité (60) et l'essayer sur le Nexus.
4. **Graphismes** à améliorer (à préciser avec l'utilisateur) avant la boutique.
5. Ensuite seulement, boutique : **l'utilisateur** crée 4 pass et 2 produits (`README.md`, « Boutique
   Robux ») ; **Claude** met leurs identifiants dans `StoreConfig.luau`, vraie fenêtre d'achat
   (`TestStore` retiré).

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script (on croit le joueur) ; la vraie
  fenêtre de favori (`PromptSetFavorite` avec `game.PlaceId`) jamais essayée, jeu pas publié.
- Classement réel (magasins triés de Roblox) jamais essayé : Studio n'a pas accès aux données.
- Mesure : chiffres jamais vus dans le Creator Dashboard (jeu pas publié). Dans Studio, `TestCoins`
  fait partir « première créature » trop tôt.
- Bonus d'amis et visites jamais essayés avec de vrais amis ; jamais plus de 2 joueurs.
- Boutique : vraie fenêtre d'achat, reçus, prix et contrôle de pays jamais essayés (identifiants à 0) ;
  avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Nexus à 2 904 tuiles (jusqu'à 60 créatures) jamais mesuré sur téléphone. Rythme réel des planètes 2 à
  11 et gain d'un rebirth à confirmer en jouant.
- Studio n'affiche plus le bouton Rojo : `rojo build` puis rouvrir, vérifier le code et le journal.
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : graphismes et réglages du mode Auto avant les objets payants.

- 01/12 : Auto bloqué tant que le favori n'est pas accepté (demande de l'utilisateur, prévenu que les
  règles de Roblox interdisent de gonfler artificiellement les J'aime). Auto = pilote automatique
  (vitesse normale), pas un ramassage à distance. Pas de rejoindre la communauté.
- 01/12 : badge d'amis toujours visible, « +0 % » sans ami ; mesure arrêtée au premier décollage.
- 01/12 : créatures proportionnelles aux cases posées ; pluie de comètes ~2 500 pièces sur la Terre.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (sauvegarde v6).
- 30/11 : récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`), cahier de la phase 8.
- 01/12 : phase 8 (sauvegarde v7, mesure, amis, classements) validée, fusionnée et envoyée ; 186 tests.
- 01/12 : mode Auto (J'aime + favori, pilote automatique), validé ; 192 tests.
