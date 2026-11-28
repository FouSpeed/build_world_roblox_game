# Avancement : Build a Planet Incremental

Dernière mise à jour : 28 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** : demandée puis interrompue avant tout travail (aucune branche, aucun code). Phases 5 et 6 :
  pas commencées (liste dans `PROMPT.md`, section 10).
- Derniers tests : 73 réussis sur le code de la phase 3, inchangé depuis.

## Prochaine étape

Lancer la phase 4 : créer la branche `phase-4` depuis `phase-3` (même code que `main`, plus ce carnet),
puis poser les questions de la section 12 de `PROMPT.md` avant de coder.

## Problèmes ouverts

- Questions à poser avant la phase 4 : production hors ligne des planètes terminées ; place des animaux
  quand le joueur est sur une planète terminée (`PROMPT.md`, section 12).
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié dans les tests automatiques ni dans Studio : vrai téléphone, vraie sauvegarde, plusieurs
  joueurs, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Règles d'économie de contexte ajoutées à `CLAUDE.md` (`08f48ff`).
- Phase 3 : neuf compétences, un niveau d'XP à 300 XP au plus, composteurs un peu ralentis pour garder la
  Terre à 48-52 min.

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md`.
- 28/11 : phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord installés ; phase 3 livrée dans `main`.
