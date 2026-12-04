# Build a Planet Incremental : prompt de développement

Tu développes avec moi un jeu Roblox nommé **Build a Planet Incremental**.

> **Phase 7** : la section 13 refond le rythme, les planètes, la renaissance, les pièces et les machines.
> Quand elle contredit les sections 4 à 9, **c'est elle qui compte**.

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
Le joueur se trouve sur une petite planète presque vide : quelques tuiles de terre, un arbre basique, un composteur manuel et le vide autour.

### Forme et déplacement
- Le joueur **marche sur une sphère**, avec une gravité dirigée vers son centre.
- La surface est faite de **tuiles carrées courbées** autour de la sphère (pas de cubes en escalier ni d'hexagones). Première planète : 486 tuiles, environ 75 studs de diamètre, un tour en 15 secondes environ (phase 7 ; tailles des dix planètes : section 13).
- Le joueur est **retenu au bord** des tuiles posées : il ne tombe jamais à travers la planète.
- Les trous laissent voir un **noyau lumineux**.

### Construction
- Les tuiles manquantes sont des **emplacements fantômes**. Le joueur approche et ils se remplissent avec ses blocs. Il n'y a pas de construction libre.
- Une barre affiche le **pourcentage** de la planète complété.

### Boucle de base
1. Les feuilles tombent des arbres au fil du temps.
2. Le joueur les ramasse en marchant dessus, dans un **sac à capacité limitée** (améliorable).
3. Le composteur transforme les feuilles en blocs (**3 feuilles pour 1 bloc**).
4. Le joueur pose les blocs, ce qui rapporte de l'**XP**.
5. Les **arbres rapportent des pièces** chaque seconde ; les pièces achètent des machines, des améliorations, des graines et des œufs.

### Rythme
- Première planète : **45 à 60 minutes** de jeu actif, arbres et animaux compris. Si le jeu devient trop rapide, **agrandis les planètes** (voir « Taille des planètes », section 7).
- Première machine automatique débloquée en **moins de 10 minutes**.

## 5. Ressources

| Ressource | Obtention | Usage |
|---|---|---|
| Feuilles | Arbres | Alimenter les machines de recyclage |
| Blocs | Recyclage | Construire la planète |
| Pièces | Arbres, chaque seconde | Achats sur l'île commune |
| XP | Pose et recyclage | Niveaux et points de compétence |
| Cristaux de renaissance | Renaissance | Plus de pièces et production plus rapide, en permanence |
| Poussière d'étoile | Planètes terminées et niveaux de Nexus, versée directement | Améliorations du marchand des planètes |

## 6. Progression

### Machines
- Achetées sur l'île commune, puis **placées librement** sur une tuile posée de sa planète.
- Types : composteurs et recycleurs, ramasseurs de feuilles, poseurs de blocs. **Aucune machine ne plante** : le joueur plante lui-même ses graines.
- Le **composteur manuel** est offert dès le départ de chaque planète. Il suffit de s'en approcher pour y déposer les feuilles du sac, qui se transforment toutes seules.
- Les machines automatiques se passent les ressources seules : le ramasseur alimente les composteurs, les composteurs remplissent le stock de blocs, les poseurs s'en servent.
- Chacune s'améliore par niveaux.

### Arbres
- Les arbres sont la **seule source de pièces** : chacun en rapporte chaque seconde, et **plus un arbre est rare, plus il en rapporte**. Seuls les arbres de la **planète en cours** rapportent des pièces : ceux des planètes terminées n'en rapportent pas.
- **Chaque planète a ses propres arbres.** À partir de la planète Roche, leurs feuilles alimentent la machine de recyclage de son matériau.
- Chaque planète commence avec un **arbre basique**, toujours le même.
- Le joueur plante d'autres arbres avec des graines pour produire plus de feuilles, sur **n'importe quelle tuile posée et libre**, comme une machine.
- **Limite par planète** : **15 arbres** au départ (arbre basique compris), jusqu'à **40 au maximum**, uniquement grâce à l'arbre de compétences (aucun achat de place avec des pièces). Cette limite vaut pour chaque planète et n'est pas remise à zéro à la renaissance.
- Les arbres issus de graines sont **aléatoires** : **plus un arbre est rare, plus il produit de feuilles** (et de pièces).
- Les arbres ont les **mêmes raretés que les animaux** : commun, rare, épique, légendaire, **mythique** et **céleste**. L'arbre unique est à part.
- Chaque arbre a aussi un **niveau**, indépendant de sa rareté. Il monte **avec le temps**, et non avec de l'argent, **sans niveau maximal**, et **augmente les capacités de l'arbre** : feuilles, pièces et graines.
- Un arbre **grossit aux niveaux 10, 25, 50 et 100**, puis continue de grandir jusqu'à une **taille maximale**.
- Le niveau monte aussi quand le joueur est sur une autre planète, **sans limite de durée**, et quand il est déconnecté, pendant **4 heures au maximum**.
- Les graines ordinaires s'obtiennent de deux façons : le joueur les **achète avec des pièces**, ou une graine **tombe toute seule d'un arbre** : pour chaque arbre, **0,1 %** de chances à chaque feuille qui tombe.
- Il existe **quatre graines** de prix croissant (Simple, Dorée, Cristal, Stellaire), avec les **mêmes chances que les œufs** de même rang (tableau « Œufs et graines » ci-dessous).
- Un arbre peut faire tomber **n'importe laquelle des quatre graines** : **plus l'arbre est rare ou de haut niveau, plus les meilleures graines sont probables**.
- **Chaque planète a ses propres graines**, achetées ou tombées d'un arbre : elles ne se plantent **que sur elle**. Les graines non plantées restent dans l'inventaire.
- La **graine du vide** est une graine spéciale, achetable avec des **Robux**, **uniquement dans la boutique**. Elle donne de plus grandes chances d'obtenir les arbres rares et peut donner un **arbre unique**, impossible à obtenir avec une autre graine.
- **Aucune amélioration** ne modifie les chances de la graine du vide.
- Chances de la graine du vide : **légendaire 55 %, mythique 33 %, céleste 10 %, arbre unique 2 %**.
- La graine du vide se plante sur **n'importe quelle planète**. L'arbre obtenu, hors arbre unique, reste ensuite lié à celle-ci.
- L'**arbre unique** produit **deux fois plus qu'un arbre céleste** (feuilles, pièces, graines) et a une apparence à part. Un joueur **peut en posséder plusieurs** : ses chances ne changent jamais. Replanté ailleurs, il donne les **feuilles de la planète** où il se trouve.
- Pour les joueurs concernés par les règles sur l'aléatoire, la graine du vide est **retirée de la boutique**.
- Quand une planète est terminée, **ses arbres restent sur elle**, y compris ceux issus d'une graine du vide et l'arbre unique.
- Le joueur peut **toujours enlever un arbre** pour en planter un nouveau, sur la planète en cours comme sur une planète terminée.
- Un **arbre basique** supprimé est détruit, sans autre effet.
- Un joueur qui n'a plus aucun arbre à faire pousser sur sa planète en cours (ni planté, ni dans l'inventaire, ni sous forme de graine) reçoit **gratuitement un arbre basique**.
- Tout arbre **issu d'une graine**, arbre unique compris, n'est pas détruit quand on le supprime : il va dans l'**inventaire** et peut être replanté. Il **garde son niveau**, qui ne monte pas tant qu'il reste dans l'inventaire.
- Seul l'**arbre unique** peut être replanté sur une autre planète ; les autres arbres de l'inventaire ne se replantent que sur leur planète d'origine.
- Comme les graines achetées (avec des pièces ou des Robux) donnent un résultat au hasard, les **Règles Roblox sur l'aléatoire** (ci-dessous) s'appliquent aussi à elles.
- Pour les joueurs concernés par ces règles, l'achat de graines avec des pièces est remplacé par l'**achat direct d'une graine de la rareté choisie** ; plus elle est rare, plus elle est chère.

