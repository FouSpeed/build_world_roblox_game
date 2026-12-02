# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2 validés, dans `main`
  (sauvegarde **v14**, pas envoyés sur GitHub depuis `e514bab`). Tests : 224 réussis (02/12).
- Sortie, chantiers **1 à 4** (qualité, simplifier, graphismes et sons, créatures au centre)
  validés et fusionnés dans `main`.

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1-4. ~~Qualité~~, ~~simplifier~~, ~~graphismes et sons~~, ~~créatures au centre~~ : faits.
5. **Revenir chaque jour** : cadeau quotidien, série de connexions, badges ; carnet de collection
   (animaux, arbres, créatures rares) avec une récompense par page. Les captures par sorte et par
   rareté sont déjà comptées (`creatureCatches`, `creatureBiggest`).
6. **Social, sans échanges** : aider un ami à attraper ses créatures, meilleur animal qui suit sur
   l'île, planètes des autres visibles autour de l'île avec leur pourcentage.
7. **Boutique** (l'utilisateur crée 4 pass et 2 produits, `README.md`).
8. **Faire jouer 3 ou 4 enfants** sans rien leur expliquer, puis corriger ce qui les bloque.

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Jamais essayés pour de vrai : classements et records de la semaine entre serveurs, mesure dans
  le Creator Dashboard, bonus d'amis et visites à plus de 2, boutique (identifiants à 0),
  téléphone (bouton 📊 compris), vraie sauvegarde, manette, anglais.
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : l'utilisateur veut à terme un son à chaque action (achats, plantation, pose, fusion…).
- Prix des œufs fixes (150 à 90 000) : les chiffres grossissent peu. Portail de l'observatoire
  ouvert dès le début (seul le bouton 🔭 est caché).
- Rythme : la Terre en 10,4 min, les planètes 9 et 10 à peine 2× plus rapides (test à la limite).

## Décisions récentes
- 02/12 : **créatures au centre (v14)** : 3 sortes par planète (5 nouvelles : coccinelle, escargot,
  abeille, grenouille, méduse ; la 3e plus rare). **Taille au hasard** ×exp(N(0 ; 0,3)), sans
  limite (×2 ≈ 1 sur 100, ×3 ≈ 1 sur 8 000), pièces × taille, montrée en cm ; elle remplace la
  géante. **Combos** (< 3 s, +10 % par palier, max +50 %). Dorée garantie après 60 captures sans
  rare ; annonce et flèche vers les rares. **Créature recherchée** (5/4/3 selon la rareté, 10
  normales en récompense) dès le premier décollage. « +1 créature » accélère aussi l'arrivée.
- 02/12 : **records de la semaine** (lundi 0 h UTC) : la plus grosse de chaque sorte attrapée par
  le joueur lui-même, sur 12 statues du jardin des records de l'île (`SizeRecords`, magasin
  trié par sorte et par semaine). **Bouton 📊** : statistiques, demandées au serveur à l'ouverture.
  Aide `TestBig` (créature de la taille voulue). Le mode Auto évite les créatures près du portail.
- 02/12 : **graphismes et sons** : sons gratuits de Roblox (liste dans `src/client/Audio.luau`),
  musique calme, réglages Musique et Bruitages ; fanfare dès **épique** ; flash au décollage.
- 02/12 : **v13, moins de bonus mais plus forts** (compétences 5, reliques 4, marchand 7) ;
  **ouverture progressive** (`Unlocks`) ; **qualité basse** par défaut sur tactile.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8) ; lot 2, chantiers 1 à 10 (v9 à v12) ; 213 tests. Analyse du concept
  (`docs/analyse-jeu.md`). Rojo marche (`rojo serve`) ; tests en mode Play.
- 02/12 : chantiers 1 à 3 de la sortie (qualité, simplifier v13, graphismes et sons) ; 222 tests.
  Puis chantier 4 (créatures au centre, tailles, records, statistiques, v14) ; 224 tests.
