# Conseils : Blender, graphismes Roblox et Obsidian avec Claude

Recherche du 6 décembre 2026 (articles, documentation Roblox, vidéos déjà notées dans
`conseils-youtube.md`). Sources en bas de page.

## 1. Blender avec Claude

**Deux façons de travailler**

- **Scripts Python lancés sans ouvrir Blender** (ce que fait le projet : `assets/models/blender_kit.py`,
  `make_*.py`). Reproductible, suivi par Git, Claude juge l'image d'aperçu. À garder pour les objets
  nombreux et réguliers (machines, arbres, reliques).
- **Connecteur Blender officiel** (sorti le 28/04/2026, fait par les équipes de Blender). Claude pilote
  un Blender ouvert : lire la scène, compter les polygones, nettoyer, renommer. Marche avec
  l'application de bureau et Claude Code ; Blender 4.2 ou plus récent, un module à ajouter
  (blender.org/lab/mcp-server). Utile pour retoucher en direct, pas pour remplacer les scripts.
  Installation : demander d'abord.

**Ce que Claude fait bien ou mal dans Blender**

- Bien : formes simples, mise en scène, matériaux de base, tâches en série (renommer, exporter).
- Mal : formes organiques, personnages, topologie propre, animation, placement très précis.
- Créatures et boss : partir plutôt des outils de Studio (`generate_mesh`, `generate_material`,
  `generate_texture`), puis alléger dans Blender si besoin.
- Méthode : formes simples d'abord, détails ensuite ; images de référence précises ; la direction
  artistique reste au créateur, pas à Claude.

**Règles de Roblox pour les modèles**

- 20 000 triangles au plus par mesh. Sur téléphone, viser bien moins : quelques centaines à
  3 000 pour un objet de décor.
- Un seul matériau par triangle : découper par rôle de couleur (déjà fait).
- Réutiliser le même mesh avec d'autres couleurs : les copies identiques se dessinent ensemble.
- Décor : `CollisionFidelity = Box`, `CanCollide`, `CanTouch` et `CanQuery` coupés, pas d'ombre
  (`CastShadow`) sur les petits objets.
- Textures : 512 px pour un objet d'environ 10 studs, 1024 px pour environ 20 studs. Rendu réaliste
  (`SurfaceAppearance`, PBR métal/rugosité) seulement pour les objets vedettes.

## 2. Graphismes Roblox (point 7 de `a-ameliorer.md`)

- **Ambiance par planète** : `Atmosphere`, ciel, `ColorCorrection`, un peu de `Bloom` et de `SunRays`,
  transition douce au voyage. Peu coûteux, gros effet.
- **Éclairage `Future`** : le plus beau ; Roblox le réduit seul sur les petits appareils.
- **Matériaux propres à chaque planète** : `MaterialVariant` (création possible avec `generate_material`).
- **Décor selon la qualité graphique du joueur** : complet en qualité haute, allégé en basse. Répond aussi
  à la fluidité sur téléphone (problème ouvert).
- **Mesurer** avant et après : skills de Studio `rbx-scene-analysis` (objets, mémoire) et
  `rbx-perf-profiling` (ce qui ralentit).
- Effets à doser : `DepthOfField`, `Blur`, `Highlight` (31 au plus à l'écran), particules.

## 3. Obsidian

- Application gratuite de notes : de simples fichiers Markdown dans un dossier, liés par `[[...]]`,
  avec une vue en graphe. Claude lit et écrit ces fichiers sans module.
- Souvent utilisé comme mémoire durable de Claude, relisible à la main.
- **Pour ce projet : optionnel.** `AVANCEMENT.md`, `docs/`, la mémoire de Claude (déjà en liens
  `[[...]]`) et le skill `jeu-roblox` jouent ce rôle. Apport : confort de lecture (ouvrir `docs/` comme
  dossier de notes, naviguer dans le graphe).
- Si on l'essaie : `.obsidian/` dans `.gitignore` ; ne pas faire lire tout le dossier à Claude (coûteux).
- Plus utile : un dossier de notes commun à plusieurs jeux, pour réutiliser les méthodes.

## Prochaine étape proposée

Point 7 : ambiance par planète et décor selon la qualité graphique, mesurés avant et après.

## Sources

- [Connecteur Blender (Claude)](https://claude.com/resources/tutorials/using-the-blender-connector-in-claude)
- [Blender MCP, ce qui marche (MindStudio)](https://www.mindstudio.ai/blog/claude-blender-mcp-real-world-performance)
- [Blender MCP (GitHub)](https://raw.githubusercontent.com/ahujasid/blender-mcp/HEAD/README.md)
- [Tutoriel vidéo Blender MCP](https://yt.chop.dev/en/v/lCyQ717DuzQ)
- [Meshes (Roblox)](https://create.roblox.com/docs/en-us/parts/meshes)
- [Textures (Roblox)](https://create.roblox.com/docs/en-us/art/modeling/texture-specifications.md)
- [Optimisation des décors (DevForum)](https://devforum.roblox.com/t/optimization-for-roblox-environments/3844846)
- [Éclairage et effets (Roblox)](https://create.roblox.com/docs/en-us/environment)
- [Post-traitement (Roblox)](https://create.roblox.com/docs/environment/post-processing-effects)
- [Astuces d'éclairage (DevForum)](https://devforum.roblox.com/t/tips-tricks-for-improving-your-game-using-lighting/1062421)
- [Obsidian et Claude Code (guide)](https://dev.to/starmorph/obsidian-claude-code-the-complete-integration-guide-8c7)
- [Ce qu'un dossier Obsidian ajoute](https://www.neoteo.com/en/claude-code-memory-what-an-obsidian-vault-adds)
- [Kenneth Reitz sur Obsidian](https://kennethreitz.org/essays/2026-03-06-obsidian_vaults_and_claude_code)
