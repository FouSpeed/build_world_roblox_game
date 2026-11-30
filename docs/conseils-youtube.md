# Conseils YouTube : faire un jeu Roblox (avec Claude ou non)

Récapitulatif de **20 vidéos** lues le 30/11/2026 (sous-titres anglais automatiques, donc quelques
erreurs possibles). Neuf parlent de Claude ou de l'IA, sept viennent de Tizzy RBLX, quatre donnent
des conseils généraux.

À garder en tête :

- Les chiffres de revenus et de joueurs sont **annoncés par les auteurs** et invérifiables.
- Plusieurs vidéos sont sponsorisées par **ForgeGUI** (outil payant d'interface, modèles 3D et sons).
  D'autres créateurs le déconseillent. Ne pas le prendre comme une recommandation neutre.
- Certaines règles de Roblox citées (jeux neufs en 16+, seuil de 100 ou 250 joueurs, 5 badges
  gratuits par jour, mode bêta) sont **à vérifier** sur la documentation officielle avant d'agir.

---

## 1. Les leçons qui reviennent le plus

1. **Ne pas copier un jeu, le transformer.** Garder la *fonction* d'un jeu qui marche (sa boucle),
   changer le style, le thème, le public. Tizzy : changer au moins 20 % d'un jeu de référence,
   environ 40 % pour viser très haut. AlvinBlox : rester familier, innover sur 10 à 20 %.
2. **Une boucle de jeu claire d'abord** : action, récompense, on recommence. Tout le reste
   (raretés, améliorations, rebirth) se greffe dessus.
3. **Commencer petit, une fonctionnalité à la fois, tester après chacune.** Toutes les vidéos sur
   Claude disent la même chose : un seul prompt « fais-moi un jeu » donne un résultat générique.
4. **Jouer soi-même et à plusieurs avant de publier.** Les bugs viennent surtout du multijoueur,
   des changements d'état pendant une action, et de la taille des serveurs.
5. **Les 5 premières minutes décident de tout** : expliquer le *pourquoi* avant le *comment*, une
   mécanique à la fois, une récompense rare garantie tôt, peu d'interface au début.
6. **Le mobile d'abord** : jusqu'à 80 % des joueurs selon Tizzy. Un jeu trop chargé en boutons
   (viser, réparer, construire…) les fait partir.
7. **Le social** : un jeu meilleur à plusieurs (échanges, coopération, entraide) est mieux
   recommandé par Roblox et se partage entre amis.
8. **Titre et miniature originaux et compréhensibles en une seconde.** Le titre dit ce qu'on fait
   dans le jeu ; la miniature ne montre que ce qui existe vraiment dans le jeu.
9. **La pub ne sauve pas un mauvais jeu.** Elle sert à obtenir des statistiques ; on corrige la
   plus faible (rétention J1, J7, durée de session), puis on relance.
10. **Monétiser le confort et le temps, pas la victoire.** Préférer des produits rachetables
    (consommables) qui règlent une vraie frustration, placés là où passent les joueurs.
11. **Après la sortie, mettre à jour régulièrement**, chaque mise à jour visant une statistique
    précise ; corriger les bugs tout de suite.
12. **Claude n'est pas créatif** : c'est à soi de décider de la direction, des références
    visuelles et des règles. Claude exécute, propose, vérifie.

---

## 2. Travailler avec Claude (ou une autre IA)

**Installation**

- Claude Code dans l'application de bureau (pas le site web), relié à Roblox Studio par le
  **serveur MCP de Studio** (Studio > assistant IA > paramètres > activer le serveur MCP, puis
  coller le bloc de configuration dans Claude). Studio doit rester ouvert.
- Synchroniser le code avec **Rojo** (plus stable) ou **ScriptSync** (bêta de Studio, plus simple).
  Avec ScriptSync, surveiller le point rouge qui signale une synchronisation arrêtée.
- Activer l'**accès aux API de services** dans les réglages du jeu, sinon pas de sauvegarde.
- La version gratuite de Claude s'épuise vite ; plusieurs auteurs utilisent un abonnement payant.

**Méthode**

- Préparer un **dossier de références** (captures, vidéos de jeux qui marchent) avant de demander.
- Écrire un **cahier des charges** détaillé (certains le font rédiger par une autre IA), puis
  découper en **phases** : environnement, mécanique principale, progression, interface, effets.
- Décrire précisément le comportement attendu (« le bonus dure 10 secondes ») et, pour un bug,
  le **symptôme exact** avec le message d'erreur complet, jamais « corrige le jeu ».
- Numéroter les demandes d'un même message ; demander un **plan** avant le code ; demander à
  Claude de **poser des questions** plutôt que de supposer.
- Garder une **mémoire** courte (fichiers Markdown, « skills ») pour que Claude réutilise les
  méthodes qui marchent d'une session à l'autre.
- Créer un **panneau d'administration** pour tester chaque objet ou boss sans jouer des heures.
- Faire **simuler l'économie** par l'IA (durée pour finir le jeu, gains), puis vérifier en jouant.
- **Mesurer avant de corriger** un ralentissement : il peut venir de Studio et pas du jeu.
- Un correctif en casse souvent un autre : lire chaque réponse et retester.
- Ce que l'IA fait mal : les modèles 3D détaillés, les miniatures, les sons (préférer la
  bibliothèque de Roblox), les finitions visuelles (escaliers, visages, animations).
