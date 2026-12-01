# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 7** validées, dans `main` et sur GitHub (dernière fusion envoyée `7b7488e`, phase 7 :
  10 planètes puis Nexus à niveaux, créatures seule source de pièces, rebirth et autel, sauvegarde v6).
- Phase **8** (`PROMPT.md` section 14) sur la branche **`phase-8`**, pas fusionnée, rien envoyé.
  Sauvegarde v7 (`starterGolden`). Les 5 étapes sont codées :
  - validés par l'utilisateur : dorée garantie à 20 s de la 1re partie, premier œuf au moins Rare,
    rares qui s'enfuient (8 s / 12 s) ; créatures 1 pour 40 cases posées (8 à 60), réparties ; pluie de
    comètes sur l'île (`CometShower`) ; compétences en un appui ; barre « Aller à » (île / observatoire /
    planète) ;
  - à essayer par l'utilisateur : bonus d'amis (`FriendBonus`, +10 %/ami, 3 max, pas hors ligne, icône 👥,
    messages) avec 2 joueurs ; classements (liste des joueurs Rebirths / Planète, panneau du top 10
    mondial sur l'île, `Leaderboards`, magasins « _Studio » dans Studio).
  - étape 5, mesure (`Onboarding`) : 10 étapes de la 1re partie (une étape part quand toutes les
    précédentes sont faites), temps 30 s / 1 min / 5 min, pluie de comètes, bonus d'amis. Studio écrit
    `[Mesure] …` dans le journal (vérifié : arrivée, 30 s) ; vrais envois seulement une fois publié.
  - aides Studio `TestRare`, `TestComets`, `TestBoard` ; pense-bête `COMMANDES.md`.
- Tests : 186 réussis (01/12). Joueur automatique : Terre 9-10 min, planètes 9 à 16 min (marges du test :
  8-15 et 8-22 min).

## Prochaine étape

1. **L'utilisateur** essaie le bonus d'amis (`TestFriends` true, onglet *Test*, 2 joueurs) et regarde le
   panneau du classement (`TestBoard` true, sur l'île).
2. **Claude** : avec l'accord de l'utilisateur, fusion de `phase-8` dans `main` et envoi sur GitHub.
3. Plus tard : identifiants de la boutique dans `StoreConfig.luau` (l'utilisateur crée 4 pass et 2
   produits, `README.md`, « Boutique Robux »), puis vraie fenêtre d'achat (`TestStore` retiré).

## Problèmes ouverts

- Classement réel (magasins triés de Roblox) jamais essayé : Studio n'a pas accès aux données.
- Mesure : chiffres jamais vus dans le Creator Dashboard (jeu pas publié). Dans Studio, `TestCoins`
  fait partir « première créature » trop tôt.
- Bonus d'amis et visites jamais essayés avec de vrais amis ; jamais plus de 2 joueurs.
- Boutique : vraie fenêtre d'achat, reçus, prix et contrôle de pays jamais essayés (identifiants à 0) ;
  avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Nexus à 2 904 tuiles (jusqu'à 60 créatures) jamais mesuré sur téléphone. Rythme réel des planètes 2 à
  11 et gain d'un rebirth à confirmer en jouant.
- Studio n'affiche plus le bouton Rojo : `rojo build` puis rouvrir (ou recopie par le serveur MCP pour un
  petit changement) ; vérifier que Studio a le nouveau code et lire le journal (erreurs du serveur).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : mesure arrêtée au premier décollage ou rebirth ; les cases de départ ne comptent pas comme blocs.
- 01/12 : la liste des joueurs de Roblox cache le haut des boutons de droite sur PC : laissé ainsi.
- 01/12 : créatures proportionnelles aux cases posées (demande de l'utilisateur) ; pluie de comètes
  ~2 500 pièces sur la Terre jugée acceptable ; compétences en un seul appui ; voyage rapide.
- 30/11, phase 8 : contenu d'après `docs/conseils-youtube.md`. Écartés pour l'instant : aide entre
  joueurs, consommables, simplification des monnaies, nouveau nom.
- Une branche par phase ; fusion dans `main` seulement après test et accord.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (sauvegarde v6).
- 30/11 : récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`), cahier de la phase 8.
- 01/12 : phase 8, étapes 1 à 4 (sauvegarde v7), voyage rapide, `COMMANDES.md` ; 181 tests.
- 01/12 : phase 8, étape 5 (mesure des premières minutes) ; 186 tests.