### Animaux (obtenus au hasard dans des œufs)
- **18 espèces** au départ : une par rôle et par rareté. D'autres pourront être ajoutées.
- Chaque espèce a un **rôle fixe** (ramasser, poser ou recycler ; **aucun animal planteur**) et une **rareté fixe**.
- La **rareté** (commun, rare, épique, légendaire, mythique, céleste) détermine la puissance.
- Le **tout premier œuf** donne toujours un ramasseur.
- **Fusion** par un bouton : 3 animaux identiques avec le même nombre d'étoiles en donnent un avec une étoile de plus, jusqu'à **3 étoiles**. La rareté ne change pas.
- **Garantie** : tous les **20 œufs d'un même type**, le joueur obtient au moins un animal **rare** (œuf Simple), **épique** (Doré), **légendaire** (Cristal) ou **mythique** (Stellaire).
- Un animal sort de l'œuf avec **0 étoile**.
- **3 animaux actifs** au maximum au départ. Ils travaillent **seuls sur la planète en cours**, en se promenant, sans ordres à leur donner.
- Les œufs s'achètent **uniquement avec des pièces**. On ne vend aucun bonus de chance.

### Œufs et graines
Quatre œufs de prix croissant, tous en vente **dès le départ** (seul le prix sert de barrière). Les quatre graines suivent les mêmes chances.

| Œuf / graine | Commun | Rare | Épique | Légendaire | Mythique | Céleste |
|---|---|---|---|---|---|---|
| 1. Simple | 70 % | 22 % | 7 % | 1 % | – | – |
| 2. Doré | 40 % | 40 % | 16 % | 3,5 % | 0,5 % | – |
| 3. Cristal | – | 50 % | 33 % | 14 % | 2,7 % | 0,3 % |
| 4. Stellaire | – | – | 55 % | 33 % | 10 % | 2 % |

La garantie des 20 achats concerne **les œufs seulement**.

| Prix en pièces | Simple | Doré | Cristal | Stellaire |
|---|---|---|---|---|
| Œuf | 150 | 1 500 | 12 000 | 90 000 |
| Graine | 120 | 1 200 | 10 000 | 75 000 |

### Règles Roblox sur l'aléatoire
Des pass et des boosts payants font gagner des pièces plus vite. Applique donc par prudence les [règles des objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) (relis la page avant de coder) :
- afficher toutes les issues possibles et leurs chances chiffrées (total 100 %) **avant** l'achat, y compris l'effet de la garantie ;
- vérifier `ArePaidRandomItemsRestricted` avec `PolicyService:GetPolicyInfoForPlayerAsync()` ; pour les joueurs concernés, remplacer les œufs par l'**achat direct d'un animal choisi** ; si la vérification échoue, considérer le joueur comme concerné ;
- me rappeler de déclarer ce point dans le questionnaire de maturité du contenu.

### Arbre de compétences
- Chaque niveau d'XP donne un point.
- Trois branches : **Récolte**, **Recyclage**, **Construction**.
- **Pas de réinitialisation** : un point dépensé l'est définitivement, et la renaissance conserve tout l'arbre.
- Chaque compétence est limitée au **niveau 5** au départ ; **chaque renaissance ajoute 5 niveaux** à ce maximum.
- **Places d'arbres** (branche Récolte) : chaque niveau ajoute une place, de 15 à 20 sans renaissance, puis jusqu'à **40** après quatre renaissances. Cette compétence s'arrête là.
- L'arbre part d'une racine : Mains vertes, Composteurs et Poseurs sont ouverts dès le départ ; **2 niveaux de Mains vertes** ouvrent Places d'arbres et Grand sac. Chaque niveau coûte **1 point**.

| Branche | Compétence | Effet par niveau |
|---|---|---|
| Récolte | Places d'arbres | +1 arbre, jusqu'à 40 |
| Récolte | Mains vertes | +4 % de pièces des arbres |
| Récolte | Grand sac | +5 % de capacité du sac |
| Recyclage | Composteurs rapides | +5 % de vitesse (machines et animaux) |
| Recyclage | Blocs en bonus | +2 % de chances d'obtenir un bloc de plus |
| Recyclage | Savoir | +4 % d'XP |
| Construction | Poseurs rapides | +5 % de vitesse (machines et animaux) |
| Construction | Longs bras | +4 % de portée de pose |
| Construction | Bottes | +2 % de vitesse de marche, **arrêt au niveau 15** |

