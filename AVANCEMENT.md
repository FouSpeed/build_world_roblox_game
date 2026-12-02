# Avancement : Build a Planet Incremental

Dernière mise à jour : 2 décembre 2026

## Où on en est

- Phases **0 à 8**, mode Auto, aide `TestTurbo`, retours de jeu lots 1 et 2, dans `main`
  (sauvegarde **v14** + champs des chantiers 5 et 7). `main` envoyé sur GitHub le 02/12
  (`9231275`). Tests : 244 réussis (02/12).
- Sortie, chantiers **1 à 7** (qualité, simplifier, graphismes et sons, créatures au centre,
  revenir chaque jour, social, boutique) fusionnés dans `main`.

## Prochaine étape : préparer la sortie (une branche et une session par chantier, dans cet ordre)

1-7. ~~Qualité~~, ~~simplifier~~, ~~graphismes et sons~~, ~~créatures au centre~~, ~~revenir
   chaque jour~~, ~~social~~, ~~boutique~~ : faits. Reste à l'utilisateur, après publication :
   créer 5 pass et 3 produits (`README.md`).
8. **Faire jouer 3 ou 4 enfants** sans rien leur expliquer (fiche :
   `docs/fiche-observation-enfants.md`), puis corriger ce qui les bloque. Branche
   `feature/avant-enfants` : « Aller à » et 👥 suivent le boost (plus de chevauchement), à
   essayer par l'utilisateur puis fusionner.

## Problèmes ouverts

- Mode Auto : le 👍 ne peut être ni donné ni vérifié par un script ; `PromptSetFavorite` jamais
  essayé, jeu pas publié.
- Jamais essayés pour de vrai : classements et records de la semaine entre serveurs, mesure dans
  le Creator Dashboard, bonus d'amis et visites à plus de 2, **aide entre amis et animal qui suit
  vus à 2 joueurs** (seulement tests et un essai à 1), boutique et **badges** (identifiants à 0),
  téléphone, vraie sauvegarde (cadeau du jour compris), manette, anglais.
- Badges : l'utilisateur crée les 10 badges après publication (5 gratuits par jour, `README.md`).
- Boutons 🎁 et 📖 : le clic n'a pas pu être essayé par Claude (souris simulée sans effet).
- Interface : la liste des joueurs de Roblox (en haut à droite) recouvre le bouton « Machines »
  (vu le 02/12, pas corrigé).
- Avec `TestStore` et l'accès de Studio aux API, les achats d'essai vont dans la vraie sauvegarde.
- Manette : E et R utilisent le même bouton X aux structures.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité) ;
  nommer le jeu **Build a Planet** (sans « Incremental ») à la publication.
- Sons : l'utilisateur veut à terme un son à chaque action (achats, plantation, pose, fusion…).
- Prix des œufs fixes (150 à 90 000) : les chiffres grossissent peu. Portail de l'observatoire
  ouvert dès le début (seul le bouton 🔭 est caché).
- Rythme : la Terre en 10,4 min, les planètes 9 et 10 à peine 2× plus rapides (test à la limite).

## Décisions récentes
- 02/12 : **boutique à 8 articles** (`PROMPT.md` § 9) : les 6 déjà prêts, plus la **pluie dorée**
  (produit, 99 R, 3 min, tout le serveur : créatures dorées, 1 sur 10 arc-en-ciel) et le pass
  **grosses créatures** (149 R, taille tirée deux fois, compte dans les records). Les créatures
  rares s'achètent donc désormais (indirectement).
- 02/12 : **social** : en visite, on attrape les créatures de l'ami (pièces à l'ami, le visiteur
  reçoit 50 % de leur valeur chez lui, `CreatureConfig.HelperShare` ; ni combo ni record ; la
  dorée du début reste au propriétaire). Le meilleur animal possédé (`AnimalRules.best`, attribut
  `Pet`) suit son joueur sur l'île (`PetFollowers`). Pourcentage (attribut `Percent`) sous les
  planètes autour de l'île et sur les portails.
- 02/12 : **cadeau du jour** (🎁, minuit UTC, tour de 7, **pas de série**, aide `TestDays`) ;
  **carnet de collection** (📖, 5 pages, page complète = +10 % de pièces pour toujours) ;
  **10 badges** (`BadgeConfig`, `BadgeRules`, `BadgeAwards`), remis aussi après coup.
- 02/12 : **créatures au centre (v14)** : 3 sortes par planète, taille au hasard, combos, dorée
  garantie après 60 captures, créature recherchée ; records de la semaine (`SizeRecords`), 📊.

## Historique

- 28/11 : phases 0 à 3. 29/11 : phases 4 à 6 (v4, v5). 30/11 : phase 7 (v6), cahier phase 8,
  récapitulatif de 20 vidéos de conseils (`docs/conseils-youtube.md`).
- 01/12 : phase 8 (v7, mesure, amis, classements) envoyée ; mode Auto ; aide `TestTurbo` ; 196 tests.
- 01/12 : retours lot 1 (v8) ; lot 2, chantiers 1 à 10 (v9 à v12) ; 213 tests. Analyse du concept
  (`docs/analyse-jeu.md`). Rojo marche (`rojo serve`) ; tests en mode Play.
- 02/12 : chantiers 1 à 3 de la sortie (qualité, v13, sons, ouverture progressive) ; chantier 4
  (créatures au centre, v14) ; chantier 5 (cadeau du jour, carnet, badges) ; 239 tests.
- 02/12 : chantier 6 (social : aide entre amis, animal qui suit, pourcentages) ; 241 tests.
- 02/12 : chantier 7 (boutique : pluie dorée, pass grosses créatures) ; 244 tests. Pas essayé
  par l'utilisateur avant la fusion ; créatures dorées vues seulement dans les tests.
