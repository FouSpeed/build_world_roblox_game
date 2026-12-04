# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (cactus du désert validés)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9. 257 tests
  réussis (04/12).
- **À republier** (04/12) : retour sur l'île au milieu, écran des œufs, tutoriel de la poussière,
  gain hors ligne, **Sommaire**, **Index**, **Voyage**, **compteurs**, **arbre des compétences**,
  **mode Auto payant**, **île des records**, **accueil aéré**, **décor des comètes**, **ciel vivant**,
  **cactus tournés au hasard** (désert et observatoire).
- Jeu enregistré sur Roblox (privé, nom « Build a Planet », classé 13+ faute de questionnaire). `main` pas sur GitHub.

## Prochaine étape

- **Claude** : ligne suivante de `docs/a-ameliorer.md`, **grandes planètes : carreaux plus grands**
  (pas plus nombreux, sans peser sur les performances). Une ligne par session.
- Avant la publication (le jeu reste privé) :
  - Sur roblox.com, faits : 8 pass, 3 produits, 10 badges, miniatures et description anglaises.
  - **À la main** : description, icône et miniatures **françaises** (`docs/description-roblox.md`),
    envoi de la vidéo (`assets/video/out`, `docs/tournage-video.md`), traduction des badges.
  - Plus tard : questionnaire de maturité (objets aléatoires payants), passage en public.
- Open Cloud tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Prix des œufs fixes ; Terre en 10,4 min, planètes 9 et 10 à peine 2× plus rapides.

## Décisions récentes

- 04/12 : **ciel vivant** (validé) : nuit bleue étoilée en images (`World/NightSky`) ; lune,
  soleil, planètes et images plates **abandonnés** ; 5 voyageurs 3D style film de SF qui passent
  près toutes les 2 à 4 min (`Config/TravelerConfig`) ; appui = bonus vérifié par le serveur :
  vaisseau pièces, fusée production ×2, soucoupe créature dorée, satellite feuilles, astéroïde
  blocs. Essai : `TestTraveler` 1 à 5.
- 04/12 : **décor de la pluie de comètes** (`World/CometSky`) : nuit violette-rose, aurore,
  étoiles filantes et lueurs, sur l'île et les planètes.
- 04/12 : **accueil aéré** (œufs à gauche, graines à droite, allées de sable) et **île des records**
  (sud-ouest, pont en bois, podium de fête, pièces Roblox simples).
- 04/12 : **mode Auto payant** : favori + 👍 = créatures seulement ; pass `auto` (149 R$, sans
  hasard, n° 2111436819) = blocs, feuilles, tout ; `autoEggs` reste un pass à part.

## Historique

- 28/11-02/12 : phases 0 à 8, mode Auto. 02/12 : chantiers 1 à 7 et 9 (v14) ; GitHub ; pass
  `seedMax` et `autoEggs`, panneau des œufs (`World/StandPanel`), objets 3D (`assets/models`).
- 03/12 : pass, produits, miniatures, vidéo ; téléphone laissé à l'émulateur ; chantier 8 abandonné.
- 04/12 : badges, boutique en ligne, œufs, tutoriels, hors ligne, Sommaire, Index, Voyage, compteurs,
  arbre des compétences en bois (`assets/icons/make_skills.py`, sauvegarde inchangée), cactus.
