# Avancement : Build a Planet Incremental

Dernière mise à jour : 29 novembre 2026

## Où on en est

- Phases **0** (gravité et caméra), **1** (boucle de base, île, sauvegarde, renaissance), **2** (animaux,
  œufs, arbres à planter, gains hors ligne) et **3** (arbre de compétences) : validées, dans `main` et sur
  GitHub (fusion `9376c34`).
- Phase **4** (retour sur les planètes, marchand, observatoire, reliques, planètes 3 à 5 et planètes
  générées sans fin) : validée, dans `main` et sur GitHub (29/11, fusion `b31907e`).
- Phase **5** (visites entre joueurs et réglages d'accès) : validée, dans `main` et sur GitHub (29/11,
  fusion `e558754`).
- Phase 6 : pas commencée (`PROMPT.md`, section 10).
- Derniers tests : 136 réussis (29/11, sauvegarde toujours en version 4, un champ ajouté : `guests`).
  Test Studio à 2 joueurs simulés : entrée par le portail, suivi à l'observatoire et sur une planète
  terminée, demandes interdites sans effet, trois réglages (menu au clic), renvoi immédiat, départ du
  propriétaire ; aucune erreur de script.
- Rythme simulé : planètes 6 à 9 en 86, 99, 97 et 102 min (visé 85, 90, 95, 100), palier d'environ
  120 min mesuré sur une partie jusqu'à la planète 18.

## Prochaine étape

Phase **6** (boutique Robux) : code écrit sur la branche `phase-6`, **jamais lancé ni testé**. Reste :
construire (`rojo build`), recopier le code dans Studio, lancer les tests (dont `StoreTests`, neuf),
vérifier la boutique d’essai (`TestStore`, `TestPasses`, `TestBuy`, `TestUnique`), liste de tests PC et
téléphone, étapes create.roblox.com, identifiants à remplir dans `StoreConfig.luau`, `README.md`.
Choix validés le 29/11 : graines toujours directement en inventaire ; arbre unique ×2 aussi en ressource,
graines d’un céleste ; joueur concerné : graines du vide gardées mais non plantables ; arbre du vide à
anneau ; bouton « Boutique » en haut à gauche.

## Problèmes ouverts

- Durées, prix du marchand et production des ressources calculés sur des parties simulées : à confirmer
  en jouant. Sur les suites de planètes, le joueur automatique ne va chez le marchand que toutes les
  3 minutes au plus, et n'achète aucune amélioration de planète (elles accélèrent le jeu).
- Jusqu'à la planète 7 environ, le recyclage freine la construction (feuilles en attente) ; à partir de
  la 9, ce sont les feuilles : l'atout « recyclage » y sert sans doute peu, et un atout « feuilles »
  (écarté sur la foi des premières planètes) n'a pas été mesuré.
- Changer les listes de `GeneratedPlanetConfig` change le nom, l'apparence ou l'atout de planètes que des
  joueurs ont déjà : à figer avant publication.
- Studio n'affiche plus le bouton Rojo (module pourtant installé) : reconstruire le lieu avec
  `rojo build` et le rouvrir, ou recopier les scripts par le serveur MCP (fait le 29/11) ; vérifier
  avant de tester que Studio a le nouveau code.
- Observatoire et flèches pas essayés au doigt ni sur un écran de téléphone ; une page de cinq planètes
  fait jusqu'à 10 000 éléments à afficher.
- Visites : réglage « amis » jamais essayé avec de vrais amis Roblox (en Studio : `TestFriends`) ; jamais
  plus de 2 joueurs en jeu. Un client trafiqué pourrait déplacer son personnage près d'une planète
  fermée, sans rien en recevoir ni rien modifier.
- Cinq questions à poser avant la phase 6 : graine du vide, arbre unique, pass hors ligne (section 12).
- Jamais vérifié : vrai téléphone, vraie sauvegarde, manette, texte anglais à l'écran.
- À faire sur create.roblox.com : déclarer les objets aléatoires payants (questionnaire de maturité).
- Ne pas republier une phase antérieure sur le même lieu : les sauvegardes converties s'abîmeraient.

## Décisions récentes

- Une branche par phase ; fusion dans `main` seulement après test et accord.
- Aucun animal ni machine planteur ; aucune donnée perdue. Détails des phases 4 et 5 : `PROMPT.md` 7 et 8.
- 29/11, visites : le visiteur suit le propriétaire (observatoire seulement s'il y est), renvoi immédiat
  si l'accès est retiré, bouton « Visites » sur l'île, propriétaire prévenu à chaque arrivée.

## Historique

- 28/11 : phases 0 à 3 dans `main`. 29/11 : phases 4 (sauvegarde v4) et 5 validées.
