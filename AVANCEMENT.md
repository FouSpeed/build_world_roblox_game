# Avancement : Build a Planet Incremental

Dernière mise à jour : 4 décembre 2026 (accueil aéré validé)

## Où on en est

- Tout est dans `main` (sauvegarde v14) : phases 0 à 8, mode Auto, chantiers 1 à 7 et 9. 253 tests
  réussis (04/12).
- **À republier** (04/12) : retour sur l'île au milieu, écran des œufs, tutoriel de la poussière,
  gain hors ligne, **Sommaire**, **Index**, **Voyage**, **compteurs**, **arbre des compétences**,
  **mode Auto payant**, **île des records**, **accueil aéré**.
- Jeu enregistré sur Roblox (privé, nom « Build a Planet », classé 13+ faute de questionnaire). `main` pas sur GitHub.

## Prochaine étape

- **Claude** : ligne suivante de `docs/a-ameliorer.md`, **pluie de comètes** (décor propre). Une ligne par session.
- Avant la publication (le jeu reste privé) :
  - Sur roblox.com, faits : 8 pass, 3 produits, 10 badges, miniatures et description anglaises.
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
- Emojis dans les fenêtres. Captures de Studio parfois blanches. Studio a fermé 2 fois (02/12).

## Décisions récentes

- 04/12 : **décor de la pluie de comètes** (`World/CometSky`, à valider en jeu) : nuit violette-rose et
  aurore dès l'annonce, étoiles filantes et lueurs pendant la pluie, sur l'île et les planètes.
- 04/12 : **accueil aéré** : même taille d'île ; en se tournant vers les socles, œufs à gauche,
  graines à droite (simple au bord, rare près de l'allée), graine du vide au bout ; allées de sable
  depuis l'arrivée, sauf vers les portails.
- 04/12 : **île des records** : au sud-ouest, pont en bois, ambiance podium de fête, 12 statues en fer
  à cheval face au pont, arche, lanternes, coupe dorée, arbres et rochers ; pièces Roblox simples.
- 04/12 : **mode Auto payant** : favori + 👍 = créatures seulement ; pass `auto` (149 R$) = blocs,
  feuilles, tout ; `autoEggs` reste un pass à part. Le pass Auto n'a pas de hasard (n° 2111436819).
- 04/12 : **arbre des compétences** : vrai arbre en bois (racine = niveau et points) ; Mains
  vertes, Composteurs, Poseurs ouverts, 2 niveaux de Mains vertes ouvrent Places d'arbres et Grand
  sac ; toucher = fiche avec « +1 » et « Max » ; « Tout répartir » gardé ; dessins autocollants
  (`assets/icons/make_skills.py`). Points déjà dépensés conservés, sauvegarde inchangée.
- 04/12 : compteurs sans noms (36, 26 au toucher) ; bouton **Voyage** à bulle (`UI/TravelBar`) ;
  **Index** en cases autocollants (`make_index.py`) ; **Sommaire** (`Game/Guide`) ; gain hors ligne
  et tutoriel de la poussière d'étoile ; ouverture des œufs à l'écran (`UI/EggScreen`).

## Historique

- 28/11-01/12 : phases 0 à 8, mode Auto. 02/12 : chantiers 1 à 7 et 9 (v14) ; GitHub ; pass
  `seedMax` et `autoEggs`, panneau des œufs (`World/StandPanel`), objets 3D (`assets/models`).
- 03/12 : pass et produits créés, miniatures, vidéo ; téléphone laissé à l'émulateur ; chantier 8
  (enfants) abandonné.
- 04/12 : badges, boutique en ligne vérifiée, œufs, tutoriels, hors ligne, Sommaire, Index, Voyage, compteurs,
  arbre des compétences, mode Auto payant, île des records, accueil aéré.
