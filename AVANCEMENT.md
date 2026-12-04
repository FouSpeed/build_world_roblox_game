# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (équilibrage des arbres et des rebirths)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9. Tous les
  tests passent (04/12).
- **En ligne : la version 61** (04/12, 21 h 42), avec tout (correction fusionnée dans `main`).
  La 60 était cassée (faute dans le client).
  Bonus des arbres et rebirth renforcé : pas encore essayés par l'utilisateur.
- Jeu enregistré sur Roblox (privé, nom « Build a Planet », classé 13+ faute de questionnaire).
- GitHub : envoyé le 04/12, sans les derniers changements (arbres, rebirth, correction).

## Prochaine étape

- Utilisateur : vérifier que le jeu publié démarre. En cours : la deuxième
  liste de `docs/a-ameliorer.md` (7 points). 1 (tutoriels) et 2 (chargement, `src/first`) faits et validés, pas republiés ; ensuite 3 (cercle à l'observatoire).
- Avant l'ouverture au public (le jeu reste privé) :
  - Sur roblox.com, faits : 8 pass, 3 produits ; 10 badges, miniatures, description et icône en
    français et en anglais (badges et miniatures françaises envoyés le 04/12).
  - **À la main, au moment du passage en public** (décidé le 04/12) : envoi de la vidéo
    (`assets/video/out`, `docs/tournage-video.md`).
  - Miniatures de la page du jeu : vues à l'écran par l'utilisateur (04/12).
  - Plus tard : questionnaire de maturité (objets aléatoires payants), passage en public.
- Open Cloud tout autorisé ; Claude demande avant chaque action sur Roblox.

## Problèmes ouverts

- Les tests ne chargent pas le client : une faute de syntaxe y passe inaperçue. Toujours lancer une
  partie et lire les erreurs avant de publier.
- Jamais essayés pour de vrai : classements et records entre serveurs, bonus d'amis et visites à
  plus de 2, aide entre amis à 2 joueurs, boutique, remise des badges, vrai téléphone, vraie
  sauvegarde, manette, anglais à l'écran, pastilles des pass et du boost, objets 3D sur serveur,
  compteurs et voyageurs au toucher.
- Mode Auto : le 👍 n'est pas vérifiable par un script ; `PromptSetFavorite` jamais essayé.
- `TestStore`/`TestBuy` avec l'accès de Studio aux API : les achats vont dans la vraie sauvegarde.
- Sons : seulement ProSoundEffects, APMOfficial ou les nôtres. Emojis dans les fenêtres.
- Équilibrage (joueur automatique, sans pass) : Terre en 10 min ; planètes 8 à 10 ralentissent
  (13,6 à 16,9 min) ; il n'achète aucun œuf sur Terre. Plus de places d'arbres n'accélère rien.
- 1er rebirth vers 150 min, 2e vers 260 min de plus (mesurés avant le renfort) ; 3e et 4e non
  mesurés. Premier bloc en quelques secondes (laissé ainsi), première graine vers 2 min.
- Prix des œufs fixes.

## Décisions récentes

- 04/12 : **arbres** : chaque arbre planté accélère le vidage du sac sur sa planète (2 à 60 % selon
  la rareté, +100 % au plus). Réduire les feuilles : essayé et écarté.
- 04/12 : **rebirth** : course +25 % (+50 % au plus) et vidage +50 % à chaque rebirth ; case « Pose
  +1 bloc » après `build1`. Planètes 1 à 10 après un rebirth : 92 min (121 la première fois).
- 04/12 : **ciel vivant** : lune, soleil, planètes et images plates **abandonnés**.
- 04/12 : **mode Auto payant** (pass `auto`, 149 R$) ; `autoEggs` reste un pass à part.

## Historique

- 28/11-02/12 : phases 0 à 8, mode Auto. 02/12 : chantiers 1 à 7 et 9 (v14) ; GitHub ; pass
  `seedMax` et `autoEggs`, panneau des œufs (`World/StandPanel`), objets 3D (`assets/models`).
- 03/12 : pass, produits, miniatures, vidéo ; téléphone laissé à l'émulateur ; chantier 8 abandonné.
- 04/12 : badges, boutique en ligne, œufs, tutoriels, hors ligne, Sommaire, Index, Voyage, compteurs,
  arbre des compétences en bois (`assets/icons/make_skills.py`, sauvegarde inchangée), cactus,
  décor des comètes (`World/CometSky`), accueil aéré, île des records.
  Grands carreaux (`PlanetCatalog.stretch`), ciel étoilé et 5 voyageurs à toucher
  (`Config/TravelerConfig`, essai `TestTraveler`).
