# Avancement : Build a Planet Incremental

Dernière mise à jour : 1er décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo` et **retours de jeu (lot 1)** validés, dans `main`
  (pas envoyés sur GitHub depuis `e514bab`). Sauvegarde **v8**. Tests : 202 réussis (01/12).
- Retours lot 1 : compétences « Max » / « Tout répartir » ; « Composteurs rapides » vide le sac
  +25 %/niveau ; fenêtre « Planète terminée ! » ; graines plantables partout (v8) ; bouton « Max »
  sur tous les achats (`BuyMax`, 100 au plus, touche R aux structures) ; arbres en trop
  (`TreeRules.plantExtra` : échange avec le plus faible ou arbre perdu) ; bouton « Paramètres »
  (visites + échange automatique `autoSwap`).

## Prochaine étape : retours lot 2 (une branche et une session par chantier, dans cet ordre)

1. ~~Barre de graines~~ : fait (« Planter tout » fixe, cases qui défilent avec flèches ◀ ▶).
2. ~~Structures d'œufs~~ : fait (E = 1 œuf, R = 3, T = automatique ; plus de « Max » ; attente de
   l'éclosion, `LootConfig.HatchSeconds`).
3. **Œufs et graines débloqués par planète** : planète 1 = 1er œuf et 1re graine, planète 2 = 2e…
4. **Performances** (vues avec TestTurbo ×500, à vérifier sans) : plafonner graines tombées et
   feuilles des arbres de haut niveau (ou le niveau des arbres).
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
- Manette : E et R utilisent le même bouton X aux structures (déjà le cas avant).
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).

## Décisions récentes

- 01/12 : Rojo marche à nouveau (`rojo serve` + Studio connecté) : les changements arrivent seuls.
- 01/12 : R ouvre 3 œufs payés ensemble (tous ou aucun), une seule carte ; T s'arrête sans pièces,
  en s'éloignant ou sur une autre touche.
- 01/12 : arbre en trop pas plus rare (ou échange refusé) = perdu ; l'arbre remplacé disparaît.
- 01/12 : les arbres rangés restent liés à leur planète (seules les graines vont partout).
- 01/12 : « Max » ne dépasse jamais 100 achats ; un seul message et un seul œuf montré.
- 01/12 : jeu pas publié : on peut changer la sauvegarde librement (recycleurs → ramasseurs).
- 01/12 : Auto « tout » chasse aussi les créatures ; mode Auto bloqué sans favori (prévenu des
  règles de Roblox sur les J'aime).

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (sauvegardes v4, v5). 30/11 : phase 7 (v6).
- 30/11 : récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`), cahier phase 8.
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; réglages Auto et créatures
  selon l'avancement, envoyés ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours de jeu lot 1 (v8), fusionnés ; 200 tests.
- 01/12 : lot 2, chantier 1 : barre de graines qui défile (`feature/barre-graines`).
- 01/12 : lot 2, chantier 2 : structures d'œufs E / R / T (`feature/structures-oeufs`) ; 202 tests.
