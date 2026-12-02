# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2 validés, dans `main`
  (sauvegarde **v14** + champs du chantier 5, pas envoyés sur GitHub depuis `e514bab`).
  Tests : 239 réussis (02/12).
- Sortie, chantiers **1 à 5** (qualité, simplifier, graphismes et sons, créatures au centre,
  revenir chaque jour) validés et fusionnés dans `main`.

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1-5. ~~Qualité~~, ~~simplifier~~, ~~graphismes et sons~~, ~~créatures au centre~~, ~~revenir
   chaque jour~~ : faits.
6. **Social, sans échanges** : aider un ami à attraper ses créatures, meilleur animal qui suit sur
   l'île, planètes des autres visibles autour de l'île avec leur pourcentage.
7. **Boutique** (l'utilisateur crée 4 pass et 2 produits, `README.md`).
8. **Faire jouer 3 ou 4 enfants** sans rien leur expliquer, puis corriger ce qui les bloque.

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Jamais essayés pour de vrai : classements et records de la semaine entre serveurs, mesure dans
  le Creator Dashboard, bonus d'amis et visites à plus de 2, boutique et **badges** (identifiants
  à 0), téléphone, vraie sauvegarde (cadeau du jour compris), manette, anglais.
- Badges : l'utilisateur crée les 10 badges après publication (5 gratuits par jour, `README.md`).
- Boutons 🎁 et 📖 : le clic n'a pas pu être essayé par Claude (souris simulée sans effet).
- Interface : le panneau du boost recouvre le panneau « Aller à » (vu le 02/12, pas corrigé).
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : l'utilisateur veut à terme un son à chaque action (achats, plantation, pose, fusion…).
- Prix des œufs fixes (150 à 90 000) : les chiffres grossissent peu. Portail de l'observatoire
  ouvert dès le début (seul le bouton 🔭 est caché).
- Rythme : la Terre en 10,4 min, les planètes 9 et 10 à peine 2× plus rapides (test à la limite).

## Décisions récentes
- 02/12 : **cadeau du jour** (🎁, minuit UTC) : tour de 7 cadeaux (pièces en créatures de la
  planète, ou boost ; les deux le 7e jour). **Pas de série** (choix de l'utilisateur) : un jour
  manqué, on reprend au suivant. Aide `TestDays`.
- 02/12 : **carnet de collection** (📖) : 5 pages (12 animaux, 6 arbres, 12 créatures, 12 dorées,
  12 arc-en-ciel), relevées d'après la partie ; page complète = **+10 % de pièces pour toujours**.
  Boutons 🎁 et 📖 visibles dès le début ; leurs annonces après le tutoriel (`Unlocks.announcements`).
- 02/12 : **10 badges** (`BadgeConfig`, `BadgeRules`, `BadgeAwards`), conditions lues dans la
  partie, remis aussi après coup.
- 02/12 : **créatures au centre (v14)** : 3 sortes par planète, taille au hasard (pièces × taille),
  combos, dorée garantie après 60 captures, créature recherchée ; records de la semaine sur
  l'île (`SizeRecords`), bouton 📊.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8) ; lot 2, chantiers 1 à 10 (v9 à v12) ; 213 tests. Analyse du concept
  (`docs/analyse-jeu.md`). Rojo marche (`rojo serve`) ; tests en mode Play.
- 02/12 : chantiers 1 à 3 de la sortie (qualité, v13 moins de bonus mais plus forts, sons gratuits
  de Roblox, ouverture progressive) ; chantier 4 (créatures au centre, v14) ; 224 tests.
- 02/12 : chantier 5 (cadeau du jour, carnet de collection, badges) ; 239 tests.
