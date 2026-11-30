---
name: tester-studio
description: Lancer les tests du jeu dans Roblox Studio par le serveur MCP, en ne gardant que le verdict et les échecs (économe en tokens). À utiliser après une modification du code, quand l'utilisateur dit « teste », « lance les tests », « vérifie que tout marche », ou tape /tester-studio.
---

# Tester dans Studio

Les tests durent environ 3 minutes (le test de rythme simule des parties) : un appel `execute_luau`
ne doit pas attendre plus de 2 minutes, d'où le lancement en tâche de fond puis la lecture du résultat.

## 1. Trouver Studio

Charger en un seul `ToolSearch` :
`select:mcp__Roblox_Studio__list_roblox_studios,mcp__Roblox_Studio__execute_luau,mcp__Roblox_Studio__start_stop_play`
puis `list_roblox_studios` pour l'`id`. Aucun Studio : renvoyer à la mémoire `studio-mcp-access`.

## 2. Vérifier que Studio a le nouveau code (si du code a changé)

En mode `Edit`, chercher dans Studio une ligne qu'on vient d'écrire (chemins : `src/shared` =
`ReplicatedStorage.Shared`, `src/server` = `ServerScriptService.Server`, `src/client` =
`StarterPlayer.StarterPlayerScripts.Client`, `tests` = `ServerStorage.Tests`) :

```lua
local s = game.ReplicatedStorage.Shared.Config.StoreConfig -- le module modifié
return string.find(s.Source, "la ligne modifiée", 1, true) ~= nil
```

`false` : Rojo n'est pas connecté. Proposer `.\tools\rojo.exe serve` (onglet terminal) et demander à
l'utilisateur de cliquer sur **Rojo → Connect** dans Studio, ou reconstruire avec `rojo build` et rouvrir.

## 3. Lancer les tests

`start_stop_play` avec `is_start = true`, puis en mode `Server` :

```lua
local SS = game:GetService("ServerStorage")
SS:SetAttribute("ClaudeTestResult", nil)
task.spawn(function()
	local ok, r = pcall(function() return require(SS.Tests.RunAll).run() end)
	if not ok then r = "ERREUR: " .. tostring(r) end
	local out = {}
	for line in tostring(r):gmatch("[^\n]+") do
		if line:find("ÉCHEC") or line:find("TOUT PASSE") or line:find("réussis") or line:find("ERREUR") then
			table.insert(out, line)
		end
	end
	SS:SetAttribute("ClaudeTestResult", table.concat(out, "\n"))
end)
return "lancé"
```

## 4. Lire le résultat (répéter tant que « en cours »)

```lua
local SS = game:GetService("ServerStorage")
local t0 = os.clock()
while SS:GetAttribute("ClaudeTestResult") == nil and os.clock() - t0 < 110 do task.wait(1) end
return SS:GetAttribute("ClaudeTestResult") or "en cours"
```

Puis `start_stop_play` avec `is_start = false`.

## 5. Rapport

- Tout passe : une ligne (« 158 réussis », le total en additionnant les groupes).
- Des échecs : seulement les lignes `ÉCHEC`. Lire la sortie complète ou la console uniquement si ces
  lignes ne suffisent pas à comprendre.
- Après deux corrections ratées sur le même échec : proposer `/clear` et un message plus précis.
- Noter le nouveau total dans `AVANCEMENT.md` quand l'utilisateur valide (skill `faire-le-point`).
