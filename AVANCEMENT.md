# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (branche `phase-4`) : retour sur les planètes, marchand, observatoire et reliques
  **validés** (29/11). Étape 5 coupée en deux : **5a** (planètes 3 à 5, 12 améliorations) **codée, à
  tester** ; **5b** (planètes générées) pas commencée.
- Phases 5 et 6 : pas commencées (`PROMPT.md`, section 10).
- Derniers tests : 115 réussis (29/11, sauvegarde toujours en version 4). Dans Studio : renaissances de
  la Terre à la Lave, visite du Désert, observatoire à cinq planètes, achats au marchand, bilan d'absence.
- Rythme simulé d'une partie enchaînée : Désert 59 min, Océan 68, Lave 80 (3, 3, 6, 10 et 15 feuilles par
  bloc de la Terre à la Lave).
- `phase-4` n'est ni fusionnée dans `main` ni envoyée sur GitHub : attendre la fin de la phase.

## Prochaine étape

Faire tester la 5a (Désert, Océan et glace, Lave). Après validation, **5b** : planètes générées sans fin,
Poussière d'étoile, ciel et socles de l'observatoire. Avant de coder, poser les questions de jeu (ce qui
change d'une planète à l'autre, coût, améliorations, affichage d'un nombre sans fin) et de direction
artistique. C'est la dernière étape avant de proposer la fusion de la phase.

## Problèmes ouverts

- Durées, prix du marchand et production des ressources calculés sur des parties simulées : à confirmer
  en jouant. Sur les suites de planètes, le joueur automatique ne va chez le marchand que toutes les
  3 minutes au plus, et n'achète aucune amélioration de planète (elles accélèrent le jeu).
- Le recyclage freine la construction : les feuilles s'accumulent en attente (plus de 10 000 en fin de
  planète, dès la Terre). Un bloc plus cher allonge donc surtout l'attente aux machines.
- Obsidienne impossible à obtenir tant que la planète 6 n'existe pas (5b).
- Studio n'affiche plus le bouton Rojo (module pourtant installé) : reconstruire le lieu avec
  `rojo build` et le rouvrir, ou recopier les scripts par le serveur MCP (fait le 29/11) ; vérifier
  avant de tester que Studio a le nouveau code.
- Observatoire pas essayé au doigt ni sur un écran de téléphone ; à cinq planètes, environ 7 600 pièces.
  Planètes et socles sont prévus jusqu'à 15 sans se toucher : à revoir en 5b.
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, plusieurs joueurs, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Détails de la phase 4 dans `PROMPT.md`, section 7 : planète terminée, marchand, observatoire, reliques.
- 29/11, 5a (section 7) : planètes 3 à 5 à la taille de la Roche, montée douce (1 h, 1 h 10, 1 h 20),
  bloc plus cher en feuilles, un thème d'améliorations par ressource ; style : un arbre et une machine par
  planète, damier à motifs plats, particules.

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md` ; phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord ; phase 3 livrée dans `main` (neuf compétences, XP à
  300 au plus par niveau, composteurs ralentis pour garder la Terre à 48-52 min).
- 29/11 : phase 4 lancée, étapes 1 à 4 validées (sauvegarde en version 4).
