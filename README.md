# Build a Planet

Nom du jeu sur Roblox (à la publication) : **Build a Planet**, sans « Incremental ».

Jeu Roblox : on construit sa planète tuile par tuile. Le cahier des charges est dans `PROMPT.md`.

**Dernière phase validée : 8** — premières minutes, bonus d'amis, classements et mesure. Il reste à créer
les pass et les produits sur Roblox (voir « Boutique Robux »).

## Ce qu'il faut installer (une seule fois)

1. **Roblox Studio**.
2. **Rojo 7.7.1** : l'outil qui envoie le code de ce dossier vers Studio.
   - Télécharger `rojo-7.7.1-windows-x86_64.zip` depuis la
     [page des versions de Rojo](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1)
     et placer `rojo.exe` dans le dossier `tools/` du projet (non versionné).
   - Installer le module d'extension dans Studio : `.\tools\rojo.exe plugin install`, puis
     redémarrer Studio.
3. **Serveur MCP de Studio** (pour que Claude Code inspecte et teste le jeu) : dans Studio, ouvrir
   l'Assistant, menu « … », *Manage MCP Servers*, activer *Enable Studio as MCP server*, puis
   dans *Quick connect* activer **Claude Code**.

## Lancer le projet

Dans un terminal ouvert dans ce dossier :

```powershell
.\tools\rojo.exe build -o build\BuildAPlanet.rbxl
```

Ouvrir `build\BuildAPlanet.rbxl` dans Studio, puis démarrer la synchronisation :

```powershell
.\tools\rojo.exe serve
```

Dans Studio, onglet *Plugins*, bouton **Rojo**, puis **Connect**. Chaque modification d'un fichier
est alors envoyée à Studio. Appuyer sur **Play** (F5) pour jouer.

Le code vit dans ce dépôt : ne jamais créer ou modifier un script directement dans Studio.

## Réglages à faire sur Roblox (une seule fois)

