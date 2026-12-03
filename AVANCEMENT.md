# Avancement : Build a Planet Incremental

Dernière mise à jour : 3 décembre 2026 (miniatures, icônes et description)

## Où on en est

- Phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (sons, interface, objets 3D, panneau des œufs),
  pass Max des graines et Auto des œufs : dans `main` (sauvegarde v14). 246 tests réussis (02/12).
- Jeu enregistré sur Roblox (privé, nom déjà « Build a Planet », classé 13+ faute de questionnaire).

## Prochaine étape : préparer la publication (le jeu reste privé)

- **Liste d'améliorations** (tutoriel, Index, téléportation, arbre, œufs, mode Auto payant, décor…)
  dans `docs/a-ameliorer.md`, pour plus tard : une ligne par session.

- Fait le 03/12 : 7 pass et 3 produits sur Roblox, en vente (prix fixes, sans essai), numéros
  dans `StoreConfig`, images dans `assets/icons/pass`. Badges : 5 créés le 03/12 (welcome,
  takeoff, golden, page, gifts) ; **reste à créer le 04/12** nexus, reborn, giant, rainbow, book
  (images dans `assets/icons/badge`, coût attendu 0), puis numéros dans `BadgeConfig`.
- Fait le 03/12 (`feature/miniatures`) : 7 miniatures, 3 icônes, description (fr + en), voir
  `docs/description-roblox.md`. Anglais envoyé, 5 miniatures d'accueil en test. **Reste à la main**
  (l'outil ne peut pas) : description, icône et miniatures **françaises** (langue source).
- Fait le 03/12 (`feature/video`) : vidéo promo de 31 s en vrai jeu, fr et en
  (`assets/video/out`, non suivie par Git ; refaire : `docs/tournage-video.md`), **validée** par
  l'utilisateur. **À envoyer à la main** sur le Creator Dashboard (3 envois par mois). Interface
  du jeu en français.
- Open Cloud (MCP de Studio) tout autorisé ; Claude demande avant chaque action sur Roblox.
- Plus tard : questionnaire de maturité (objets aléatoires payants), nom **Build a Planet**
  (sans « Incremental »), passage en public.
- Téléphone : émulateur de Studio suffisant (03/12). Chantier 8 (enfants) abandonné.

## Problèmes ouverts

- Jamais essayés pour de vrai : classements et records entre serveurs, Creator Dashboard, bonus
  d'amis et visites à plus de 2, aide entre amis et animal qui suit à 2 joueurs, boutique,
  badges (identifiants à 0), vrai téléphone, vraie sauvegarde, manette, anglais, pastilles des pass
  et du boost (vues seulement en aperçu forcé), objets 3D sur un vrai serveur.
- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé. Boutons 🎁, 📖 et ceux du panneau des œufs : clic jamais essayé par Claude.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats d'essai vont dans la vraie
  sauvegarde (un boost de 30 min et 100 de poussière d'étoile ajoutés le 02/12).
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres (les autres sont bloqués ailleurs).
- Prix des œufs fixes (150 à 90 000) ; observatoire ouvert dès le début ; Terre en 10,4 min,
  planètes 9 et 10 à peine 2× plus rapides (test à la limite).
- Fenêtres et pages gardent leurs emojis (HUD en images). Capture de Studio blanche en partie :
  vérifier la 3D par les valeurs lues. 02/12 : Studio a fermé le jeu deux fois ; à surveiller.

## Décisions récentes

- 02/12 : **pass `seedMax` et `autoEggs`** (99 R$) : sans eux, Max des graines et Auto des œufs
  ont un cadenas violet et ouvrent la boutique ; le serveur refuse Max des graines sans le pass
  (`Store.canMax`) ; Auto reste vérifié côté client. Retirés pour les joueurs concernés
  (`StoreConfig.Random`). Pas de pastille dans la barre des bonus.
- 02/12 : **panneau des œufs et des graines** (`World/StandPanel`, BillboardGui cliquable dans
  `PlayerGui`) : raretés, garantie, Acheter 1 (E) / x5 (R) / Auto ou Max (T), « ? » ou F ;
  invites sans bulle (`Custom`). `LootConfig.Batch` = 5. Manette : X, Y, L1, R1.
- 02/12 : **objets 3D** : un script Blender par famille (`assets/models`) → un `.glb`, numéro dans
  `MeshConfig.luau`, rangé par `MeshLoader`, coloré par `World/MeshKit` ; blocs en secours.

## Historique

- 28/11 : phases 0 à 3. 29/11 : 4 à 6. 30/11 : phase 7 (v6). 01/12 : phase 8, mode Auto, retours.
- 02/12 : chantiers 1 à 7 (v13, v14, cadeau, carnet, badges, social, boutique) ; 244 tests ; GitHub.
- 02/12 soir et nuit : chantier 9 (sons, interface, objets 3D, panneau des œufs et des
  graines), pass Graines au max et Œufs automatiques ; trois branches fusionnées.
- 03/12 : téléphone laissé à l'émulateur ; textes des pass corrigés ; pass et produits créés
  (`feature/images-pass`).
