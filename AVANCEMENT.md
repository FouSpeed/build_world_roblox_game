# Avancement : Build a Planet Incremental

Dernière mise à jour : 30 novembre 2026

## Où on en est

- Phases **0 à 6** validées, dans `main` et sur GitHub (dernière fusion envoyée `1ea6cfc`).
- Phase **7** (refonte « dopamine », `PROMPT.md` section 13) : validée par l'utilisateur et fusionnée dans
  `main` et envoyée sur GitHub le 30/11 (fusion `7b7488e`). Sauvegarde v6. Contenu :
  - dix planètes de 486 à 1 944 tuiles, puis Nexus (planète 11 à niveaux, numéro 10 + niveau dans les
    données, 2 166 à 2 904 tuiles, blocs plus beaux par paliers, comètes, Éclats de noyau) ;
  - composteur seule machine ; décollage qui garde pièces, composteur et sac ; feuilles ×2, aimant 7 studs ;
  - barre de graines, « Planter tout », une case d'écart, animaux automatiques ;
  - créatures à attraper, seule source de pièces (dorées ×10, arc-en-ciel ×50) ;
  - rebirth (Nexus au niveau 1, puis 5, 10…) avec points et autel ;
  - œufs et graines sur 9 structures de l'île ; plus de marchand : panneau des améliorations au sol près
    du portail de chaque planète (composteur, sac, créatures : nombre, apparition, rares) ; marchand des
    planètes et autel en grands panneaux du lobby.
- 30/11, correction validée par l'utilisateur : le panneau du portail affiche enfin le bon niveau et le
  bon prix des améliorations des créatures (le serveur n'envoyait pas `creatureUpgrades`).
- Tests : 169 réussis (30/11). Joueur automatique : Terre 9-10 min, planètes 9 à 16 min (marges du test :
  8-15 et 8-22 min). L'utilisateur : Terre en 10-15 min (avant les créatures), panneaux jugés bien.

## Prochaine étape

1. **Phase 8** (`PROMPT.md` section 14, branche `phase-8`) : cahier des charges écrit, code pas commencé.
   Commencer par l'étape 1 (créature dorée garantie dans la 1re minute, premier œuf au moins Rare,
   créatures rares qui s'enfuient), puis comètes, bonus d'amis, classements, mesure.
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

- 30/11, phase 8 (d'après `docs/conseils-youtube.md`) : bonus d'amis +10 % par ami (max +30 %) ; classement
  top 10 mondial sur un panneau de l'île, joueurs du serveur dans la liste en haut à droite ; pluie de
  comètes sur l'île toutes les 5-10 min, chacun ses créatures ; dorées qui s'enfuient ; dorée garantie
  dans la 1re minute et premier œuf au moins Rare ; mesure des premières minutes. Écartés pour l'instant :
  aide entre joueurs, consommables, simplification des monnaies, nouveau nom.
- 30/11, phase 7 : 10 planètes puis Nexus ; rebirth = retour planète 1 ; pièces par créatures ; composteur
  seule machine ; aucun marchand à qui parler (panneaux) ; jeu non publié, conversion des sauvegardes
  simple. Choix de Claude : nom Nexus, comètes, prix de l'autel, places d'arbres de l'autel en plus de la
  compétence, décollage qui garde +5 niveaux de compétence et +25 % de sac.
- Une branche par phase ; fusion dans `main` seulement après test et accord.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (sauvegarde v6).
- 30/11 : récapitulatif de 20 vidéos YouTube de conseils (Claude, Tizzy RBLX…) dans
  `docs/conseils-youtube.md`, avec des pistes pour le jeu (section 7, rien de décidé).