- **8 joueurs par serveur** : sur [create.roblox.com](https://create.roblox.com), réglages de
  l'expérience, taille de serveur = 8.
- **Questionnaire de maturité du contenu** : sur [create.roblox.com](https://create.roblox.com),
  ouvrir le jeu, *Publish settings* → *Content ratings*, et déclarer dans les achats numériques que le
  jeu contient des **objets aléatoires payants** (la graine du vide, ainsi que les œufs et graines
  achetés avec des pièces, que des pass et boosts payants font gagner plus vite).
- **Sauvegarde dans Studio** (facultatif) : *Fichier* → *Réglages de l'expérience* → *Sécurité* →
  activer l'accès de Studio aux services d'API. Sans cela, la partie n'est pas conservée dans
  Studio. Dans le jeu publié, la sauvegarde fonctionne sans ce réglage.

## Boutique Robux (une seule fois)

Le jeu doit d'abord être publié. Sur [create.roblox.com](https://create.roblox.com) : *Creations* → le
jeu → *Monetization*. Les noms de menus viennent de la documentation Roblox (novembre 2026) et peuvent
changer.

1. **Passes** → *Create pass*, sept fois (le formulaire demande un nom et une image). Les images sont
   dans `assets/icons/pass/`, au nom de la ligne de `StoreConfig` (512 × 512, refaites par
   `python -P assets/icons/make_pass_images.py`). Ouvrir ensuite chaque pass, page *Sales* : le mettre
   en vente et fixer son prix.
2. **Developer Products** → *Create developer product*, trois fois.
3. Pour chaque article : menu « ⋯ » → *Copy Asset ID*, puis coller le numéro à la place du `0` dans
   `src/shared/Config/StoreConfig.luau`.

| Article | Sorte | Ligne de `StoreConfig` | Prix prévu (Robux) |
|---|---|---|---|
| Pièces ×2 | Pass | `coins` | 199 |
| 2 animaux de plus | Pass | `animals` | 149 |
| Grosses créatures | Pass | `bigCreatures` | 149 |
| Ramassage automatique | Pass | `pickup` | 99 |
| Hors ligne 12 heures | Pass | `offline` | 99 |
| Graines au max (bouton Max des graines) | Pass | `seedMax` | 99 |
| Œufs automatiques (bouton Auto des œufs) | Pass | `autoEggs` | 99 |
| Mode Auto complet (blocs, feuilles, tout ; les créatures restent gratuites) | Pass | `auto` | 149 |
| Production ×2, 30 minutes | Produit développeur | `boost` | 49 |
| Pluie dorée pour tout le serveur | Produit développeur | `goldRain` | 99 |
| Graine du vide | Produit développeur | `voidSeed` | 79 |

À **ne pas** activer :

- la vente hors du jeu de la **graine du vide** et de la **pluie dorée** (*Monetization* → *Shop* → *Listed*) : le site
  n'afficherait pas ses chances ;
- les **essais gratuits** des pass (désactivés par défaut).

La tarification gérée par Roblox (*Managed Pricing*, activée par défaut pour les pass) peut faire varier
le prix selon le pays ; la boutique du jeu affiche toujours le prix que Roblox demande.

## Badges (une seule fois)

Le jeu doit d'abord être publié. Sur [create.roblox.com](https://create.roblox.com) : *Creations*, survoler
le jeu, menu « ⋯ » → *Create Badge* (une image carrée de 512 × 512 pixels, rognée en rond, un nom et
une description). Roblox en offre **5 gratuits par jour et par jeu**, puis 100 Robux chacun
(documentation de Roblox, décembre 2026) : créer les cinq premiers un jour, les cinq autres le
lendemain. Ensuite, *Engagement* → *Badges*, menu « ⋯ » de chaque badge → *Copy Asset ID*, et coller
le numéro à la place du `0` dans `src/shared/Config/BadgeConfig.luau`.

Les joueurs qui remplissent déjà la condition reçoivent le badge à leur prochaine partie.

| Ligne de `BadgeConfig` | Nom proposé | Description proposée |
|---|---|---|
| `welcome` | Bienvenue ! | Joue à Build a Planet pour la première fois. |
| `takeoff` | Premier décollage | Termine ta première planète et décolle vers la suivante. |
| `golden` | Chasseur d'or | Attrape une créature dorée. |
| `page` | Collectionneur | Complète une page du carnet de collection. |
| `gifts` | Fidèle | Prends 7 cadeaux du jour. |
| `nexus` | Jusqu'à Nexus | Atteins Nexus, la planète 11. |
| `reborn` | Renaissance | Fais ton premier rebirth. |
| `giant` | Géante ! | Attrape toi-même une créature deux fois plus grande que la normale. |
| `rainbow` | Arc-en-ciel | Attrape une créature arc-en-ciel. |
| `book` | Carnet complet | Complète toutes les pages du carnet de collection. |

## Tester

Tests automatiques (planète, règles, œufs, arbres, sauvegardes, compétences, planètes, visites entre
joueurs, boutique, rythme), dans la barre de commandes de Studio, côté serveur pendant une partie :

```lua
print(require(game.ServerStorage.Tests.RunAll).run())
```

Le test de rythme simule des parties entières avec un joueur automatique, dont deux de la Terre à la
Lave : il dure quelques minutes.

### Aides de test (Studio seulement)

Dans la barre de commandes, avant ou pendant une partie. Elles sont ignorées dans le jeu publié.

```lua
game.ServerStorage:SetAttribute("TestCoins", 1000000)
```

| Attribut | Valeur | Effet |
|---|---|---|
| `TestCoins` | nombre | Donne des pièces |
| `TestXp` | nombre | Donne de l'XP, donc des points de compétence |
| `TestRestricted` | `true` / `false` | Joueur concerné ou non par les règles sur l'aléatoire (à poser avant Play) |
| `TestAbsence` | secondes | Simule une absence et affiche le bilan (pendant la partie) |
| `TestTrees` | nombre | Plante des arbres au hasard, au-delà de la limite (fluidité : 40) |
| `TestFill` | de 0 à 1 | Remplit la planète (`1` : terminée) ; pour le refaire sur la suivante, retirer d'abord l'attribut |
| `TestResource` | nombre | Donne de la Poussière d'étoile |
| `TestVisit` | numéro | Retour direct sur une planète terminée (`1` : la Terre), sans passer par l'observatoire ; son portail y ramène |
| `TestRelics` | nombre | Donne des reliques au hasard (un doublon fait monter la relique) |
| `TestPlanet` | numéro | Termine les planètes et renaît jusqu'à celle-ci (`12` : trois pages à l'observatoire) |
| `TestFriends` | `true` / `false` | Tous les joueurs sont amis ou non (les joueurs simulés de Studio ne le sont jamais) |
| `TestStore` | `true` / `false` | Boutique d'essai : les boutons donnent l'article sans ouvrir Roblox, sans Robux |
| `TestPasses` | `"all"`, `"coins,offline"`, `""` | Pass possédés (noms de `StoreConfig`) ; `""` : aucun |
| `TestBuy` | `"boost"`, `"voidSeed"`, nom d'un pass | Simule un achat (pendant la partie) |
| `TestUnique` | nombre | Met des arbres uniques dans le sac |
| `TestSeeds` | nombre | Donne autant de graines Simples de la planète en cours (barre de graines) |
| `TestRare` | `1` / `2` | Fait apparaître une dorée (`1`) ou une arc-en-ciel (`2`) à quelques pas du joueur |
| `TestComets` | secondes | Annonce une pluie de comètes, qui commence après ce nombre de secondes |
| `TestBoard` | `true` / `false` | Faux top 10 sur le panneau du classement de l'île (Studio n'a pas accès au vrai) |
| `TestDays` | nombre | Fait passer des jours : le cadeau du jour suivant est prêt (pendant la partie) |

Pour retirer un attribut : `game.ServerStorage:SetAttribute("TestCoins", nil)`.

Si l'accès de Studio aux services d'API est activé, les articles obtenus en essai sont enregistrés dans
la vraie sauvegarde du compte.