- Pour l'interface : la placer dans StarterGui pour la retoucher dans Studio, et joindre une
  capture du style voulu.

---

## 3. Concevoir le jeu

- **Décomposer les jeux à succès d'un genre** : fantaisie (le verbe principal), mécanique unique,
  boucle, part de hasard, level design, tension, progression. Innover là où l'impact est le plus
  fort : la fantaisie et la mécanique unique.
- **Tension puis soulagement** : un danger (vague, prédateur, autre joueur), puis un retour en
  sécurité. Un jeu sans tension lasse.
- **Hasard visible** : soit le tirage se voit avant (bloc chanceux), soit les objets rares
  apparaissent dans le monde. Un réassort toutes les 5 minutes crée de l'urgence.
- **Psychologie du joueur** : progression à chaque action, objets rares à montrer, série de
  connexions, gains hors ligne pour faire revenir, collection (index) à compléter.
- **Viser un type de joueur précis.** Un jeu qui empile FPS, construction et météo ne plaît à
  personne (échec de « Boats Go Boom » : 6 mois, environ 20 000 $).
- **Rejouabilité** : défis quotidiens, classements, événements aléatoires. Un jeu terminé en
  10 minutes ne garde personne ; StackdAI visait environ 18 h de contenu.
- Vérifier qu'un inconnu comprend **comment gagner** sans explication.

---

## 4. Faire venir les joueurs

- **Choisir son marché** : une niche saturée de clones meurt ; viser un thème demandé mais mal
  fait, et le faire nettement mieux. Les jeux qui survivent sont ceux qui se distinguent.
- **Miniature** : couleurs vives, personnages, peu de texte. Tap en génère une centaine, en garde
  une dizaine et les teste en pub. Taux de clic : 1 à 2 % moyen, 3 à 5 % bon (selon Tap).
- **Ajouter une vidéo de gameplay** sur la page du jeu.
- **L'algorithme de Roblox** (Tizzy, d'après la documentation officielle) : il compare le jeu à
  des jeux aux joueurs semblables, sur une fenêtre de 7 jours ; il regarde temps de jeu,
  rétention J1 et J7, conversion en payeurs, et le jeu à plusieurs entre amis.
- **Pubs Roblox** : trafic « froid » (le moins cher, pas le meilleur), donc des statistiques
  faibles au départ sont normales. Elles ne font pas entrer seules dans les recommandations.
- **Moins cher que la pub** : une communauté (Discord, groupe) avant la sortie, de petits
  créateurs TikTok ou Shorts, des moments « à filmer » dans le jeu.
- Se fixer de petits objectifs : 10, puis 50, puis 100 joueurs.

---

## 5. Gagner des Robux

- Partir des **données** : trier les produits par ventes et décliner le meilleur (vitesse +10,
  +30, +100…).
- **Consommables plutôt que pass** quand c'est possible : on peut les racheter (Tizzy a transformé
  un « gains hors ligne ×2 » en consommable à 19 Robux).
- Vendre la solution à une **frustration** : attente, effort, perte, peur de rater quelque chose.
- Plusieurs chemins vers la boutique : bouton « + » à côté de l'argent, boutique proposée après
  quelques achats ratés faute d'argent (sans harceler : 3 à 5 fois par session au plus).
- Placer les produits **là où passent les joueurs**.
- Vérifier qu'un produit ne fait pas baisser la rétention ou la durée de session, et qu'un prix
  trop bas ne casse pas l'économie.
- Pas de pay-to-win ; confort, boosts temporaires et cosmétiques.

---

## 6. Faire vivre le jeu après la sortie

- Séparer les **correctifs** (bugs, triche, équilibrage : tout de suite) des **mises à jour de
  contenu** (chaque semaine, puis toutes les deux semaines).
