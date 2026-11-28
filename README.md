# Build a Planet Incremental

Jeu Roblox : on construit sa planète tuile par tuile. Le cahier des charges est dans `PROMPT.md`.

**Phase en cours : 0** — prototype de la gravité sphérique et de la caméra.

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

## Tester

Tests automatiques (grille, bords, saut, tour complet), dans la barre de commandes de Studio :

```lua
print(require(game.ServerStorage.Tests.PlanetTests).run())
```

Tester sur téléphone : dans Studio, *Fichier* → *Publier sur Roblox* (expérience privée), puis
ouvrir l'expérience dans l'application Roblox du téléphone avec le même compte.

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
| `src/shared/Planet` | `ReplicatedStorage.Shared.Planet` | Grille de tuiles et bords |
| `src/shared/Movement` | `ReplicatedStorage.Shared.Movement` | Simulation du déplacement |
| `src/client` | `StarterPlayerScripts.Client` | Affichage, commandes, caméra |
| `src/server` | `ServerScriptService.Server` | Apparition et ambiance |
| `tests` | `ServerStorage.Tests` | Tests automatiques |

## Choix technique : la gravité

La piste `ControllerManager.UpDirection` n'est pas utilisée. Le
[bug signalé](https://devforum.roblox.com/t/aircontrollermaintainlinearmomentum-doesnt-respect-updirection-when-it-is-disabled/3566450)
existe toujours (reproduit le 28 novembre 2026, Studio 0.748) : en l'air, sans
`MaintainLinearMomentum`, la vitesse est freinée par rapport à l'axe Y du monde et non par rapport
à `UpDirection`. Le personnage est déplacé par un module maison (`PlanetMotor`) : sa position est une direction partant du centre de la planète et une
hauteur au-dessus du sol. La physique du `Humanoid` est coupée tant qu'il est sur la planète.

- La gravité pointe toujours vers le centre, sans réglage ni correction.
- Les bords sont calculés : on ne peut pas tomber à travers la planète, quelle que soit la vitesse
  de l'appareil.
- Les tuiles n'ont aucune collision, ce qui allège beaucoup le téléphone.
- Contrepartie : les futurs obstacles (arbres, machines) devront être ajoutés à ce calcul, et l'île
  commune réactivera le contrôle normal de Roblox.
