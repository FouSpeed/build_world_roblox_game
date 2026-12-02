# Commandes utiles pour avancer et tester vite

Un pense-bête. Le détail est dans `README.md` (sections « Lancer le projet » et « Tester »).

## 1. Avec Claude (dans la conversation)

| Je tape | Ce que ça fait |
|---|---|
| `/reprendre` | Début de session : où on en est et la prochaine étape |
| `/tester-studio` | Lance les tests dans Studio et ne montre que le résultat |
| `/faire-le-point` | Fin de session : met à jour `AVANCEMENT.md` |
| `/clear` | Vide la conversation (à faire après `/faire-le-point`) |

Studio doit être ouvert, avec *Enable Studio as MCP server* activé dans l'Assistant, pour que Claude
puisse tester.

## 2. Mettre le nouveau code dans Studio (PowerShell, dans le dossier du projet)

Reconstruire le jeu, puis rouvrir `build\BuildAPlanet.rbxl` dans Studio :

```powershell
.\tools\rojo.exe build -o build\BuildAPlanet.rbxl
```

Ou synchroniser en direct (si le bouton **Rojo → Connect** apparaît dans Studio) :

```powershell
.\tools\rojo.exe serve
```

Où en est le code :

```powershell
git status -sb
```

```powershell
git log --oneline -5
```

## 3. Dans Studio

- **F5** : jouer. **Maj + F5** : arrêter.
- Barre de commandes : menu *Affichage* (*View*) → *Barre de commandes* (*Command Bar*).
- **Partie neuve à chaque Play** : tant que l'accès de Studio aux services d'API est désactivé
  (réglage par défaut), rien n'est sauvegardé. Chaque Play est donc un tout nouveau joueur.

### Lancer tous les tests (pendant une partie, côté serveur, environ 3 min)

```lua
local r = require(game.ServerStorage.Tests.RunAll).run()
for line in r:gmatch("[^\n]+") do
	if line:find("ÉCHEC") or line:find("TOUT PASSE") or line:find("réussis") then print(line) end
end
```

## 4. Aides de test (Studio seulement, ignorées dans le jeu publié)

On les tape dans la barre de commandes, avant Play ou pendant la partie (côté serveur).

### Tout le jeu en accéléré (mode turbo)

```lua
game.ServerStorage:SetAttribute("TestTurbo", 10)
```

Tout va 10 fois plus vite : machines, animaux, chute des feuilles, ressources, pièces, XP, pousse des
arbres et retour des créatures. La marche va 3 fois plus vite au plus (sinon on ne contrôle plus le
personnage). Marche avant Play ou pendant la partie ; `20` ou `50` pour aller encore plus vite.
Arrêter : `game.ServerStorage:SetAttribute("TestTurbo", nil)`. Les tests le coupent pendant qu'ils
tournent.

Pour enchaîner une partie entière sans rien faire : `TestTurbo` 10, puis le bouton **Auto** → ✨ Tout.

### Les autres aides

```lua
game.ServerStorage:SetAttribute("TestCoins", 1000000)
```

| Je tape `SetAttribute(…)` | Effet |
|---|---|
| `"TestTurbo", 10` | Tout le jeu 10 fois plus vite (voir ci-dessus) |
| `"TestCoins", 1000000` | Donne des pièces |
| `"TestXp", 5000` | Donne de l'XP, donc des points de compétence |
| `"TestSeeds", 10` | Donne 10 graines Simples de la planète en cours |
| `"TestTrees", 40` | Plante 40 arbres d'un coup |
| `"TestFill", 1` | Remplit la planète (`0.5` : à moitié) ; retirer l'attribut avant de recommencer |
| `"TestPlanet", 5` | Termine les planètes jusqu'à la planète 5 (`11` : le Nexus niveau 1, `12` : niveau 2) |
| `"TestVisit", 1` | Retour direct sur une planète terminée (`1` : la Terre) |
| `"TestResource", 50000` | Donne de la Poussière d'étoile |
| `"TestRelics", 3` | Donne 3 reliques au hasard |
| `"TestUnique", 1` | Met un arbre unique dans le sac |
| `"TestRare", 1` | Une dorée à quelques pas de toi (`2` : une arc-en-ciel) ; à refaire autant qu'on veut |
| `"TestComets", 10` | Annonce une pluie de comètes qui commence dans 10 secondes |
| `"TestBoard", true` | Faux top 10 sur le grand panneau du classement de l'île |
| `"TestAbsence", 3600` | Simule 1 heure d'absence (gains hors ligne) |
| `"TestFriends", true` | Tous les joueurs sont amis (à plusieurs) |
| `"TestRestricted", true` | Joueur sans tirage au sort (à poser **avant** Play) |
| `"TestStore", true` | Boutique d'essai, sans Robux |
| `"TestPasses", "all"` | Tous les pass (`""` : aucun) |
| `"TestBuy", "boost"` | Simule un achat (`"goldRain"`, `"voidSeed"`, ou le nom d'un pass) |

Retirer une aide : `game.ServerStorage:SetAttribute("TestCoins", nil)`.

## 5. Recettes rapides

| Pour tester… | Faire |
|---|---|
| La dorée garantie | Play, puis attendre 20 s sur la Terre : flèche + message. Ne rien faire : elle tremble puis s'envole à 15 s, et revient 10 s plus tard |
| Le premier œuf Rare | `TestCoins` 1000, aller sur l'île, ouvrir l'Œuf Simple |
| Les rares qui s'enfuient | `TestRare` 1 (dorée, part à 8 s) ou 2 (arc-en-ciel, part à 12 s), puis ne pas la toucher |
| Les insectes partout | `TestFill` 1 sur une grande planète (`TestPlanet` 8 d'abord), puis faire le tour : il y en a partout |
| La pluie de comètes | `TestComets` 10 sur ta planète : bandeau + bouton « Aller sur l'île », puis 10 comètes à attraper sur l'île en 30 s |
| Une planète avancée | `TestPlanet` puis le numéro |
| Le rebirth | `TestPlanet` 12 (niveau 1 du Nexus rempli), puis le panneau de l'autel dans le lobby |
| Le bonus d'amis | `TestFriends` true **avant** de démarrer, puis 2 joueurs (ligne suivante) : « 👥 +10 % » à gauche (« +0 % » seul), et un message quand l'autre arrive ou part |
| À plusieurs | Menu *Test* → *Commencer la session de test* ▸ → serveur et clients, 2 joueurs (pas pendant une partie) |

## 6. Touches dans le jeu

| | Se déplacer | Sauter | Caméra | Ouvrir (œufs, panneaux) |
|---|---|---|---|---|
| PC | ZQSD / WASD / flèches | Espace | Clic droit maintenu | E |
| Téléphone | Joystick | Bouton de saut | Glisser un doigt | Appui |