- Chaque mise à jour vise **une statistique** (rétention, durée de session, jours de jeu).
- Croiser trois sources : avis des joueurs (Discord, retours du Creator Dashboard), statistiques,
  concurrents. Les joueurs ne sont pas des game designers : ne pas tout appliquer.
- Un noyau de 8 à 10 testeurs avant chaque sortie ; regarder de jeunes joueurs jouer.
- Rythme de Tizzy : planifier le samedi, développer du lundi au mercredi, tester le vendredi,
  sortir le samedi.

---

## 7. Ce que ça suggère pour Build a Planet

Pistes de réflexion, à décider ensemble (rien n'est lancé) :

- **Téléphone** : le Nexus à 2 904 tuiles n'a jamais été mesuré sur téléphone ; c'est là que
  seraient la majorité des joueurs.
- **Plusieurs joueurs** : jamais plus de 2 joueurs testés ; tester un serveur plein avant de
  publier.
- **Les 5 premières minutes** : vérifier qu'un inconnu comprend le but sans explication.
- **Social** : les visites existent ; un peu d'entraide ou d'échange pourrait aider la
  recommandation.
- **Boutique** : se demander si certains des 4 pass prévus seraient mieux en consommables.
- **Miniature, titre et vidéo** : à préparer avant la sortie, en ne montrant que le vrai jeu.
- **Sortie** : vérifier les règles actuelles de Roblox (classement d'âge, seuils, mode bêta),
  puis une petite campagne de pub pour mesurer la rétention avant d'en faire plus.

---

## 8. Fiches par vidéo

### Claude et IA

**Tap : How My 100 Player AI Roblox Game Made 2,000,000 Robux** :
[lien](https://www.youtube.com/watch?v=KoGT6LokHBE)
Témoignage, assez de remplissage. Choisir une niche non saturée ; viser les 13 ans et plus, qui
dépensent le plus ; tester une dizaine de miniatures en pub ; ajouter une vidéo à la page ; pass
qui semblent indispensables (auto-jeu, bonus) ; améliorer un système existant plutôt que le
recopier ; notes Obsidian pour que Claude réutilise ses méthodes.

**30dev : Stop Making AI SLOP in Roblox (Claude Code Tutorial)** :
[lien](https://www.youtube.com/watch?v=erYImfnGv-0)
Le plus utile sur la méthode. Application de bureau, mémoire, skills, MCP de Studio, Blender MCP ;
formes simples d'abord, textures ensuite ; références visuelles précises ; demander à Claude de
poser des questions ; lire chaque réponse ; garder la direction créative pour soi.

**NotBeastXD : I Built a Viral Roblox Game in 7 Days using FREE Claude** :
[lien](https://www.youtube.com/watch?v=TJUfgCFLqns)
Défi avec la version gratuite : premier jet rapide, mais limite d'usage vite atteinte. Les modèles
3D et les miniatures restent à faire soi-même ou avec un autre outil ; envoyer les erreurs
complètes à Claude.

**Yxii : How to Make Your First Viral Roblox Game with Claude AI** :
[lien](https://www.youtube.com/watch?v=NLwA5sjn93Y)
Jeu « +1 » d'épées en deux prompts, avec dossier de références et plan. Panneau d'administration
pour tester, tableau récapitulatif des objets, accès aux API activé. Très orienté ForgeGUI.

**Easy AI Coding : How to Make a Roblox Game With Claude AI Step by Step** :
[lien](https://www.youtube.com/watch?v=QoP6S0bOoaI)
Le plus clair pour débuter : un système, on le teste, puis le suivant ; décrire le symptôme exact
d'un bug ; ne jamais montrer une clé API ; passer le jeu en public après publication.

**tef : Building a Viral Roblox Game with AI [FULL PROCESS]** :
[lien](https://www.youtube.com/watch?v=OfObWnrucRY)
Environ trois jours de travail par prompts successifs, avec tests après chacun. Pass et badges à la
fin ; tester à plusieurs *avant* de publier (il ne l'a pas fait et a trouvé des bugs). Sponsor
ForgeGUI.

**SmartyRBX : How to Build Roblox Games With AI in 2026** :
[lien](https://www.youtube.com/watch?v=0ENeVVC9QT0)
Pas-à-pas : ScriptSync ou Rojo, VS Code, plugin MCP de Studio en version stable. Un prompt par
fonctionnalité ; interface dans StarterGui ; capture d'écran pour le style ; prévoir des boucles de
débogage. Cours payant en fin de vidéo.

**StackdAI : I Published My AI Roblox Game.. How Much Did It Make?** :
[lien](https://www.youtube.com/watch?v=N3YbcpRIpY8)
0 $ après quelques jours, mais bonnes leçons : économie simulée par l'IA (45 min, puis visée de
18 h) ; gains hors ligne ; première capture rare garantie ; serveurs de 50 joueurs pour 5 enclos
(un joueur sur six sans rien) ; récompense perdue si l'état change pendant l'action.

**TwinPlayz : How To Connect Claude Code To Roblox Studio** :
[lien](https://www.youtube.com/watch?v=GAk4N_BtuSs)
Branchement du MCP de Studio à Claude : activer le serveur dans Studio, coller la configuration
dans Claude, vérifier que Claude voit l'instance ouverte. Sponsor ForgeGUI.

### Tizzy RBLX

**I Made 4 Viral Roblox Games in a Row (The Harsh Truth)** :
[lien](https://www.youtube.com/watch?v=mNIV-kOU20w)
Autopsie d'un échec : trop de fonctions, pas de joueur cible, but compris après 15 minutes, trop
compliqué pour le mobile, titre qui attirait le mauvais public. Un jeu pour tout le monde n'est
pour personne.

**Roblox Game Design Explained Like You're 5** :
[lien](https://www.youtube.com/watch?v=CRCcsYEB_6A)
Décomposer les jeux d'un genre en briques et changer au moins 20 % ; tension puis soulagement ;
hasard visible ; réassort toutes les 5 minutes ; soigner les 5 premières minutes.

**The #1 Reason Nobody Finds Your Roblox Game** :
[lien](https://www.youtube.com/watch?v=dUmh6GAvJ-E)
Offre et demande : premiers arrivés, puis clones, puis seuls survivent ceux qui se distinguent.
Viser un thème demandé mais mal fait ; titre et miniature originaux (Roblox le recommande).

**The Roblox Algorithm Explained Like You're 5** :
[lien](https://www.youtube.com/watch?v=inWzxY26NXo)
Pubs pour obtenir des données, corriger la statistique la plus faible, recommencer. Fenêtre de
7 jours ; comparaison avec les jeux aux joueurs semblables ; bonus pour le jeu entre amis.

**Roblox Game Monetization Explained Like You're 5** :
[lien](https://www.youtube.com/watch?v=zoz3PSMqets)
Partir des ventes, consommables plutôt que pass, produits sur le passage des joueurs, boutique
proposée après des achats ratés ; vérifier l'effet sur la rétention.

**How I Keep My $131,230/mo Roblox Game Alive (Live Ops Tutorial)** :
[lien](https://www.youtube.com/watch?v=TVdqb9O0RMw)
Correctifs immédiats, contenu chaque semaine, une statistique par mise à jour, testeurs, rythme
samedi-samedi ; les joueurs reviennent pour ce qu'ils ont construit.

**I Found 5 Things That Guarantee a Viral Roblox Game** :
[lien](https://www.youtube.com/watch?v=FnsIL4zPCQg)
Idée lisible dans la miniature ; accueil qui donne envie avant d'expliquer ; mesurer la rétention
à 30 s, 1 min, 5 min (ses chiffres : 95 %, 87 %, 65 %) par appareil ; jeu meilleur à plusieurs ;
mécanique simple mais profonde ; moments à filmer.

### Conseils généraux

**SmartyRBX : Before You Make Your Roblox Game, Study THIS First** :
[lien](https://www.youtube.com/watch?v=N2FND74tgGE)
Psychologie : progression visible, statut, peur de rater, maîtrise, communauté. Observer les jeux
populaires et lire les avis des joueurs avant de coder.

**SmartyRBX : The Secret To Making Your Roblox Game FUN!** :
[lien](https://www.youtube.com/watch?v=gc7K98RlOik)
Trois minutes sur la boucle : action, récompense, on recommence ; tout le reste se branche dessus.

**AlvinBlox : Avoid These 5 Roblox Dev Mistakes** :
[lien](https://www.youtube.com/watch?v=f63stwpsaXw)
Miniature et titre bâclés, pas de communauté, retours ignorés, trop de systèmes, abandon trop tôt
(ou trop tard). Petits objectifs, petits créateurs plutôt que grosses pubs.

**AlvinBlox : How To Make A Popular Roblox Game** :
[lien](https://www.youtube.com/watch?v=Le4QhC3dDGk)
Boucle satisfaisante, rejouabilité, jouer à son propre jeu, monétiser le confort, social,
innover un peu en restant familier, sortir vite un prototype et l'améliorer.