- **Points gagnés** : un niveau d'XP coûte **au plus 300 XP**, soit environ 26 points sur la Terre puis environ 19 par planète.
- **Rythme** : si les compétences font passer la Terre sous 45 minutes, **ralentis un peu la production de base** plutôt que d'agrandir la Terre.

### Gains hors ligne
- Arbres (feuilles et pièces), machines et animaux continuent à produire à **50 %** pendant **4 heures** au maximum.
- Hors ligne, la construction **s'arrête à 99 %** : le joueur pose toujours les dernières tuiles lui-même.
- Hors ligne, **aucune graine ne tombe** des arbres.

## 7. Renaissance et planètes

### Renaissance
- Possible quand la planète est complétée à **100 %**.
- **Remis à zéro** pour la nouvelle planète : feuilles, blocs, pièces, machines.
- Les **arbres restent sur l'ancienne planète** ; la nouvelle planète commence avec un arbre basique.
- **Conservé** : XP et compétences, animaux, reliques, cristaux de renaissance, Poussière d'étoile et améliorations du marchand, arbres et graines rangés dans l'inventaire, achats Robux.
- L'amélioration du sac est **remise à zéro**, mais chaque renaissance augmente la capacité des sacs de **25 %**.

### Liste des planètes
| N° | Planète | Onglet du marchand |
|---|---|---|
| 1 | Terre (terre et herbe) | Terre |
| 2 | Roche | Roche |
| 3 | Désert | Désert |
| 4 | Océan et glace | Océan |
| 5 | Lave | Lave |
| 6+ | Planètes générées sans fin | Lointaines (Nexus : Nexus) |

- Chaque nouvelle planète apporte de nouveaux matériaux, chacun avec sa **propre machine de recyclage**.
- La planète **Roche** se construit uniquement avec des blocs de roche ; la machine offerte au départ y transforme les feuilles de ses arbres en blocs de roche.
- Les planètes s'enchaînent sans fin : à partir de la 6, elles sont **générées** (voir « Planètes générées »).
- La taille augmente jusqu'à **2 000 tuiles au maximum** (environ 160 studs de diamètre). Au-delà, la difficulté vient du coût des matériaux.

### Planètes 3 à 5
- **Taille** : celle de la Roche (1 944 tuiles, même rayon). Le cran au-dessus dépasserait 2 000 tuiles.
- **Durée visée**, en jouant activement : Désert environ **1 h**, Océan et glace **1 h 10**, Lave **1 h 20**.
- **Difficulté** : un bloc demande **plus de feuilles** à chaque nouvelle planète (valeur par planète dans `PlanetCatalog`). Les prix des machines, œufs et graines ne changent pas ; la Terre et la Roche non plus.
- **Style** : en pièces Roblox simples, sans nouveau son ni téléchargement. La rareté d'un arbre reste montrée par sa couleur, ses fruits et son panneau.

| | Désert | Océan et glace | Lave |
|---|---|---|---|
| Matériau | grès | glace | basalte |
| Arbres | cactus à deux bras, fleuris | sapins enneigés | arbres noirs calcinés à boules de braise |
| Sol (damier de deux teintes) | sable doré et orangé, falaises ocre | tuiles d'eau turquoise et de glace blanche mêlées | roche noire et gris sombre, falaises rouge foncé |
| Motifs plats | cailloux, rides de sable | écume, flocons | fissures orange qui brillent |
| Noyau | rouge orangé | bleu profond | jaune vif |
| Machine offerte | four en dôme de terre cuite | cuve givrée surmontée d'un cube de glace | forge : enclume et cheminée rougeoyante |
| Particules autour du joueur | grains de sable | flocons | braises |

