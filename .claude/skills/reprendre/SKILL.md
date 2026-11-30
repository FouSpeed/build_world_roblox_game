---
name: reprendre
description: Reprendre le projet Build a Planet là où il s'était arrêté, à partir d'AVANCEMENT.md, sans relire le code. À utiliser en début de session, quand l'utilisateur dit « on reprend », « où on en est », « on continue », ou tape /reprendre.
---

# Reprendre le projet

But : en quelques appels, dire à l'utilisateur où en est le projet et quelle est la prochaine étape.
Ne **pas** relire le code, `PROMPT.md` ni `README.md` pour cela.

## 1. L'état du projet

`AVANCEMENT.md` est déjà chargé dans le contexte (importé par `CLAUDE.md`) : s'en servir tel quel, sans
le relire. Le relire seulement s'il a changé pendant la session.

## 2. L'état de l'ordinateur (un seul appel PowerShell)

```powershell
git status -sb | Select-Object -First 1; git branch --format="%(refname:short)"; git log --oneline -3
.\tools\rojo.exe --version
```

- Branche autre que `main` : une fonctionnalité est peut-être en cours ; le signaler.
- Fichiers modifiés non enregistrés : le signaler, ne rien en faire sans accord.
- `rojo.exe` absent : l'installation est dans `README.md`, « Ce qu'il faut installer » (demander avant
  tout téléchargement).

## 3. Studio (seulement si l'étape suivante a besoin de Studio)

Appeler `mcp__Roblox_Studio__list_roblox_studios`. Aucun Studio : le dire, sans insister. Le lien est
décrit dans la mémoire `studio-mcp-access`.

## 4. Le résumé à l'utilisateur (court, en français simple)

- **Où on en est** : 2 ou 3 lignes tirées d'« Où on en est ».
- **Prochaine étape** : celle d'AVANCEMENT.md, et ce que l'utilisateur doit faire lui-même s'il y a lieu.
- **À savoir** : seulement les problèmes ouverts qui touchent cette étape (pas toute la liste).
- Finir par une seule question : on attaque la prochaine étape ?

Avant d'écrire du code : créer la branche (`phase-N` ou `feature/nom-court`), comme le veut `CLAUDE.md`.
En fin de session, utiliser le skill `faire-le-point`.