Tester sur téléphone : dans Studio, *Fichier* → *Publier sur Roblox*, puis ouvrir l'expérience
dans l'application Roblox du téléphone avec le même compte.

Tester les visites à plusieurs : dans Studio, onglet *Test*, choisir 2 joueurs (ou plus) en
« serveur et clients », puis démarrer. Chaque fenêtre est un joueur : aller sur l'île, puis
marcher dans le portail de l'autre.

## Commandes

| | Se déplacer | Sauter | Tourner la caméra | Zoomer |
|---|---|---|---|---|
| PC | ZQSD / WASD / flèches | Espace | Clic droit maintenu | Molette |
| Téléphone | Joystick | Bouton de saut | Glisser un doigt | Pincer |
| Manette | Stick gauche | A | Stick droit | — |

## Organisation du code

| Dossier | Dans Studio | Contenu |
|---|---|---|
| `src/shared/Config` | `ReplicatedStorage.Shared.Config` | Toutes les valeurs réglables |
| `src/shared/Game` | `ReplicatedStorage.Shared.Game` | Règles du jeu, prix, données sauvegardées |
| `src/shared/Planet` | `ReplicatedStorage.Shared.Planet` | Grille de tuiles, bords et obstacles |
| `src/shared/Movement` | `ReplicatedStorage.Shared.Movement` | Simulation du déplacement |
| `src/shared/Locale.luau` | `ReplicatedStorage.Shared.Locale` | Tous les textes (français et anglais) |
| `src/client` | `StarterPlayerScripts.Client` | Personnage, caméra, planète, île, interface |
| `src/server` | `ServerScriptService.Server` | Joueurs, sauvegarde, vérifications, achats, visites, île, observatoire |
| `tests` | `ServerStorage.Tests` | Tests automatiques |

**Le serveur décide.** Le client affiche et envoie des demandes (acheter, poser, voyager,
renaître) ; le serveur vérifie le lieu, la distance, la fréquence et le solde. La position du
personnage reste pilotée par le client, comme dans tout jeu Roblox.

## Réglages du jeu

- `GameConfig` : prix, vitesses des machines, arbres, sac, récompenses, renaissance, hors ligne.
- `LootConfig` : raretés, prix et chances des œufs et des graines, graines tombées des arbres.
  Les chances affichées au joueur viennent de ce fichier.
- `AnimalConfig` : les 18 espèces, leur puissance et leur apparence.
- `SkillConfig` : les neuf compétences, leur effet par niveau et leurs limites.
- `StoreConfig` : les huit articles de la boutique Robux (identifiants à remplir, prix prévus), les effets
  des pass et du boost, les chances de la graine du vide (affichées au joueur). L'arbre unique est réglé
  avec les autres arbres dans `GameConfig`.
- `PlanetUpgradeConfig` : les améliorations du marchand des planètes, leurs effets et leurs prix.
- `PlanetCatalog` : les cinq planètes faites à la main, leur taille, le nombre de feuilles par bloc,
  leurs couleurs et leur zone de départ. Changer une taille adapte les parties déjà commencées (même
  pourcentage construit, arbres et machines sur la tuile la plus proche). La forme des arbres et des
  machines est dans `src/client/World/Models`, les motifs du sol et les particules dans `PlanetStyle`.
- `GeneratedPlanetConfig` : les planètes 6 et suivantes (durée visée, feuilles par bloc, atouts,
  teintes, noms). `src/shared/Planet/PlanetGenerator` les invente à partir de leur numéro : changer
  une liste change l'apparence, le nom ou l'atout de planètes que des joueurs ont déjà.

Après un changement, relancer les tests : le rythme visé (première machine en moins de 10 minutes,
Terre en 45 à 60 minutes, arbres, animaux et compétences compris) est vérifié.

## Module tiers

`src/server/Vendor/ProfileStore.luau` est [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore)
de loleris, version `45c9847`, licence Apache 2.0 (`ProfileStore.LICENSE`). Il sauvegarde les
parties avec verrouillage de session.

## Choix technique : la gravité

La piste `ControllerManager.UpDirection` n'est pas utilisée. Le
[bug signalé](https://devforum.roblox.com/t/aircontrollermaintainlinearmomentum-doesnt-respect-updirection-when-it-is-disabled/3566450)
existe toujours (reproduit le 28 novembre 2026, Studio 0.748) : en l'air, sans
`MaintainLinearMomentum`, la vitesse est freinée par rapport à l'axe Y du monde et non par rapport
à `UpDirection`. Le personnage est déplacé par un module maison (`PlanetMotor`) : sa position est
une direction partant du centre de la planète et une hauteur au-dessus du sol. La physique du
`Humanoid` est coupée tant qu'il est sur la planète, et rendue à Roblox sur l'île.

- La gravité pointe toujours vers le centre, sans réglage ni correction.
- Les bords sont calculés : on ne peut pas tomber à travers la planète, quelle que soit la vitesse
  de l'appareil.
- Les tuiles n'ont aucune collision, ce qui allège beaucoup le téléphone.
- Contrepartie : chaque obstacle (arbre, machine) doit être ajouté à ce calcul.
