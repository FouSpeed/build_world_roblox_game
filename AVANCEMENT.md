# Avancement : Build a Planet Incremental

Dernière mise à jour : 30 novembre 2026

## Où on en est

- Phases **0 à 6** validées, dans `main` et sur GitHub (dernière fusion `1ea6cfc`, boutique Robux ;
  identifiants des pass et produits pas encore remplis).
- Phase **7** (refonte « dopamine », `PROMPT.md` section 13), branche `phase-7`, sauvegarde v6 :
  - Étape 1 (essayée, bien, Terre en 10-15 min) : dix planètes de 486 à 1 944 tuiles, composteur seule
    machine (les autres remboursées), décollage qui garde pièces, composteur et sac, feuilles ×2,
    aimant 7 studs, sac 50, cristal +60 % de vitesse, panneau « 🍂/s → 🧱/s ».
  - Étape 2 : barre de graines (toucher une graine puis une case verte), « Planter tout », une case
    d'écart, pose à 24 studs, « Équiper les meilleurs », équipement automatique, « Tout fusionner ».
  - Étape 3 : créatures à attraper, seule source de pièces (7 studs en passant, 16 en appuyant ; dorée
    ×10, arc-en-ciel ×50 ; 15 pièces sur la Terre, ×2 par planète ; les ramasseurs en attrapent, seul
    revenu hors ligne).
  - Étape 4 : planète 11 « Nexus » (numéro 10 + niveau dans les données) : 2 166 à 2 904 tuiles, puis
    feuilles par bloc ×1,12 par niveau ; blocs plus beaux par paliers (3, 5, 7, 10, 15) ; comètes ;
    « Niveau suivant » ; Éclats de noyau et 4 améliorations sans fin ; graines partagées par tous les
    niveaux ; planètes 6 à 10 : un atout différent chacune.
  - Étape 5 : rebirth (bouton quand Nexus est remplie au niveau 1, puis 5, 10…) : retour planète 1,
    arbres plantés rangés, ressource au sol ramassée, +50 % vitesse et pièces, un point par niveau
    rempli ; cristaux remis à zéro ; décollage garde +5 niveaux de compétence et +25 % de sac. Autel sur
    l'île (−26, 0, 0) : animaux +1, arbres +2 (plafond 40 avec la compétence), vitesse +10 % sans fin.
  - Étape 6 : 9 structures en arc sur l'île (rayon 42, face à l'arrivée) : 4 œufs, graine du vide
    (Robux, cachée aux joueurs concernés), 4 graines ; panneau prix, chances, garantie ; invites
    « Ouvrir »/« Acheter » et « Chances » (F) ; l'œuf tremble puis éclate à la couleur de la rareté, la
    graine germe ; carte « Nouvel arbre ! » dès l'épique ; serveur : achat devant la bonne structure ;
    le marchand ne vend plus que composteur et sac.
  - Ajouts demandés : plus de marchand ; panneau au sol près du portail (composteur, sac, 3 améliorations des
    créatures : nombre, apparition, rares) ; marchand des planètes et autel = grands panneaux du lobby.
- Tests : 169 réussis (30/11 ; planètes 9 à 16 min avec les achats sur la planète). Place du panneau près du portail
  pas encore jugée par l'utilisateur.
- Tests précédents : 168 réussis (30/11). Joueur automatique : Terre 10 min, planètes 9 à 21 min (marges du test :
  9-15 et 8-22 min) ; après rebirth, gain non mesurable par lui (il ne garde ni animaux ni compétences).
  Étapes 2 à 6 vérifiées en jeu par Claude (Studio), sauf les achats devant l'autel et les structures ;
  pas encore par l'utilisateur.

## Prochaine étape

1. L'utilisateur essaie toute la phase 7 (attributs de ServerStorage : `TestSeeds`, `TestCoins`,
   `TestPlanet` = 11 ou 13, `TestFill` = 1). Après son accord : fusion de `phase-7` dans `main`.
2. Après la phase 7 : identifiants de la boutique dans `src/shared/Config/StoreConfig.luau`, puis vraie
   fenêtre d'achat de test (`TestStore` retiré).

## Problèmes ouverts

- Boutique : vraie fenêtre d'achat, reçus, prix et contrôle de pays jamais essayés (identifiants à 0).
- Avec `TestStore` et l'accès de Studio aux API activé, les achats d'essai vont dans la vraie sauvegarde.
- Nexus à 2 904 tuiles : jamais mesuré sur téléphone. Rythme réel des planètes 2 à 11 à confirmer en jouant.
- Créatures : aspect et capture au doigt pas jugés par l'utilisateur.
- Studio n'affiche plus le bouton Rojo : `rojo build` puis rouvrir (ou recopie par le serveur MCP pour un
  petit changement) ; vérifier que Studio a le nouveau code avant de tester.
- Visites : « amis » jamais essayé avec de vrais amis ; jamais plus de 2 joueurs.
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 30/11, phase 7 : 10 planètes puis Nexus à niveaux ; rebirth = retour planète 1 (niveaux demandés 1, 5,
  10, 15…) avec points de rebirth ; pièces par créatures ; composteur seule machine ; jeu non publié,
  conversion des sauvegardes simple. Choix laissés à Claude : nom Nexus, comètes, prix de l'autel.
- Une branche par phase ; fusion dans `main` seulement après test et accord.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7, étapes 1 à 4.
