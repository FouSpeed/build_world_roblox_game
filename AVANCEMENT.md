# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 6** validées, dans `main` et sur GitHub (dernière fusion envoyée `1ea6cfc`).
- Phase **7** (refonte « dopamine », `PROMPT.md` section 13) : fusionnée et envoyée le 30/11 (`7b7488e`),
  sauvegarde v6 : 10 planètes puis Nexus à niveaux, composteur seul, créatures seule source de pièces,
  rebirth et autel, œufs et graines sur 9 structures de l'île, panneaux au lieu des marchands.
- Phase **8** (`PROMPT.md` section 14, branche `phase-8`, pas encore fusionnée) : étapes 1 et 2 validées par
  l'utilisateur le 01/12. Sauvegarde v7 (`starterGolden`).
  - dorée garantie près du joueur à 20 s de la 1re partie (flèche du tutoriel), premier œuf au moins Rare ;
    dorées et arc-en-ciel s'enfuient (8 s / 12 s) en tremblant ;
  - créatures : 1 pour 40 cases posées (8 à 60), apparitions proportionnelles, réparties loin des autres ;
  - pluie de comètes sur l'île (`CometShower`) : annonce 30 s, bouton « Aller sur l'île », 10 comètes à soi ;
  - aides Studio `TestRare`, `TestComets` ; pense-bête `COMMANDES.md` ;
  - compétences en un appui, barre « Aller à » (île / observatoire / planète) : validés ;
  - étape 3, bonus d'amis (`FriendBonus`, +10 %/ami, 3 max, pas hors ligne, icône 👥) : à essayer à 2 ;
  - étape 4, classements : liste des joueurs (Rebirths, Planète) et panneau du top 10 mondial sur l'île
    (`Leaderboards`, magasins « _Studio » dans Studio, aide `TestBoard`) : à regarder par l'utilisateur.
- Tests : 181 réussis (01/12). Joueur automatique : Terre 9-10 min, planètes 9 à 16 min (marges du test :
  8-15 et 8-22 min). L'utilisateur : Terre en 10-15 min (avant les créatures), panneaux jugés bien.

## Prochaine étape

1. **Phase 8** : l'utilisateur essaie le bonus d'amis (2 joueurs) et le panneau du classement, puis
   étape 5 (mesure des premières minutes), puis fusion de `phase-8` dans `main` avec son accord.
2. Identifiants de la boutique dans `src/shared/Config/StoreConfig.luau` (l'utilisateur crée les 4 pass et
   2 produits, `README.md`, « Boutique Robux »), puis vraie fenêtre d'achat de test (`TestStore` retiré).

## Problèmes ouverts

- Boutique : vraie fenêtre d'achat, reçus, prix et contrôle de pays jamais essayés (identifiants à 0).
- Avec `TestStore` et l'accès de Studio aux API activé, les achats d'essai vont dans la vraie sauvegarde.
- Nexus à 2 904 tuiles : jamais mesuré sur téléphone. Rythme réel des planètes 2 à 11 et gain d'un
  rebirth à confirmer en jouant (le joueur automatique ne garde ni animaux ni compétences).
- Structures de l'île et autel : achats sur place vérifiés par les tests seulement.
- Studio n'affiche plus le bouton Rojo : `rojo build` puis rouvrir (ou recopie par le serveur MCP pour un
  petit changement) ; vérifier que Studio a le nouveau code avant de tester.
- Visites : « amis » jamais essayé avec de vrais amis ; jamais plus de 2 joueurs.
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : la liste des joueurs de Roblox cache le haut des boutons de droite sur PC : laissé ainsi.
- 01/12 : créatures proportionnelles aux cases posées (demande de l'utilisateur) ; pluie de comètes
  ~2 500 pièces sur la Terre jugée acceptable ; compétences en un seul appui.
- 30/11, phase 8 : contenu d'après `docs/conseils-youtube.md` (section 14 de `PROMPT.md`). Écartés pour
  l'instant : aide entre joueurs, consommables, simplification des monnaies, nouveau nom.
- 30/11, phase 7 : jeu non publié, conversion des sauvegardes simple. Choix de Claude : nom Nexus,
  comètes, prix de l'autel, décollage qui garde +5 niveaux de compétence et +25 % de sac.
- Une branche par phase ; fusion dans `main` seulement après test et accord.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (sauvegarde v6), panneau des créatures corrigé.
- 30/11 : récapitulatif de 20 vidéos YouTube de conseils (Claude, Tizzy RBLX…) dans
  `docs/conseils-youtube.md`, avec des pistes pour le jeu (section 7, rien de décidé).
