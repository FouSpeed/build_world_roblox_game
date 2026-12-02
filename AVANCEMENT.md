# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026 (nuit)

## Où on en est

- Phases **0 à 8**, mode Auto, retours lots 1 et 2, chantiers **1 à 7** et chantier 9 étapes 1
  (**sons**) et 2 (**interface**) dans `main` (sauvegarde **v14** + champs des chantiers 5 et 7).
- Branche **`feature/objets`** (pas fusionnée) : les **12 créatures en 3D**, validées par
  l'utilisateur le 02/12. Tests : 244 réussis (02/12).
- `main` sur GitHub le 02/12 (`44a58b4`), 11 commits locaux depuis. Jeu enregistré sur Roblox
  (privé) ; envois Open Cloud depuis `assets/sounds`, `assets/icons/png`, `assets/models`.

## Prochaine étape : chantier 9, « plus beau et léger » (avant la publication)

3. **Objets** (en cours, sur `feature/objets`) : ~~créatures~~ faites. Reste, par Blender et au
   choix de l'utilisateur : machines, arbres et décor de l'île, animaux et reliques. Puis fusion.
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
  et du boost (vues seulement en aperçu forcé), créatures 3D sur un vrai serveur.
- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé. Boutons 🎁 et 📖 : clic jamais essayé par Claude (souris simulée sans effet).
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats d'essai vont dans la vraie
  sauvegarde (un boost de 30 min et 100 de poussière d'étoile ajoutés le 02/12).
- Sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres (les autres sont bloqués ailleurs).
- Prix des œufs fixes (150 à 90 000). Portail de l'observatoire ouvert dès le début.
- Rythme : la Terre en 10,4 min, les planètes 9 et 10 à peine 2× plus rapides (test à la limite).
- Manette : E et R sur le même bouton X. Fenêtres et pages gardent leurs emojis (HUD en images).

## Décisions récentes

- 02/12 : **créatures 3D** : `assets/models/make_creatures.py` (Blender 5.3, sans texture,
  300 à 1 400 triangles) → `creatures.glb`, envoyé en **un** modèle (`CreatureConfig.MeshAsset`).
  Le serveur le charge (`CreatureMeshLoader`, attend 6 s au plus), le remet tourné vers -Z et le
  range dans `ReplicatedStorage.CreatureMeshes` ; le client colore par rôle de pièce
  (`World/CreatureMeshes.luau`) ; ailes `Wing_R/L` qui battent ; blocs en secours.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  conseils de 20 vidéos (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) ; mode Auto ; `TestTurbo` ; lots 1 et 2 de
  retours (v8 à v12) ; 213 tests ; analyse du concept (`docs/analyse-jeu.md`) ; Rojo marche.
- 02/12 : chantiers 1 à 7 (qualité v13, créatures au centre v14, cadeau 🎁, carnet 📖, badges,
  social, boutique à 8 articles dont pluie dorée et grosses créatures) ; 244 tests ; GitHub.
- 02/12 soir : chantier 9 ; étape 1 : un son par action ; étape 2 : interface, icônes, barre des
  bonus (`Kit.roundButton`, `UI/Icons.luau` emoji si 0, `UI/BonusBar.luau`). Nuit : étape 3 commencée, les 12 créatures en 3D par Blender.
