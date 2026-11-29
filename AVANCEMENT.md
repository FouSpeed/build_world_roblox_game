# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (branche `phase-4`), une fonctionnalité à la fois :
  1. Retour sur une planète terminée et sa ressource : **validé** (29/11).
  2. Marchand des planètes : **validé** (29/11).
  3. Observatoire : **validé** (29/11).
  4. Reliques : codées et testées (29/11), **à valider** par l'utilisateur.
  5. Planètes 3 à 5 et générateur : pas commencés.
- Phases 5 et 6 : pas commencées (`PROMPT.md`, section 10).
- Derniers tests : 105 réussis (29/11, sauvegarde en version 4). Dans Studio : carte d'une relique,
  renaissance, socle vide, fenêtre du socle, pose, changement, retrait, fiche de la planète.
- `phase-4` n'est ni fusionnée dans `main` ni envoyée sur GitHub : attendre la fin de la phase.

## Prochaine étape

Faire tester les reliques (aide : attributs `TestFill` et `TestRelics`, voir `README.md`). Une fois
validées, étape 5 : planètes 3 à 5 et générateur (poser d'abord les questions de jeu et de style).

## Problèmes ouverts

- Reliques : taille sur les socles et formes à juger à l'écran. Vu du point d'arrivée, le personnage
  peut cacher un socle. Jamais essayées au doigt, sur téléphone ou avec le texte anglais.

- Prix du marchand et production d'Humus (`PlanetUpgradeConfig`, `ResourcePerSecond`) calculés sur des
  parties simulées : la durée de « 3 à 4 jours » reste à confirmer en jouant.
- Quartz impossible à obtenir (et sans amélioration) tant que la planète 3 n'existe pas.
- Studio n'affiche plus le bouton Rojo (module pourtant installé) : reconstruire le lieu avec
  `rojo build` et le rouvrir, ou recopier les scripts par le serveur MCP (fait le 29/11) ; vérifier
  avant de tester que Studio a le nouveau code.
- Observatoire pas essayé au doigt ni sur un écran de téléphone en largeur. Ses planètes sont prévues
  jusqu'à 15 sans se toucher : à revoir avec le générateur (étape 5).
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, plusieurs joueurs, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Planète terminée : hors ligne 50 % pendant 4 h au plus ; les ramasseurs suivent le joueur ; ses arbres
  font tomber des graines sur place seulement (aucun achat) ; rareté et niveau comptent ; sacs noués.
- Marchand (29/11) : quatre améliorations de l'Humus, 10 niveaux de +5 %, 90 puis ×1,5 ; astronaute
  derrière un stand violet et bleu nuit (détail dans `PROMPT.md`, section 7).
- Observatoire (29/11) : un portail anneau sur l'île, disque violet nuit, planètes en arc à toucher,
  retour à l'observatoire après une visite, socles avec les reliques (détail dans `PROMPT.md`, section 7).
- Reliques (29/11) : six, un bonus chacune, +10 % puis +5 % par doublon (niveau 5) ; 1 sur 1 000 blocs
  en jeu, une offerte à 100 % ; socles à toucher en arc ; trésors cartoon, étoiles, carte au centre
  (détail dans `PROMPT.md`, section 7).
- Phase 3 : neuf compétences, un niveau d'XP à 300 XP au plus, composteurs un peu ralentis pour garder la
  Terre à 48-52 min.

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md`.
- 28/11 : phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord installés ; phase 3 livrée dans `main`.
- 29/11 : phase 4 lancée, étapes 1 à 3 validées (sauvegarde en version 3).
