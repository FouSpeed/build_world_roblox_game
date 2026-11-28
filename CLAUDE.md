# Build a Planet Incremental

Jeu Roblox en Luau. Cahier des charges : `PROMPT.md`. Installation et organisation du code : `README.md`.
Répondre en français, simplement. Une branche par phase ; aucune fusion ni envoi sans accord.
Demander avant tout téléchargement ou installation.

## Repères

- `src/shared` : réglages (`Config`), règles du jeu (`Game`), planète, déplacement, textes (`Locale.luau`).
- `src/client` : affichage et interface. `src/server` : sessions, sauvegarde, vérifications.
- `tests` : lancés dans Studio. Serveur MCP de Studio : voir la mémoire `studio-mcp-access`.
- Construire : `.\tools\rojo.exe build -o build\BuildAPlanet.rbxl` ; synchroniser : `.\tools\rojo.exe serve`.

## Économiser le contexte (forfait Pro)

- **Tests : sortie filtrée.** Dans Studio, n'afficher que le verdict, les totaux et les échecs. La sortie
  complète seulement si le filtre ne suffit pas.

  ```lua
  local r = require(game.ServerStorage.Tests.RunAll).run()
  for line in r:gmatch("[^\n]+") do
  	if line:find("ÉCHEC") or line:find("TOUT PASSE") or line:find("réussis") then print(line) end
  end
  ```

  Pour tout autre journal ou commande bavarde, ne garder que les erreurs et la ligne de résultat.
- **Ne jamais lire** les dossiers générés ou binaires : `build/`, `tools/`, `*.rbxl`, `*.rbxlx`,
  `sourcemap.json`. Ne pas lire en entier `src/server/Vendor/ProfileStore.luau` (module tiers).
- **Lire seulement l'utile.** Pas d'exploration large sans raison. Une demande précise (fichier, module,
  fonction) se traite sans parcourir le reste. Chercher avec Grep, puis lire la portion concernée,
  surtout pour `PROMPT.md`, `Locale.luau` et `init.client.luau`. Relire `PROMPT.md` en entier
  seulement au début d'une phase.
- **Déléguer** à un sous-agent les recherches qui lisent beaucoup de fichiers ; il ne renvoie qu'un résumé.
- **Sous-agents économes, automatiquement** : `eclaireur-haiku` (Haiku) pour chercher, lire un journal,
  résumer ; `artisan-sonnet` (Sonnet) pour les petites écritures bien délimitées (suivi, documentation,
  scripts, retouches mécaniques). La conception, l'architecture et les bugs difficiles restent sur
  l'agent principal.
- **Captures d'écran** (Studio, navigateur) : seulement si nécessaire, une seule à la fois. Préférer une
  vérification par texte (valeurs lues dans Studio).
- **Lors d'une compaction**, conserver : la tâche en cours, les fichiers modifiés, les commandes de
  construction et de test, les erreurs non résolues.
- **Après deux corrections ratées** sur le même problème, proposer à l'utilisateur de faire `/clear` et
  de repartir d'un message plus précis.
- **Une fonctionnalité (ou une phase) par session** : à la fin, mettre à jour `README.md` (phase en cours),
  puis rappeler qu'on peut faire `/clear`.