### Planètes générées
- Planètes **6 et suivantes**, à la taille de la Roche ; toutes donnent de la **Poussière d'étoile**.
- **Le numéro décide de tout** (nom, apparence, atout) : la planète 8 est la même pour tous les joueurs.
- **Durée visée** : environ 1 h 25 pour la 6, puis 5 min de plus à chaque planète jusqu'à **2 h** (planète 13), ensuite stable. La difficulté vient du nombre de feuilles par bloc.
- **Atout** : un par planète, **+25 %**, parmi : pièces des arbres, recyclage, pose, graines tombées, Poussière d'étoile produite. Il vaut seulement sur elle (construction, puis graines en visite et Poussière).
- **Nom** : inventé, suivi du numéro (« Zorvia 6 »), le même en français et en anglais.
- **Couleurs** : féériques et vives (violet, rose, turquoise, vert menthe, or).
- **Formes** : chaque planète pioche à part ses arbres, ses motifs au sol, sa machine offerte et ses particules parmi les styles existants et un style **cosmique** (cristaux sur un tronc, petites étoiles plates, réacteur à anneau lumineux, poussière d'étoiles). La Terre et la Roche n'ayant ni motifs ni particules, ceux-ci se piochent parmi les autres.
- **Noms de la machine offerte** : « Recycleur cosmique », quelle que soit sa forme.
- **Atout affiché** : une carte au centre à l'arrivée, puis un rappel sous la barre de progression et sur la fiche de la planète à l'observatoire.

### Taille des planètes
- La taille d'une planète peut être modifiée pour tenir le rythme visé, y compris pour les parties déjà commencées.
- La planète garde alors le **même pourcentage de construction** : une planète terminée reste terminée.
- Les arbres et les machines restent posés, **sur la tuile la plus proche** de leur ancien emplacement.

### Observatoire (monde personnel)
- Une plateforme personnelle dans l'espace, accessible par un portail.
- On y voit **au loin dans le ciel** toutes ses planètes terminées et celle en cours, avec leur véritable apparence. Ce ne sont **pas des miniatures** : le joueur doit avoir l'impression d'observer de très grands astres de très loin.
- En sélectionnant une planète, on voit son nom et son bonus, avec un bouton **« Y aller »** pour les planètes terminées.
- **Six socles** au plus, un par relique, accueillent les **reliques** à bonus permanent.
- Les reliques tombent rarement du recyclage, et chaque planète terminée en garantit une. Elles ne s'achètent **jamais** avec des Robux.
- **Entrée** : un portail unique sur l'île commune, près du marchand des planètes : un grand anneau rond bleu nuit, voile étoilé, petite planète qui tourne au-dessus. Chacun arrive sur sa propre plateforme.
- **Plateforme** : un disque flottant bleu nuit et violet, bords lumineux, grand télescope cartoon, portail de retour vers l'île, et les socles des reliques (voir « Reliques »).
- **Ciel** : le ciel de nuit, quelques étoiles filantes et une poussière scintillante près de la plateforme. Ni nouveau son ni téléchargement.
- **Planètes** : en arc et dans l'ordre, avec leurs vraies tuiles et leurs arbres (rendu allégé). On touche une planète pour ouvrir sa fiche.
- **Pages de 5** : au-delà de cinq planètes, deux grosses flèches à l'écran changent de groupe, avec un repère (« Planètes 3 à 7 »). Les groupes se comptent depuis la plus récente ; on arrive sur les 5 dernières.
- **Fiche** : planète terminée : nom, Poussière d'étoile produite par heure, « Y aller ». Planète en cours : nom et pourcentage construit, sans bouton.
- Le portail d'une planète visitée **ramène à l'observatoire**.

### Reliques
- **Six reliques**, un bonus chacune, valable partout. Elles sont gardées à la renaissance.

| Relique | Bonus |
|---|---|
| Grande pièce | pièces des arbres |
| Feuille de cristal | feuilles des arbres |
| Engrenage doré | vitesse de recyclage (composteurs et animaux) |
| Truelle étoilée | vitesse de pose (poseurs et animaux) |
| Livre magique | XP |
| Goutte de planète | Poussière d'étoile |

- **Une seule de chaque** : +10 % au niveau 1, puis +5 % par doublon, jusqu'au **niveau 5** (+30 %). Une relique au niveau 5 ne tombe plus ; quand les six y sont, plus rien ne tombe.
- **Chute** : 1 chance sur 1 000 par bloc recyclé (composteurs et animaux), **en jeu seulement** (rien hors ligne). Les blocs offerts par « Blocs en bonus » ne comptent pas.
- **Garantie** : une relique quand une planète atteint **100 %**, tirée parmi celles que le joueur n'a pas encore ; s'il les a toutes, un doublon.
- **Anciennes parties** : à la connexion, une relique par planète déjà terminée, planète en cours à 100 % comprise.
- **Socles** : six au plus, à des places fixes qui ne changent pas avec les pages. Le socle 1 à 6 s'ouvre quand la planète du même numéro est terminée et quittée par renaissance. **Seules les reliques posées agissent.** On touche un socle sur sa plateforme et on change librement et gratuitement. Poser une relique déjà posée ailleurs la déplace. Un nouveau socle est vide.
- La fiche d'une planète terminée indique sa relique.
- **Style** : trésors cartoon en pièces Roblox simples, dont la forme dit le bonus. Socles : colonne bleu nuit, dessus violet, anneau lumineux ; vide, un halo pâle avec « ? ». En arc au bord de la plateforme, côté ciel. La relique flotte, tourne lentement et scintille ; **1 à 5 étoiles dorées** disent son niveau. À l'arrivée, une **carte au centre** avec la relique, son nom, son bonus et son niveau. Aucun nouveau son.

### Retour sur une planète terminée
- Elle garde son apparence et ses arbres. Pas de machines ni de construction, mais le joueur peut toujours y enlever des arbres et en planter.
- **Une seule ressource**, la **Poussière d'étoile**, commune à toutes les planètes (lot 2, chantier 8).
  Elle **dépend des arbres** : plus il y a d'arbres, et plus ils sont **rares et de haut niveau**, plus
  la planète en produit.
- Elle est **versée directement** au joueur, où qu'il soit : rien à ramasser, pas de sacs. Quand il est
  déconnecté, comme le reste : à **50 %** pendant **4 heures** au maximum.
- Les animaux restent tous au travail sur la planète en cours pendant une visite.
- Quand le joueur est sur place, les arbres peuvent **faire tomber des graines** de cette planète (mêmes chances qu'ailleurs). Ces graines **ne s'achètent pas**.
- La planète en cours **continue de produire** pendant ce temps.
- La Poussière d'étoile achète des améliorations permanentes chez un **marchand des planètes** sur l'île commune, rangées en onglets par planète.

### Marchand des planètes
- Sur l'île commune, à l'écart du marchand habituel : un stand violet et bleu nuit tenu par un petit astronaute, avec des planètes miniatures.
- Chaque amélioration a **10 niveaux** de **+5 %** (+50 % au maximum) ; chaque niveau coûte **1,5 fois** le précédent, à partir de **90** (environ 41 000 pour les quatre d'un onglet).
- Les améliorations d'un onglet ne sont vendues qu'une fois une planète de l'onglet terminée (Nexus : un niveau rempli).

| Amélioration (onglet Terre) | Effet par niveau | Portée |
|---|---|---|
| Terreau doré | +5 % de pièces des arbres | partout |
| Feuillage touffu | +5 % de feuilles des arbres | partout |
| Pluie de graines | +5 % de chances qu'une graine tombe (raretés inchangées) | partout |
| Terre fertile | +5 % de Poussière d'étoile produite | la Terre |

Chaque onglet suivant vend aussi **quatre améliorations**, aux mêmes niveaux et aux mêmes prix, dont une pour la production de ses planètes. Elles s'additionnent avec les compétences et entre elles.

| Onglet | Améliorations (effet par niveau) |
|---|---|
| Roche (l'atelier) | recyclage +5 %, pose +5 %, capacité du sac +5 %, production de la Roche +5 % |
| Désert (l'aventure) | XP +5 %, ramassage des ramasseurs et animaux +5 %, blocs en bonus +1 %, production du Désert +5 % |
| Océan (le repos) | production hors ligne +2 % (de 50 à 70 %), pousse des arbres +5 %, vitesse de marche +1 %, production de l'Océan +5 % |
| Lave (la puissance) | pièces des arbres +5 %, recyclage +5 %, pose +5 %, production de la Lave +5 % |

L'onglet **Lointaines** (planètes générées) vend quatre améliorations **sans niveau maximal**, à +2 % par niveau : pièces des arbres, feuilles des arbres, recyclage et production des planètes générées. Le premier niveau coûte 90, chaque suivant **20 % de plus**.

## 8. Multijoueur

- **8 joueurs** par serveur.
- Une **île commune** avec une gravité normale, entourée des planètes des joueurs, reliées par des portails.
- **Tous les achats d'améliorations** en pièces ou en ressources se font sur l'île commune.
- Une seule planète est affichée en détail par joueur : celle où il se trouve. Un visiteur voit celle-là. Les planètes observées de loin utilisent un rendu allégé.
- Les visiteurs autorisés peuvent aussi venir dans l'observatoire.
- Visites en **lecture seule** : un visiteur ne ramasse, ne pose et ne modifie rien, sauf les
  créatures, qu'il attrape pour son ami (voir « Créatures »).
- Le propriétaire choisit : **tout le monde** (par défaut), **amis** ou **personne**.
- **Aucun échange** d'animaux ou d'objets entre joueurs.

### Visites
- **Entrée** : par le portail du joueur sur l'île. Le portail de la planète ou de l'observatoire visité ramène sur l'île, devant lui.
- **Le visiteur suit le propriétaire** : à l'observatoire s'il s'y trouve, sinon sur la planète qu'il montre (la planète en cours quand il est sur l'île). Un observatoire ne se visite donc que lorsque son propriétaire y est.
- Le visiteur marche et saute. Ses menus personnels (animaux, compétences) restent utilisables et sa propre partie continue de produire.
- Dans un observatoire visité, il regarde les planètes et les reliques, sans « Y aller » ni changement de socle.
- **Réglage** : un bouton « Visites » à droite de l'écran, sur l'île seulement. Il est sauvegardé.
- **Accès retiré** pendant une visite : le visiteur est renvoyé tout de suite sur l'île, avec un message. Il l'est aussi quand le propriétaire quitte le jeu.
- **Portail interdit** : fermé et grisé.
- **Arrivée** : le propriétaire est prévenu par un message court (« Léa vient te voir »).

## 9. Boutique Robux

- **Une seule fenêtre**, ouverte par un bouton de l'interface.
- **Aucune fenêtre surgissante** et **aucun objet de vente sur la carte**.
- Pass permanents (Game Passes) : pièces ×2, ramassage automatique, 2 animaux actifs de plus, gains hors ligne pendant 12 heures.
- Boosts temporaires (produits développeur) : production ×2 pendant 30 minutes.
- **Graine du vide** (produit développeur) : graine spéciale vendue uniquement dans la boutique (section 6, « Arbres »).
- **Hors ligne 12 heures** : la durée vaut pour toute la production hors ligne **et la montée de niveau des arbres** hors connexion (4 heures sans le pass).
- **Ramassage automatique** : le joueur attire les feuilles et les graines dans un rayon environ **trois fois plus grand** ; le sac garde sa limite.
- **Boost ×2** : double les feuilles, les pièces, la vitesse des machines et des animaux et la Poussière d'étoile. Il **ne change ni les niveaux ni les chances** (plus de feuilles fait tout de même tomber plus de graines). Son temps ne s'écoule qu'en jeu, et chaque achat l'ajoute au temps restant.
- Le pass « pièces ×2 » et le boost **se multiplient** (pièces ×4).
- **Pluie dorée** (produit développeur, ajouté au chantier 7 de la sortie) : pendant **3 minutes**,
  sur **toutes les îles du serveur**, chaque créature qui apparaît est dorée, et **1 sur 10** est
  arc-en-ciel. Un message dit à tout le serveur qui l'a offerte. Un nouvel achat ajoute 3 minutes.
  Comme la part arc-en-ciel reste tirée au hasard, elle est traitée comme la graine du vide (règles
  sur l'aléatoire).
- **Grosses créatures** (pass, ajouté au chantier 7) : sur l'île du joueur qui l'a, la taille de
  chaque créature est tirée **deux fois** et la plus grosse est gardée (×2 environ 1 fois sur 50
  au lieu de 100, ×3 1 sur 4 000 au lieu de 8 000). Ces créatures **comptent** dans les records
  de la semaine.
- Prix prévus en Robux : pièces ×2 **199**, 2 animaux de plus **149**, grosses créatures **149**, ramassage automatique **99**, hors ligne 12 heures **99**, pluie dorée **99**, boost **49**, graine du vide **79**. La boutique affiche les prix réglés sur Roblox.
- Le jeu doit être **entièrement finissable sans payer**.
- Je crée les pass et les produits sur le tableau de bord Roblox ; mets leurs identifiants dans un fichier de configuration.
- Chaque achat doit être traité une seule fois et survivre à une déconnexion.

## 10. Phases

Chaque phase est terminée quand son critère est vérifié et que je l'ai validée.

| Phase | Contenu | Critère de réussite |
|---|---|---|
| **0** | Prototype de gravité et de caméra sur une petite sphère, avec quelques tuiles, le blocage au bord et un saut | Marcher, sauter et faire un tour complet est agréable sur mon téléphone et sur PC |
| **1** | Boucle de base, planète Terre, île commune avec le marchand (machines et sac), sauvegarde, renaissance vers la planète Roche, serveur à 8 planètes | Un nouveau joueur termine la Terre en 45 à 60 minutes, renaît, quitte, revient et retrouve sa progression |
| **2** | Animaux et œufs, arbres à planter (15 par planète), gains hors ligne | Chances affichées, joueur restreint géré, fusion et garantie vérifiées, Terre toujours en 45 à 60 minutes, anciennes sauvegardes conservées, jeu fluide avec 40 arbres par planète |
| **3** | Arbre de compétences | Les trois branches ont un effet visible, et chaque renaissance relève les niveaux maximum |
| **4** | Observatoire, reliques, retour sur les planètes, marchand des planètes, planètes 3 à 5 et générateur | Les planètes terminées sont visibles de loin, visitables et productives |
| **5** | Visites entre joueurs et réglages d'accès | Test à plusieurs : les trois réglages fonctionnent et un visiteur ne peut rien modifier |
| **6** | Boutique Robux | Achats testés en mode test, aucun pop-up |
| **7** | Refonte (section 13), en six étapes testées une par une | Un nouveau joueur termine la Terre en 10 à 15 minutes ; chaque planète paraît plus rapide que la précédente ; un rebirth se fait et la planète 1 se refait nettement plus vite |
| **8** | Jouer ensemble et première minute (section 14), en cinq étapes testées une par une | Un nouveau joueur attrape une créature dorée dans sa première minute ; une pluie de comètes réunit les joueurs d'un serveur de test sur l'île ; le bonus d'amis s'affiche et s'applique ; le panneau et la liste des joueurs montrent les bons scores ; les étapes des premières minutes partent vers Roblox ; la Terre reste à 10-15 minutes |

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
- **Aucune donnée de joueur n'est jamais perdue** : tout ce que le joueur possède ou a posé est sauvegardé, et chaque mise à jour migre les anciennes sauvegardes sans les effacer.
- Performances mobiles : jusqu'à 8 planètes de 2 000 tuiles, avec **40 arbres chacune**. Optimise l'affichage (arbres, feuilles, animaux), mesure sur téléphone et vise au moins 30 images par seconde sur un appareil modeste.
- Interface lisible sur petit écran, avec de gros boutons.
- Un tutoriel court, sans texte long, guide la première boucle.
- Un `README.md` explique comment lancer, synchroniser et tester le projet.

## 12. À confirmer avec moi avant la phase concernée

Les questions sur la phase 6 sont tranchées dans les sections 6 et 9. Phase 7 : le nom de la planète 11,
les créatures des planètes 6 à 11, les prix de l'autel et les valeurs chiffrées sont laissés à ton choix
(à dire dans le compte rendu de l'étape).
Phase 8 : les durées de fuite, le nombre de comètes par joueur et la place du panneau sur l'île
sont laissés à ton choix (à dire dans le compte rendu de l'étape).

## 13. Phase 7 : un jeu plus rapide et plus gratifiant

**But** : plus on avance, plus les planètes se remplissent vite. Le joueur doit sentir sa puissance grandir.

### Vocabulaire
- **Décollage** : passer à la planète suivante quand la planète en cours est à 100 % (c'était la
  « renaissance » de la section 7).
- **Rebirth** : revenir à la planète 1 après avoir rempli la planète 11 au niveau demandé.

### Rythme
- Planète 1 : **10 à 15 minutes** de jeu actif (au lieu de 45 à 60).
- Chaque planète est plus grande que la précédente, mais les bonus du joueur grandissent vite : chaque
  planète **se remplit plus vite** que la précédente (plus de tuiles par minute) et dure **10 à 20
  minutes**.
- Après un rebirth, les planètes 1 à 10 se refont **nettement plus vite** que la fois d'avant.
- **Feuilles par bloc** presque fixes d'une planète à l'autre (plus de 3 à 15) : la difficulté vient de la
  taille et des prix.
- Toutes les valeurs dans les fichiers de configuration, réglées sur des parties simulées puis en jouant.

### Planètes 1 à 10
- **Dix planètes fixes** : Terre, Roche, Désert, Océan et glace, Lave, puis cinq planètes générées (6 à 10)
  qui gardent leur nom et leur apparence ; chacune a un atout différent. Il n'y a plus de planètes
  générées sans fin.
- **Taille croissante**, par exemple de 486 tuiles (planète 1) à 1 944 (planète 10), un cran de plus à
  chaque planète. Les planètes 6 à 10 donnent de la Poussière d'étoile.
- **Décollage** : ne remet à zéro que les feuilles et les blocs. Les pièces, le composteur et ses niveaux
  et l'amélioration du sac **suivent le joueur**. Les arbres restent sur l'ancienne planète, comme avant.
- Chaque planète atteignant 100 % garantit une relique, rebirths compris.

### Planète 11 : la planète à niveaux
- Après la planète 10, le décollage mène à la **planète 11, « Nexus »**, la dernière. Elle commence au
  **niveau 1** ; ses créatures sont des **comètes**. Le bouton de décollage y devient « Niveau suivant ».
- Quand elle atteint 100 %, son **niveau monte de 1** : elle **grandit** et repart presque vide (seules
  restent la zone de départ et les cases sous les arbres et les machines, déplacés sur la tuile la plus
  proche).
- Elle grandit à chaque niveau jusqu'à une **taille maximale mesurée sur téléphone** (cible : environ
  3 000 tuiles). Ensuite, chaque niveau coûte plus de feuilles par bloc.
- **Ses blocs deviennent de plus en plus beaux** avec le niveau : couleurs plus riches, puis motifs,
  reflets, lueur et petites particules aux paliers hauts.
- Chaque niveau rempli rapporte de la **Poussière d'étoile**, d'autant plus que le niveau est haut.
- L'onglet Nexus du marchand des planètes vend des améliorations **sans niveau maximal** (+2 % par
  niveau, chaque niveau 20 % plus cher) : vitesse de recyclage, feuilles des arbres, capacité du sac,
  pièces des créatures. Elles sont gardées au rebirth.

### Rebirth
- **Condition** : rebirth 1 = remplir le niveau 1 de la planète 11 ; rebirth n (n ≥ 2) = remplir le niveau
  **5 × (n − 1)** (1, 5, 10, 15…).
- Le joueur choisit quand le faire : il peut continuer à monter de niveau avant.
- **Remis à zéro** : planètes 1 à 10 (vides, à reconstruire), niveau de la planète 11, pièces, feuilles,
  blocs, composteurs, amélioration du sac. Les arbres posés issus de graines vont dans l'inventaire avec
  leur niveau ; les arbres basiques disparaissent.
- **Gardé** : animaux, compétences et XP, reliques et socles ouverts, graines et arbres de l'inventaire,
  Poussière d'étoile et améliorations du marchand, achats Robux.
- **Rapporte** :
  - un **bonus permanent** : +50 % de vitesse (feuilles, recyclage, animaux) et +50 % de pièces par
    rebirth ;
  - des **points de rebirth** : un par niveau de la planète 11 rempli au moment du rebirth.
- Les **cristaux** restent le bonus de chaque décollage, pour une partie : ils repartent à zéro au
  rebirth. Le décollage continue d'ajouter **5 niveaux** au maximum des compétences et **+25 %** au sac,
  sans remise à zéro (choix de la phase 7 : sinon la première partie ralentirait trop).
- Une planète vidée par le rebirth ne produit plus de Poussière d'étoile avant d'être terminée à
  nouveau. Les socles des reliques restent ouverts, et chaque planète
  refaite redonne sa relique garantie.

### Autel du rebirth (île commune)
- Une structure sur l'île, en face du marchand des planètes, où l'on dépense les points de rebirth :
  - **+1 place d'animal actif** (5 niveaux ; 2, 4, 6, 8, 10 points) ;
  - **+2 places d'arbres** par planète (10 niveaux ; 1 à 10 points), en plus de la compétence « Places
    d'arbres », sans jamais dépasser 40 ;
  - **+10 % de vitesse** de remplissage, sans fin (1, 2, 3… points) ;
  - plus tard : débloquer une machine, ouvrir les œufs par 3, ouverture automatique.
- Prix et maximums dans un fichier de configuration.

### Créatures et pièces
- Les **pièces viennent seulement des créatures**. Les arbres donnent les feuilles, les graines et la
  Poussière d'étoile, plus de pièces.
- **Une créature par planète** : papillons (Terre), lucioles (Roche), scarabées (Désert), petits poissons
  volants (Océan et glace), salamandres (Lave), lucioles cosmiques (planètes générées) ; planète 11 à
  proposer.
- 8 à 15 à la fois sur les cases posées ; elles se promènent et réapparaissent peu à peu.
- **Attraper** : passer tout près ou appuyer dessus à courte portée. Petit effet et « +15 » qui s'envole.
- **Variantes rares** : dorée (×10, environ 1 sur 50) et arc-en-ciel (×50, environ 1 sur 500), avec des
  étincelles. Elles ne s'achètent jamais.
- La valeur grandit avec le numéro de la planète et le niveau de la planète 11.
- Les **animaux ramasseurs** attrapent aussi les créatures proches : c'est le revenu sans bouger et hors
  ligne (50 %, 4 heures comme le reste).
- Le serveur décide des apparitions et vérifie chaque capture (distance, fréquence). Un visiteur
  attrape **pour son ami** : les pièces vont à l'ami, et le visiteur reçoit la moitié de ce que la
  créature lui vaudrait chez lui. Ni combo ni record pour personne ; la dorée du début reste au
  propriétaire.
- Tout ce qui parlait de « pièces des arbres » vaut pour les **pièces des créatures** : Mains vertes,
  Grande pièce, Terreau doré, Obsidienne, Poussière d'étoile, atout des planètes générées, pass pièces ×2.

### Machines
- **Une seule machine : le composteur.** Le Ramasseur, le Poseur de blocs et le Recycleur auto sont
  supprimés (les animaux font ce travail). D'autres machines pourront revenir plus tard.
- Il est offert sur la planète 1, puis suit le joueur au décollage. Il se pose **juste après l'achat**.
- Il transforme vite : son débit de départ suffit à finir la planète 1 en 10 à 15 minutes ; ses niveaux
  l'accélèrent nettement.
- Un **panneau au-dessus** montre ce qu'il fait : « 🍂 12/s → 🧱 4/s » et son stock. Dans la boutique, une
  phrase simple avec le même schéma.
- Les compétences et reliques « pose » et « recyclage » agissent sur le composteur et les animaux.

### Planter et placer
- Une **barre de graines** en bas de l'écran. On touche une graine : les cases valides s'allument. On
  touche une case : c'est planté, sans confirmation, et on reste en mode plantation pour enchaîner.
- Un bouton **« Planter tout »** pose toutes les graines de la planète sur les meilleures cases libres.
- **Espacement** : au moins une case libre (les 8 voisines) entre deux arbres, et entre un arbre et une
  machine. Les arbres déjà trop proches restent où ils sont.
- Le composteur se place de la même façon.

### Animaux
- Bouton **« Équiper les meilleurs »**, et **équipement automatique** quand un œuf donne mieux que les
  animaux en place.
- Bouton **« Tout fusionner »**. Un **chiffre de puissance** sur chaque animal.

### Œufs et graines sur l'île
- **Huit structures en arc** : quatre œufs (un gros œuf qui flotte et tourne sur un socle de sa couleur) et
  quatre graines (une serre ou un pot géant). L'onglet des œufs et des graines quitte la fenêtre d'achat.
- Au-dessus de chacune : nom, prix, chances de chaque rareté et, pour les œufs, la garantie (« Rare
  garanti dans 7 œufs »).
- On s'approche, puis **« Ouvrir »** (touche E ou appui). Ouverture spectaculaire : l'œuf tremble, se
  fissure, éclair de la couleur de la rareté (plus c'est rare, plus c'est fort). La graine germe et montre
  l'arbre.
- Les graines vendues sont celles de la **planète en cours** ; le panneau le dit.
- Joueurs concernés par les règles sur l'aléatoire : les structures proposent l'achat direct (animal
  choisi, graine de la rareté choisie).
- **Cinquième structure** violette à anneau pour la **graine du vide** : elle ouvre l'achat Robux quand le
  joueur appuie sur « Acheter » (exception voulue à « aucun objet de vente sur la carte » de la section
  9 ; jamais de fenêtre surgissante). Cachée pour les joueurs concernés.

### Améliorations et panneaux (sans marchand)
- **Plus de marchand ni de stand à qui parler.** Le marchand de l'île est retiré.
- **Panneau des améliorations** : sur chaque planète, un panneau posé au sol près du portail (sur une
  case réservée de la zone de départ), tourné vers l'arrivée. On y touche directement : composteur, sac, et trois améliorations des créatures payées en pièces (dix
  niveaux chacune, reprises à zéro au rebirth) : **plus de créatures** (+1 à la fois), **apparition
  rapide** (délai ×0,85 par niveau), **créatures rares** (+20 % de chances par niveau).
- **Lobby** : le marchand des planètes et l'autel du rebirth sont deux **grands panneaux** dont on
  touche les boutons directement (un onglet par ressource pour le marchand des planètes).

### Confort
- **Aimant à feuilles** : les feuilles volent vers le joueur dans un rayon plus grand qu'avant ; le pass
  « ramassage automatique » le triple toujours.
- **Sac** plus grand dès le départ (environ 50 feuilles).
- **Jalons** à 25, 50 et 75 % de chaque planète : un petit cadeau. **Confettis** à 100 %.
- Un compteur **blocs par seconde** bien visible.
- Moins de fenêtres : barre de graines, structures sur l'île et boutons automatiques remplacent des pages.

### Sauvegardes
- Le jeu n'est pas publié : les sauvegardes de test se convertissent simplement. Un joueur au-delà de la
  planète 10 passe sur la planète 11 au niveau (numéro − 10). Les machines supprimées sont remboursées.
- La règle « aucune donnée perdue » (section 11) s'applique de nouveau dès la publication.

### Étapes de la phase 7
1. Rythme, dix planètes et leurs tailles, composteur seul, décollage, aimant et sac.
2. Plantation (barre, « Planter tout », espacement) et animaux (boutons automatiques).
3. Créatures et pièces.
4. Planète 11 à niveaux et Éclats de noyau.
5. Rebirth et autel.
6. Structures des œufs et des graines sur l'île ; réglage final du rythme.

## 14. Phase 8 : jouer ensemble et vibrer dès la première minute

**But** : tirer parti des conseils réunis dans `docs/conseils-youtube.md`. Donner envie de jouer avec ses
amis, ajouter des moments d'excitation partagés et soigner les premières minutes, sans ralentir le jeu.
Valeurs dans les fichiers de configuration ; celles marquées « choix de Claude » peuvent être réglées.

### Premières minutes
- **Première créature dorée garantie** dans la **première minute** de la toute première partie : elle
  apparaît près du joueur sur la Terre, et le tutoriel la montre. Elle s'enfuit plus lentement que les
  autres (15 s, choix de Claude).
- **Premier œuf ouvert : au moins Rare**, une seule fois par joueur. Les joueurs concernés par les règles
  sur l'aléatoire (section 6) ne sont pas concernés : ils choisissent déjà leur animal.
- Les deux garanties sont gardées dans la sauvegarde : elles ne reviennent ni au décollage ni au rebirth.

### Créatures rares qui s'enfuient
- Une créature **dorée** s'enfuit **8 secondes** après son apparition, une **arc-en-ciel** après
  **12 secondes** (choix de Claude). Les créatures normales ne bougent pas.
- Avant de partir, elle **prévient** : elle tremble et ses étincelles s'accélèrent pendant les 3 dernières
  secondes. Puis elle s'envole dans un petit nuage.
- Les animaux ramasseurs peuvent toujours les attraper. Les gains hors ligne ne changent pas.
- Vérifier avec le joueur automatique que le rythme de la Terre reste de 10 à 15 minutes.

### Pluie de comètes (événement du serveur)
- Toutes les **5 à 10 minutes** (au hasard), une **pluie de comètes** tombe sur l'**île commune** pendant
  **30 secondes**.
- **30 secondes avant**, tous les joueurs du serveur voient une annonce avec un compte à rebours et un
  bouton **« Aller sur l'île »** qui les y emmène (y compris depuis l'observatoire ou une visite).
- Les comètes deviennent des **créatures rares** (surtout dorées, quelques arc-en-ciel) qui se posent sur
  l'île. **Chaque joueur a les siennes** : il ne voit et n'attrape que ses créatures, personne ne peut lui
  en prendre. Tout le monde est pourtant ensemble sur l'île.
- Environ **10 créatures par joueur** pendant la pluie (choix de Claude) ; leur valeur suit celle des
  créatures de sa planète en cours (ou du niveau du Nexus). Elles disparaissent à la fin de la pluie.
- Les animaux ramasseurs ne vont pas sur l'île : seuls les joueurs présents attrapent les comètes.
- Le serveur décide des apparitions et vérifie chaque capture, comme pour les créatures des planètes.
  Un visiteur ne perd rien : la pluie est sur l'île, pas sur une planète.

### Bonus d'amis
- **+10 % par ami Roblox présent sur le même serveur**, jusqu'à **3 amis (+30 %)**.
- Il s'applique comme le bonus du rebirth : **vitesse** (feuilles, recyclage, animaux) et **pièces**. Il ne
  compte pas hors ligne.
- Une icône **« 👥 +20 % »** dans l'interface ; en la touchant, on voit le nom des amis présents. Un petit
  message quand un ami arrive ou part.
- Le serveur vérifie l'amitié (module `Friends`) à l'arrivée de chaque joueur et garde le résultat.

### Classements
- **Liste des joueurs** de Roblox (en haut à droite) : pour les joueurs du serveur, colonnes **Rebirths**
  puis **Planète** (nom de la planète en cours, ou « Nexus 5 » sur la planète 11). Tri par rebirths.
- **Grand panneau sur l'île**, bien visible depuis l'arrivée : le **top 10 de tous les joueurs du jeu**, en
  deux colonnes : **Rebirths** et **plus haut niveau du Nexus**. Avatar, nom et score.
- Les scores sont envoyés au rebirth, à chaque niveau du Nexus et à la sortie du jeu ; le panneau se met à
  jour toutes les quelques minutes (limites de Roblox).

### Mesure des premières minutes
- Envoyer à Roblox (statistiques du Creator Dashboard) les **étapes de la première partie** : arrivée,
  première feuille, premier bloc posé, première créature, premier œuf, 10 %, 25 %, 50 % et 100 % de la
  Terre, premier décollage ; et le temps passé à 30 s, 1 min et 5 min.
- Quelques événements utiles en plus : participation à une pluie de comètes, bonus d'amis actif.
- Les chiffres ne seront visibles qu'une fois le jeu publié ; dans Studio, vérifier que les envois partent.

### Sauvegardes
- Nouveaux champs (garanties de départ, plus haut niveau du Nexus si absent) : **sauvegarde v7**, avec
  conversion des sauvegardes v6.

### Étapes de la phase 8
1. Premières minutes (créature dorée, premier œuf) et créatures rares qui s'enfuient.
2. Pluie de comètes.
3. Bonus d'amis.
4. Classements (liste des joueurs et panneau de l'île).
5. Mesure des premières minutes.
