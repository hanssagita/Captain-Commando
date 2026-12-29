# Skill map: what to load for which task
<!-- Last updated: 2026-12-29 -->

Load the **primary** skills before you plan. Load **support** skills only when the task touches them.
"Project" skills live in `.claude/skills/` (linked to `.agents/skills/`, installed per `skills-lock.json`).
"User" skills live in `~/.claude/skills/` on this machine. If one is missing, follow the
note in AGENTS.md and do not invent its contents.

## Flow and quality (every feature)
| Step | Skills |
|---|---|
| Turn a request into a spec + loop tickets | `game-feature-flow` (project, primary), `game-docs` (user) |
| Run one bounded loop | `loop-engineering` (project, primary) |
| Design or audit a loop before running it | `loop-design-check` (user) |
| Repeated failure / quality below bar | `quality-refinement-autoloop` (project), `agent-introspection-debugging` (user) |

## Gameplay code (L1)
| Task | Primary | Support |
|---|---|---|
| Any GDScript | `godot-gdscript` | `godot-signals-groups`, `godot-nodes-scenes` |
| Movement, jumps, collisions, hit/hurt boxes | `godot-physics`, `physics-tuning` | `input-systems` |
| Combat feel: hit-stop, knockback, shake, juice | `game-feel` | `camera-systems` |
| Enemy AI (M3: approach, attack slots, hurt, KO) | `game-ai`, `ai-behavior-trees-utility-ai` | `godot-nodes-scenes` |
| Data-driven tuning (attack tables, enemy stats) | `godot-resources` | |
| Input actions, rebinding, gamepad | `input-systems` | `godot-ui-control` |
| Tests for any of the above | `godot-gdscript-headless-testing` | `tdd-workflow` |

## Assets (L2): Blender
| Task | Primary | Support |
|---|---|---|
| Sequencing a multi-step asset job | `blender-pro-workflow`, `blender-skill-harmonizer` | |
| Modelling / editing meshes | `blender-modeling` | `text-to-blender`, `cli-anything-blender` |
| Materials, toon colours | `blender-materials` | `reference-look-calibration` |
| UVs / textures | `blender-uv-texturing` | `atlas-uv-fitting`, `closed-surface-uv-coverage` |
| Rig + animation (M2b, M3) | `blender-animation` | `animation-quality-gate`, `texture-state-animation` |
| Export to GLB for Godot | `blender-export` | |
| Preview renders, cameras, lights | `blender-rendering`, `blender-cameras`, `blender-lighting` | |
| Rebuilding from reference images | `reference-to-3d`, `multiview-fit-loop` | `orthographic-registration`, `reference-analysis-validator` |
| Art direction, style guide, 2D art | `create-game-assets`, `game-visuals` | |

## Integration (L4): Godot side of assets
| Task | Primary | Support |
|---|---|---|
| GLB import, AnimationPlayer / AnimationTree wiring | `godot-animation` | `godot-3d-essentials` |
| Outline / toon shader (M4) | `godot-shaders`, `shader-programming` | `game-visuals` |
| Scene layout, lights, environment | `godot-3d-essentials` | `level-design` |
| HUD, menus | `game-ui-ux`, `godot-ui-control` | `orbital-hud-motion` |
| Audio | `godot-audio`, `audio-design` | |
| Save data | `save-systems`, `godot-resources` | |

## Web (L3)
| Task | Primary | Support |
|---|---|---|
| Export, presets, hosting errors | `godot-export` | |
| Browser playtest design, new plans | `web-game-playtest` | |
| Frame rate, draw calls, load size | `performance-optimization` | |
| Publishing | `itch-publish` | |

## Do NOT use for this project
- `godot-2d-movement`, `godot-tilemap`, `platformer`: this is a 3D lane brawler.
- `godot-csharp`: the project is GDScript only.
- `blender-export/references/unreal-export.md`: Godot uses GLB.
- `mcp__blender__*` tool instructions inside the Blender skills: there is no Blender MCP here. Use `blender -b --python <script>` (ADR 003).
