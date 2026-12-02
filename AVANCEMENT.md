# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026 (nuit, panneau des œufs et des graines fusionné)

## Où on en est

- Phases **0 à 8**, mode Auto, retours lots 1 et 2, chantiers **1 à 7** et chantier 9 étapes 1
  (**sons**), 2 (**interface**), 3 (**objets 3D**) et 4 (**panneau des œufs et des graines**) dans
  `main` (sauvegarde **v14** + champs des chantiers 5 et 7). Panneau validé par l'utilisateur le
  02/12. Tests : 245 réussis (02/12).
- `main` sur GitHub le 02/12 (`44a58b4`) ; tout ce qui suit est local. Jeu enregistré sur Roblox
  (privé) ; envois Open Cloud depuis `assets/sounds`, `assets/icons/png`, `assets/models`.

## Prochaine étape : chantier 9, « plus beau et léger » (avant la publication)

5. **Téléphone** (Claude, puis l'utilisateur essaie) : vérifier que tout rentre (barre des bonus
   entre joystick et saut, grille de droite au-dessus du saut, colonne de gauche, et le panneau
   des œufs, 344 × 212 pixels fixes, sans mise à l'échelle).
- Puis la publication : **l'utilisateur** publie le jeu, crée 7 pass, 3 produits et 10 badges
  (`README.md`). Chantier 8 (enfants) abandonné ; fiche `docs/fiche-observation-enfants.md`.

## Problèmes ouverts

- Jamais essayés pour de vrai : classements et records entre serveurs, Creator Dashboard, bonus
  d'amis et visites à plus de 2, aide entre amis et animal qui suit à 2 joueurs, boutique,
  badges (identifiants à 0), téléphone, vraie sauvegarde, manette, anglais, pastilles des pass
  et du boost (vues seulement en aperçu forcé), objets 3D sur un vrai serveur.
- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé. Boutons 🎁, 📖 et ceux du panneau des œufs : clic jamais essayé par Claude.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats d'essai vont dans la vraie
  sauvegarde (un boost de 30 min et 100 de poussière d'étoile ajoutés le 02/12).
- Sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres (les autres sont bloqués ailleurs).
- Prix des œufs fixes (150 à 90 000) ; observatoire ouvert dès le début ; Terre en 10,4 min,
  planètes 9 et 10 à peine 2× plus rapides (test à la limite).
- Fenêtres et pages gardent leurs emojis (HUD en images).
- Capture d'écran de Studio blanche pendant une partie : vérifier la 3D par les valeurs lues.
- 02/12 : Studio a fermé le jeu deux fois de suite (une fois en pleins tests, une fois en
  édition) ; rouvert, tout passe. À surveiller.

## Décisions récentes

- 02/12 : **panneau des œufs et des graines** (`World/StandPanel`, BillboardGui cliquable dans
  `PlayerGui`) : de près, nom et prix, une case par rareté (chance arrondie ; « ? » ou F : chances
  exactes), garantie, boutons Acheter 1 (E) / x5 (R) / Auto pour les œufs ou Max pour les graines
  (T). Bas du panneau sur le comptoir (l'enseigne est 8 studs plus haut). Les invites restent
  pour les touches, sans bulle (`Custom`) ; bulles habituelles pour la graine du vide et l'achat
  direct. `LootConfig.Batch` = 5 (œufs et graines payés ensemble). Manette : X, Y, L1, R1.
- 02/12 : **objets 3D** : un script Blender 5.3 par famille (`assets/models`, `blender_kit.py`) →
  un `.glb` en **un** modèle, numéro dans `MeshConfig.luau` ; `MeshLoader` le range dans
  `ReplicatedStorage` ; le client colore les pièces par rôle (`World/MeshKit`) ; blocs en secours.
  Décor de l'île : le serveur garde les blocs et laisse une « Dress » que `World/IslandMeshes`
  pose. Œuf, graine, voiles et tableaux restent en blocs. Animaux et reliques : couleurs de
  `AnimalConfig` / `RelicConfig`.

## Historique

- 28/11 : phases 0 à 3. 29/11 : 4 à 6. 30/11 : phase 7 (v6). 01/12 : phase 8, mode Auto, retours.
- 02/12 : chantiers 1 à 7 (v13, v14, cadeau, carnet, badges, social, boutique) ; 244 tests ; GitHub.
- 02/12 soir : chantier 9 : sons, interface ; en 3D : créatures, machines, arbres, île, animaux,
  reliques ; `feature/objets` fusionnée dans `main`.
- 02/12 nuit : panneau des œufs et des graines (x5, Max) ; `feature/oeufs-graines` fusionnée.
