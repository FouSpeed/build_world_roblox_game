# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026 (soir, décor de l'île)

## Où on en est

- Phases **0 à 8**, mode Auto, retours lots 1 et 2, chantiers **1 à 7** et chantier 9 étapes 1
  (**sons**) et 2 (**interface**) dans `main` (sauvegarde **v14** + champs des chantiers 5 et 7).
- Branche **`feature/objets`** (pas fusionnée) : les **12 créatures**, la **machine offerte**
  (6 formes), les **arbres** et le **décor de l'île** en 3D, validés par l'utilisateur le 02/12.
  Tests : 244 réussis (02/12).
- `main` sur GitHub le 02/12 (`44a58b4`) ; tout ce qui suit est local. Jeu enregistré sur Roblox
  (privé) ; envois Open Cloud depuis `assets/sounds`, `assets/icons/png`, `assets/models`.

## Prochaine étape : chantier 9, « plus beau et léger » (avant la publication)

3. **Objets** (en cours, sur `feature/objets`) : ~~créatures~~, ~~machines~~, ~~arbres~~, ~~décor de
   l'île~~ faits. Reste, au choix de l'utilisateur : animaux et reliques. Puis fusion (avec accord).
4. **Œufs et graines** : panneau au-dessus de la structure, grille des chances et boutons
   Acheter 1 / x5 / Auto (comme l'exemple de l'utilisateur).
5. **Téléphone** : à la toute fin, vérifier que tout rentre (barre des bonus entre joystick et
   saut, grille de droite au-dessus du saut, colonne de gauche).
- Puis la publication : **l'utilisateur** publie le jeu, crée 5 pass, 3 produits et 10 badges
  (`README.md`). Chantier 8 (enfants) abandonné ; fiche `docs/fiche-observation-enfants.md`.

## Problèmes ouverts

- Jamais essayés pour de vrai : classements et records entre serveurs, Creator Dashboard, bonus
  d'amis et visites à plus de 2, aide entre amis et animal qui suit à 2 joueurs, boutique,
  badges (identifiants à 0), téléphone, vraie sauvegarde, manette, anglais, pastilles des pass
  et du boost (vues seulement en aperçu forcé), objets 3D sur un vrai serveur.
- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé. Boutons 🎁 et 📖 : clic jamais essayé par Claude (souris simulée sans effet).
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats d'essai vont dans la vraie
  sauvegarde (un boost de 30 min et 100 de poussière d'étoile ajoutés le 02/12).
- Sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres (les autres sont bloqués ailleurs).
- Prix des œufs fixes (150 à 90 000) ; observatoire ouvert dès le début ; Terre en 10,4 min,
  planètes 9 et 10 à peine 2× plus rapides (test à la limite).
- Manette : E et R sur le même bouton X. Fenêtres et pages gardent leurs emojis (HUD en images).

## Décisions récentes

- 02/12 : **objets 3D** : un script Blender 5.3 par famille (`assets/models`, `blender_kit.py`, sans
  texture) → un `.glb` envoyé en **un** modèle, numéro dans `MeshConfig.luau` ; `MeshLoader` (serveur)
  le redresse et le range dans `ReplicatedStorage` ; le client colore chaque pièce selon son rôle
  (`World/MeshKit`) ; blocs en secours. Arbres lointains toujours en blocs.
- 02/12 : **décor de l'île** (`make_island.py`, famille Island) : le serveur garde les blocs
  (collisions, secours), les marque (`Build.block`) et laisse une « Dress » (`Build.dress` : modèle,
  repère, échelle, couleur par rôle) ; le client (`World/IslandMeshes`) pose l'objet et cache les
  blocs. Œuf, graine et voiles restent en blocs ; les tableaux (marchand, autel, classement) aussi.

## Historique

- 28/11 : phases 0 à 3. 29/11 : 4 à 6 (v4, v5). 30/11 : phase 7 (v6), `docs/conseils-youtube.md`.
- 01/12 : phase 8 (v7, mesure, amis, classements) ; mode Auto ; `TestTurbo` ; lots 1 et 2 de
  retours (v8 à v12) ; 213 tests ; analyse du concept (`docs/analyse-jeu.md`) ; Rojo marche.
- 02/12 : chantiers 1 à 7 (qualité v13, créatures au centre v14, cadeau 🎁, carnet 📖, badges,
  social, boutique à 8 articles dont pluie dorée et grosses créatures) ; 244 tests ; GitHub.
- 02/12 soir : chantier 9, étape 1 (sons), étape 2 (interface : `Kit.roundButton`, `UI/Icons`,
  `UI/BonusBar`) ; étape 3 : créatures, machine offerte, arbres et décor de l'île en 3D (Blender).
