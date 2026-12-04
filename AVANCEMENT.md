# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (Sommaire, à tester)

## Où on en est

- Phases 0 à 8, mode Auto, chantiers 1 à 7 et 9 (sons, interface, objets 3D, panneau des œufs),
  pass Max des graines et Auto des œufs : dans `main` (sauvegarde v14). 247 tests réussis (04/12).
- 04/12, validés et fusionnés, **à republier** : retour sur l'île au milieu, écran d'ouverture des
  œufs, tutoriel de la poussière d'étoile, annonce du gain hors ligne.
- **En cours** (`feature/sommaire`) : le Sommaire, 249 tests réussis, **à tester par
  l'utilisateur**. Nouvelles icônes dessinées, **pas encore envoyées** (emojis en attendant).
- Jeu enregistré sur Roblox (privé, nom déjà « Build a Planet », classé 13+ faute de questionnaire).

## Prochaine étape : préparer la publication (le jeu reste privé)

- **Liste d'améliorations** (tutoriel, Index, téléportation, arbre, œufs, mode Auto payant, décor…)
  dans `docs/a-ameliorer.md`, pour plus tard : une ligne par session.

- Fait le 03/12 : 7 pass et 3 produits sur Roblox, en vente (prix fixes, sans essai), numéros
  dans `StoreConfig`, images dans `assets/icons/pass`.
- Fait le 04/12 (`feature/verif-bientot`) : jeu republié, boutique sans « Bientôt » sur
  roblox.com. Ton compte, créateur, possède d'office tous les pass (« Acquis ») : c'est normal.
- Fait le 04/12 (`feature/badges`) : les **10 badges** sont créés (gratuits, actifs), numéros dans
  `BadgeConfig`, images dans `assets/icons/badge`. Noms en anglais dans la case française (langue
  source) : traduction à régler.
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
  remise des badges, vrai téléphone, vraie sauvegarde, manette, anglais, pastilles des pass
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

- 04/12 : **Sommaire** : pastille « Sommaire » en bas à droite (à gauche du saut au toucher),
  liste numérotée de 14 points puis une page par point (schéma en 3 images, texte, chances lues
  dans les réglages) ; cadenas avec indice (`Game/Guide`) ; nouvelles icônes au style actuel.
- 04/12 : **gain hors ligne** annoncé par une carte à schéma au premier animal, puis une pastille
  lune en bas (clic : la carte) ; pas de pub du pass ; sauvegarde inchangée (les anciens joueurs
  n'ont que la lune).
- 04/12 : **tutoriel de la poussière d'étoile** en deux temps : carte avec schéma au premier
  décollage, puis flèche vers le marchand des planètes dès 90, jusqu'au premier achat (sans
  changer la sauvegarde ; les anciens joueurs n'ont que la flèche).
- 04/12 : **ouverture des œufs à l'écran**, pas dans le monde (`UI/EggScreen`) : jeu grisé,
  cartoon, environ 2 s, animal en 3D à la place de l'œuf ; x5 côte à côte ; clic pour fermer ;
  Auto avec bouton « Arrêter ». Sons ProSoundEffects (toc, craquement).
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
