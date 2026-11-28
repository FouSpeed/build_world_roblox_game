# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (branche `phase-4`), une fonctionnalité à la fois :
  1. Retour sur une planète terminée et sa ressource : **validé** (29/11).
  2. Marchand des planètes. 3. Observatoire. 4. Reliques. 5. Planètes 3 à 5 et générateur : pas commencés.
- Phases 5 et 6 : pas commencées (`PROMPT.md`, section 10).
- Derniers tests : 82 réussis (29/11) sur le code actuel. Dans Studio : visite, sacs, ramassage en
  marchant, portail, réapparition et menu Arbres vérifiés.
- `phase-4` n'est ni fusionnée dans `main` ni envoyée sur GitHub : attendre la fin de la phase.

## Prochaine étape

Étape 2 de la phase 4, sur la branche `phase-4` : le marchand des planètes (`PROMPT.md`, section 7). Avant
de coder, demander quelles améliorations achète chaque ressource, leurs prix, et l’aspect du marchand.

## Problèmes ouverts

- Production de ressource (`GameConfig`, `ResourcePerSecond`) provisoire : à régler avec les prix du
  marchand. L’Humus ne sert encore à rien.
- Tant que l'observatoire n'existe pas, on ne retourne sur une planète qu'avec l'aide de test.
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, plusieurs joueurs, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée de joueur ne doit être perdue.
- Planète terminée : hors ligne 50 % pendant 4 h au plus ; les ramasseurs suivent le joueur ; ses arbres
  font tomber des graines sur place seulement (aucun achat) ; rareté et niveau comptent ; sacs noués.
- Phase 3 : neuf compétences, un niveau d'XP à 300 XP au plus, composteurs un peu ralentis pour garder la
  Terre à 48-52 min.

## Historique

- 28/11 : cadrage et rédaction de `PROMPT.md`.
- 28/11 : phases 0, 1 et 2 livrées dans `main`.
- 28/11 : économie de contexte puis carnet de bord installés ; phase 3 livrée dans `main`.
- 29/11 : phase 4 lancée, étape 1 validée (sauvegarde en version 3).
