# Build a Planet Incremental : prompt de développement

Tu développes avec moi un jeu Roblox nommé **Build a Planet Incremental**.

## 1. Mission et méthode de travail

- Construis le jeu **par phases** (section 10). Ce document décrit le jeu complet, mais tu ne réalises que la phase demandée. Commence par la **phase 0**.
- À la fin de chaque phase : vérifie le jeu dans Studio, donne-moi une liste courte de choses à tester (PC et téléphone), puis **attends ma validation** avant de continuer.
- Si un choix de jeu manque ou si deux règles se contredisent, pose-moi la question avant de coder. Les choix purement techniques te reviennent.
- Explique-moi en français, simplement, ce que je dois faire à la main dans Studio ou sur le site de Roblox.
- Dis clairement ce qui n'a pas pu être testé.

## 2. Environnement

- **Dépôt GitHub** : `FouSpeed/build_world_roblox_game`, lié à ce dossier. Tout le projet y est déposé.
- **Branches** : une branche par phase, fusionnée dans `main` seulement après mon test et mon accord.
- **Synchronisation** : le code vit dans le dépôt et est envoyé vers Studio avec **Rojo**. Le dépôt est la source de vérité ; ne laisse aucun script qui n'existe que dans Studio.
- **Inspection et tests** : utilise le [serveur MCP intégré à Roblox Studio](https://create.roblox.com/docs/studio/mcp) (réglages de l'Assistant, section serveurs MCP, connexion rapide pour Claude Code).
- **État au départ** : Roblox Studio est installé. Rojo et la connexion MCP ne sont pas encore en place. Demande-moi avant de télécharger ou d'installer quoi que ce soit.
- **Compte Roblox** : `Fouspeed`. Je me connecte et je publie moi-même. Ne saisis jamais de mot de passe.

## 3. Public et direction artistique

- Public : **8 à 14 ans**.
- **Mobile d'abord**, puis PC.
- Style cartoon low-poly, couleurs vives, construit avec des pièces Roblox simples. **Aucun modèle de la Toolbox.**
- Interface en **français et en anglais**, selon la langue du joueur. Aucun texte écrit en dur dans les scripts.

## 4. La planète

### Départ
Le joueur se trouve sur une petite planète presque vide : quelques tuiles de terre, un arbre, un composteur manuel et le vide autour.

### Forme et déplacement
- Le joueur **marche sur une sphère**, avec une gravité dirigée vers son centre.
- La surface est faite de **tuiles carrées courbées** autour de la sphère (pas de cubes en escalier ni d'hexagones). Première planète : environ 800 tuiles, environ 100 studs de diamètre, un tour en 20 secondes environ.
- Le joueur est **retenu au bord** des tuiles posées : il ne tombe jamais à travers la planète.
- Les trous laissent voir un **noyau lumineux**.

### Construction
- Les tuiles manquantes sont des **emplacements fantômes**. Le joueur approche et ils se remplissent avec ses blocs. Il n'y a pas de construction libre.
- Une barre affiche le **pourcentage** de la planète complété.

### Boucle de base
1. Les feuilles tombent des arbres au fil du temps.
2. Le joueur les ramasse en marchant dessus, dans un **sac à capacité limitée** (améliorable).
3. Le composteur transforme les feuilles en blocs.
4. Le joueur pose les blocs, ce qui rapporte des **pièces** et de l'**XP**.
5. Les pièces achètent des machines, des améliorations et des œufs.

### Rythme
- Première planète : **45 à 60 minutes** de jeu actif.
- Première machine automatique débloquée en **moins de 10 minutes**.

## 5. Ressources

| Ressource | Obtention | Usage |
|---|---|---|
| Feuilles | Arbres | Alimenter les machines de recyclage |
| Blocs | Recyclage | Construire la planète |
| Pièces | Pose de blocs | Achats sur l'île commune |
| XP | Pose et recyclage | Niveaux et points de compétence |
| Cristaux de renaissance | Renaissance | Plus de pièces et production plus rapide, en permanence |
| Ressource de planète | Retour sur une planète terminée | Améliorations permanentes liées à cette planète |

## 6. Progression

### Machines
- Achetées sur l'île commune, puis **placées librement** sur une tuile posée de sa planète.
- Types : composteurs et recycleurs, ramasseurs de feuilles, poseurs de blocs, planteurs.
- Chacune s'améliore par niveaux.

### Arbres
Le joueur plante d'autres arbres avec des graines pour produire plus de feuilles.

### Animaux (obtenus au hasard dans des œufs)
- Chaque espèce a un **rôle fixe** : ramasser, poser, recycler ou planter.
- La **rareté** (commun, rare, épique, légendaire) détermine la puissance.
- Le **premier œuf** donne toujours un ramasseur.
- **3 animaux identiques fusionnent** en une version plus forte.
- Un animal rare ou mieux est **garanti tous les 20 œufs**.
- **3 animaux actifs** au maximum au départ.
- Les œufs s'achètent **uniquement avec des pièces**. On ne vend aucun bonus de chance.

### Règles Roblox sur l'aléatoire
Des pass et des boosts payants font gagner des pièces plus vite. Applique donc par prudence les [règles des objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) (relis la page avant de coder) :
- afficher toutes les issues possibles et leurs chances chiffrées (total 100 %) **avant** l'achat, y compris l'effet de la garantie ;
- vérifier `ArePaidRandomItemsRestricted` avec `PolicyService:GetPolicyInfoForPlayerAsync()` ; pour les joueurs concernés, remplacer les œufs par l'**achat direct d'un animal choisi** ; si la vérification échoue, considérer le joueur comme concerné ;
- me rappeler de déclarer ce point dans le questionnaire de maturité du contenu.

### Arbre de compétences
- Chaque niveau d'XP donne un point.
- Trois branches : **Récolte**, **Recyclage**, **Construction**.
- Réinitialisation gratuite.

### Gains hors ligne
Machines et animaux continuent à produire à **50 %** pendant **4 heures** au maximum.

## 7. Renaissance et planètes

### Renaissance
- Possible quand la planète est complétée à **100 %**.
- **Remis à zéro** pour la nouvelle planète : feuilles, blocs, pièces, machines, arbres plantés.
- **Conservé** : XP et compétences, animaux, reliques, cristaux de renaissance, ressources de planète et leurs améliorations, achats Robux.

### Liste des planètes
| N° | Planète | Ressource de planète |
|---|---|---|
| 1 | Terre (terre et herbe) | Humus |
| 2 | Roche | Quartz |
| 3 | Désert | Ambre |
| 4 | Océan et glace | Perle |
| 5 | Lave | Obsidienne |
| 6+ | Planètes générées sans fin | Poussière d'étoile |

- Chaque nouvelle planète apporte de nouveaux matériaux, chacun avec sa **propre machine de recyclage**.
- La taille augmente jusqu'à **2 000 tuiles au maximum** (environ 160 studs de diamètre). Au-delà, la difficulté vient du coût des matériaux.

### Observatoire (monde personnel)
- Une plateforme personnelle dans l'espace, accessible par un portail.
- On y voit **au loin dans le ciel** toutes ses planètes terminées et celle en cours, avec leur véritable apparence. Ce ne sont **pas des miniatures** : le joueur doit avoir l'impression d'observer de très grands astres de très loin.
- En sélectionnant une planète, on voit son nom et son bonus, avec un bouton **« Y aller »** pour les planètes terminées.
- Un **socle par planète terminée** accueille une **relique** à bonus permanent.
- Les reliques tombent rarement du recyclage, et chaque planète terminée en garantit une. Elles ne s'achètent **jamais** avec des Robux.

### Retour sur une planète terminée
- Elle garde son apparence et ses arbres. Pas de machines ni de construction.
- Sa ressource **apparaît peu à peu à la surface** et se ramasse en marchant, avec l'aide des animaux.
- Un stock de **50 au maximum** s'accumule en l'absence du joueur.
- La planète en cours **continue de produire** pendant ce temps.
- Chaque ressource achète des améliorations permanentes liées à sa planète, chez un **marchand des planètes** sur l'île commune.

## 8. Multijoueur

- **8 joueurs** par serveur.
- Une **île commune** avec une gravité normale, entourée des planètes des joueurs, reliées par des portails.
- **Tous les achats d'améliorations** en pièces ou en ressources se font sur l'île commune.
- Une seule planète est affichée en détail par joueur : celle où il se trouve. Un visiteur voit celle-là. Les planètes observées de loin utilisent un rendu allégé.
- Les visiteurs autorisés peuvent aussi venir dans l'observatoire.
- Visites en **lecture seule** : un visiteur ne ramasse, ne pose et ne modifie rien.
- Le propriétaire choisit : **tout le monde** (par défaut), **amis** ou **personne**.
- **Aucun échange** d'animaux ou d'objets entre joueurs.

## 9. Boutique Robux

- **Une seule fenêtre**, ouverte par un bouton de l'interface.
- **Aucune fenêtre surgissante** et **aucun objet de vente sur la carte**.
- Pass permanents (Game Passes) : pièces ×2, ramassage automatique, 2 animaux actifs de plus, gains hors ligne pendant 12 heures.
- Boosts temporaires (produits développeur) : production ×2 pendant 30 minutes.
- Le jeu doit être **entièrement finissable sans payer**.
- Je crée les pass et les produits sur le tableau de bord Roblox ; mets leurs identifiants dans un fichier de configuration.
- Chaque achat doit être traité une seule fois et survivre à une déconnexion.

## 10. Phases

Chaque phase est terminée quand son critère est vérifié et que je l'ai validée.

| Phase | Contenu | Critère de réussite |
|---|---|---|
| **0** | Prototype de gravité et de caméra sur une petite sphère, avec quelques tuiles, le blocage au bord et un saut | Marcher, sauter et faire un tour complet est agréable sur mon téléphone et sur PC |
| **1** | Boucle de base, planète Terre, île commune avec le marchand (machines et sac), sauvegarde, renaissance vers la planète Roche, serveur à 8 planètes | Un nouveau joueur termine la Terre en 45 à 60 minutes, renaît, quitte, revient et retrouve sa progression |
| **2** | Animaux et œufs, arbres à planter, gains hors ligne | Chances affichées, joueur restreint géré, fusion et garantie vérifiées |
| **3** | Arbre de compétences | Les trois branches ont un effet visible et se réinitialisent |
| **4** | Observatoire, reliques, retour sur les planètes, marchand des planètes, planètes 3 à 5 et générateur | Les planètes terminées sont visibles de loin, visitables et productives |
| **5** | Visites entre joueurs et réglages d'accès | Test à plusieurs : les trois réglages fonctionnent et un visiteur ne peut rien modifier |
| **6** | Boutique Robux | Achats testés en mode test, aucun pop-up |

### Détail de la phase 0
C'est le **plus gros risque** du projet.
- Piste à évaluer : [`ControllerManager.UpDirection`](https://robloxapi.github.io/ref/class/ControllerManager.html). La direction du déplacement doit être tournée selon cette orientation, et la caméra est à développer.
- Un [bug signalé](https://devforum.roblox.com/t/aircontrollermaintainlinearmomentum-doesnt-respect-updirection-when-it-is-disabled/3566450) concerne le mouvement en l'air : vérifie s'il existe toujours.
- Je teste sur téléphone avant toute suite.
- Si le résultat n'est pas agréable, propose-moi le repli : une **île plate et ronde** à gravité normale, qui devient un globe vu de loin une fois terminée. Ne bascule pas sans mon accord, et adapte alors ce document.

## 11. Exigences techniques

- Luau typé, code découpé en modules clairs.
- **Le serveur décide** de tout ce qui touche aux ressources, aux achats et aux tirages aléatoires ; il valide chaque demande du client (distance, fréquence, solde, droits).
- Sauvegarde fiable avec verrouillage de session (par exemple ProfileStore), avec des données versionnées pour les ajouts des phases suivantes.
- Toutes les valeurs d'équilibrage (coûts, vitesses, chances, tailles) dans des fichiers de configuration.
- Performances mobiles : jusqu'à 8 planètes de 2 000 tuiles. Mesure sur téléphone et vise au moins 30 images par seconde sur un appareil modeste.
- Interface lisible sur petit écran, avec de gros boutons.
- Un tutoriel court, sans texte long, guide la première boucle.
- Un `README.md` explique comment lancer, synchroniser et tester le projet.

## 12. À confirmer avec moi avant la phase concernée

Ces points sont des propositions que je n'ai pas encore validées :

1. **Avant la phase 1** : à partir de la planète Roche, chaque planète a ses propres arbres, dont les feuilles alimentent la machine de recyclage de son matériau.
2. **Avant la phase 1** : le composteur manuel est offert dès le départ de chaque planète.
3. **Avant la phase 4** : les planètes 3 à 5 et le générateur sont réalisés en phase 4. Un joueur qui termine la Roche avant cela voit un message « bientôt disponible ».
