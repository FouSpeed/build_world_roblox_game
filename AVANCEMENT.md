# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo` et **retours de jeu (lot 1)** validés, dans `main`
  (pas envoyés sur GitHub depuis `e514bab`). Sauvegarde **v9**. Tests : 207 réussis (01/12).
- Lot 1 : `BuyMax`, arbres en trop (`TreeRules.plantExtra`), « Paramètres » (`autoSwap`), graines
  partout. Lot 2 : chantiers 1 à 4 faits (ci-dessous), dans `main`.

## Prochaine étape : retours lot 2 (une branche et une session par chantier, dans cet ordre)

1-3. ~~Barre de graines, structures E / R / T (`LootConfig.HatchSeconds`), œufs et graines par
   planète (`LootConfig` `Planet`, `bestPlanet`)~~ : faits ; R montre 3 animaux côte à côte.
4. ~~Performances~~ : fait (feuilles à tour de rôle, au plus `LeavesPerSecond` par arbre, qui
   valent plus ; graines animées limitées). Pas encore essayé en jeu sans TestTurbo.
5. **Animaux** : supprimer les recycleurs (ceux qu'on a deviennent des ramasseurs, même rareté et
   étoiles) ; le ramasseur revient au composteur avant d'avoir le sac plein.
6. **Planter les graines une par une** automatiquement quand la planète est pleine (avec l'échange
   automatique s'il est activé).
7. **Observatoire** : les 11 planètes d'un coup, sans flèches.
8. **Une seule ressource** commune, versée directement dans l'inventaire (plus de tas à ramasser).
9. **Arbre de rebirth** à la place de l'autel : 1 point par rebirth, racine puis cases voisines
   (bonus de l'autel, plus d'animaux sur la planète, vitesse et portée de pose des blocs,
   composteurs en plus…). Règle aussi le premier rebirth où rien n'est achetable.
10. Tout à la fin : réglage **qualité haute / basse** (téléphone ou ordinateur).

Ensuite : graphismes, puis boutique (l'utilisateur crée 4 pass et 2 produits, `README.md`).

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Créatures : 3 au début (Terre ~1 min plus longue) ; « +1 créature » n'accélère pas leur arrivée.
- Jamais essayés pour de vrai : classements, mesure dans le Creator Dashboard, bonus d'amis et
  visites à plus de 2, boutique (identifiants à 0), téléphone, vraie sauvegarde, manette, anglais.
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
  Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : une feuille peut valoir plusieurs feuilles (`value`) ; le maximum au sol, le sac et
  les ramasseurs comptent en feuilles (équilibre inchangé) ; le niveau des arbres n'est pas plafonné.

- 01/12 : déblocage selon la planète la plus loin jamais atteinte (`bestPlanet`, sauvegarde v9),
  pas la planète en cours ; les graines tombées des arbres sont limitées aux types ouverts.
- 01/12 : Rojo marche (`rojo serve`) ; tests en mode Play (en Edit, `require` garde l'ancien code).
- 01/12 : R ouvre 3 œufs payés ensemble (tous ou aucun), une seule carte ; T s'arrête sans pièces,
  en s'éloignant ou sur une autre touche.
- 01/12 : jeu pas publié : on peut changer la sauvegarde librement (recycleurs → ramasseurs).

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (v6).
- 30/11 : récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`), cahier phase 8.
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; réglages Auto et créatures
  selon l'avancement, envoyés ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours de jeu lot 1 (v8 ; arbre en trop perdu, « Max » ≤ 100, arbres rangés liés à leur
  planète, Auto bloqué sans favori) ; 200 tests.
- 01/12 : lot 2, chantiers 1 à 3 (barre de graines, structures E / R / T, œufs et graines par
  planète avec carte R à 3 animaux) ; 205 tests.
- 01/12 : lot 2, chantier 4 (performances : feuilles partagées entre arbres, plus grosses) ; 207 tests.
