# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (branche `phase-4`) : retour sur les planètes, marchand, observatoire, reliques et **5a**
  (planètes 3 à 5) **validés** (29/11) ; **5b** (planètes générées, Poussière d'étoile, pages et six
  socles) **codée, à tester**.
- Phases 5 et 6 : pas commencées (`PROMPT.md`, section 10).
- Derniers tests : 125 réussis (29/11, sauvegarde toujours en version 4). Dans Studio : saut à la planète
  12, carte et rappel de l'atout, trois pages à l'observatoire, formes des planètes 1 à 40 dessinées sans
  erreur.
- Rythme simulé : planètes 6 à 9 en 86, 99, 97 et 102 min (visé 85, 90, 95, 100), palier d'environ
  120 min mesuré sur une partie jusqu'à la planète 18.
- `phase-4` n'est ni fusionnée dans `main` ni envoyée sur GitHub : attendre la validation de la 5b.

## Prochaine étape

Faire tester la 5b (`TestPlanet`, voir `README.md`). Après validation, la phase 4 est finie : proposer la
fusion de `phase-4` dans `main` (avec accord), puis la phase 5 (visites entre joueurs).

## Problèmes ouverts

- Durées, prix du marchand et production des ressources calculés sur des parties simulées : à confirmer
  en jouant. Sur les suites de planètes, le joueur automatique ne va chez le marchand que toutes les
  3 minutes au plus, et n'achète aucune amélioration de planète (elles accélèrent le jeu).
- Jusqu'à la planète 7 environ, le recyclage freine la construction (feuilles en attente) ; à partir de
  la 9, c'est le ramassage des feuilles.
- Changer les listes de `GeneratedPlanetConfig` change le nom, l'apparence ou l'atout de planètes que des
  joueurs ont déjà : à figer avant publication.
- Studio n'affiche plus le bouton Rojo (module pourtant installé) : reconstruire le lieu avec
  `rojo build` et le rouvrir, ou recopier les scripts par le serveur MCP (fait le 29/11) ; vérifier
  avant de tester que Studio a le nouveau code.
- Observatoire et flèches pas essayés au doigt ni sur un écran de téléphone ; une page de cinq planètes
  fait jusqu'à 10 000 éléments à afficher.
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, plusieurs joueurs, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Détails de la phase 4 dans `PROMPT.md`, section 7 : planète terminée, marchand, observatoire, reliques.
- 29/11, 5a : planètes 3 à 5 à la taille de la Roche, montée douce (1 h, 1 h 10, 1 h 20), bloc plus cher
  en feuilles, un thème d'améliorations par ressource.
- 29/11, 5b : planètes générées identiques pour tous, un atout de +25 %, durée jusqu'à 2 h, Poussière
  d'étoile sans niveau maximal, pages de 5 et six socles fixes ; style féérique et cosmique.

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md` ; phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord ; phase 3 livrée dans `main` (neuf compétences, XP à
  300 au plus par niveau, composteurs ralentis pour garder la Terre à 48-52 min).
- 29/11 : phase 4 lancée, étapes 1 à 4 puis 5a validées (sauvegarde en version 4).
