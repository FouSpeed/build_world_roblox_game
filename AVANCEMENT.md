# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (arbre des compétences à valider)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9. 250 tests
  réussis (04/12).
- **À republier** (04/12) : retour sur l'île au milieu, écran des œufs, tutoriel de la poussière
  d'étoile, annonce du gain hors ligne, **Sommaire**,
  **Index**, **bouton Voyage**, **compteurs agrandis**.
- Jeu enregistré sur Roblox (privé, nom « Build a Planet », classé 13+ faute de questionnaire). `main` pas sur GitHub.

## Prochaine étape

- **Arbre des compétences** (branche `feature/arbre-competences`, 251 tests réussis) : à essayer
  par l'utilisateur, puis fusion. Reste à envoyer sur Roblox `assets/icons/skills/sheet.png`
  (accord demandé), numéro à mettre dans `SKILL_SHEET` (`UI/Icons`) ; des emojis en attendant.
- Ensuite : ligne suivante de `docs/a-ameliorer.md` (**mode Auto payant**). Une ligne par session.
- Avant la publication (le jeu reste privé) :
  - Sur roblox.com, faits : 7 pass, 3 produits, 10 badges, miniatures et description anglaises.
  - **À la main** : description, icône et miniatures **françaises** (`docs/description-roblox.md`),
    envoi de la vidéo (`assets/video/out`, `docs/tournage-video.md`), traduction des badges.
  - Plus tard : questionnaire de maturité (objets aléatoires payants), passage en public.
- Open Cloud (MCP de Studio) tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur, compteurs au toucher.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres.
- Prix des œufs fixes ; Terre en 10,4 min, planètes 9 et 10 à peine 2× plus rapides.
- Fenêtres et pages gardent leurs emojis. Capture de Studio blanche en partie : vérifier la 3D par
  les valeurs lues. 02/12 : Studio a fermé le jeu deux fois ; à surveiller.

## Décisions récentes

- 04/12 : **arbre des compétences** : vrai arbre en bois (racine = niveau et points) ; Mains
  vertes, Composteurs, Poseurs ouverts, 2 niveaux de Mains vertes ouvrent Places d'arbres et Grand
  sac ; toucher = fiche avec « +1 » et « Max » ; « Tout répartir » gardé ; dessins autocollants
  (`assets/icons/make_skills.py`). Points déjà dépensés conservés, sauvegarde inchangée.
- 04/12 : **compteurs** (validés) : en haut à gauche sans noms, 36 sur ordinateur (26 au toucher).
- 04/12 : **Voyage** : 6e bouton rond (spirale) qui ouvre une bulle à côté avec les 3 destinations
  en autocollants (`assets/icons/make_travel.py`, `UI/TravelBar`) ; remplace le panneau « Aller à ».
- 04/12 : **Index** (ex-Carnet) : grille de 3 cases par ligne, dessins « autocollant » corps entier
  immobiles (`assets/icons/make_index.py`, depuis les modèles 3D ; une planche, `UI/Icons`), pas
  trouvé = silhouette noire, dorées et arc-en-ciel recolorées, bord à la couleur de la rareté.
- 04/12 : **Sommaire** : pastille en bas à droite (à gauche du saut au toucher), 14 points, une page
  chacun (schéma, texte, chances lues dans les réglages), cadenas avec indice (`Game/Guide`).
- 04/12 : **gain hors ligne** (carte au premier animal, puis pastille lune) et **tutoriel de la
  poussière d'étoile** (carte au premier décollage, flèche vers le marchand) ; sauvegarde inchangée.
- 04/12 : **ouverture des œufs à l'écran** (`UI/EggScreen`), environ 2 s, clic pour fermer.
- 02/12 : pass `seedMax` et `autoEggs` (99 R$) ; panneau des œufs et des graines
  (`World/StandPanel`) ; objets 3D (scripts Blender de `assets/models`, `MeshConfig`).

## Historique

- 28/11 : phases 0 à 3. 29/11 : 4 à 6. 30/11 : phase 7 (v6). 01/12 : phase 8, mode Auto, retours.
- 02/12 : chantiers 1 à 7 et 9 (v14, social, boutique, sons, interface, 3D) ; GitHub.
- 03/12 : pass et produits créés, miniatures, vidéo ; téléphone laissé à l'émulateur ; chantier 8
  (enfants) abandonné.
- 04/12 : badges, boutique en ligne vérifiée, œufs, tutoriels, hors ligne, Sommaire, Index, Voyage, compteurs.
