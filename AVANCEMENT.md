# Avancement : Build a Planet Incremental

Dernière mise à jour : 28 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance) et **2** (animaux,
  œufs, arbres à planter, gains hors ligne) : dans `main` et sur GitHub (`dc7061b`).
- Phase **3** (arbre de compétences) : **en cours** sur la branche `phase-3`, code non commité, ni terminé
  ni validé.
- Phases 4 à 6 : pas commencées (liste dans `PROMPT.md`, section 10).

## Prochaine étape

Terminer la phase 3 sur la branche `phase-3`, la vérifier dans Studio, puis donner la liste des tests PC
et téléphone à valider.

## Problèmes ouverts

- `PROMPT.md` et le code de la phase 3 ne sont pas commités.
- Questions à poser avant la phase 4 : production hors ligne des planètes terminées ; place des animaux
  quand le joueur est sur une planète terminée (`PROMPT.md`, section 12).
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Règles d'économie de contexte ajoutées à `CLAUDE.md` (`08f48ff`).

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md`.
- 28/11 : phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord installés ; phase 3 ouverte.
