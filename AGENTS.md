# AGENTS.md: operating manual for AI agents

Captain Commando ("Oni Rush"): original Japanese-fantasy 3D lane brawler. **Godot 4.8 + GDScript**,
Compatibility renderer, single-threaded **web** export (desktop + mobile browsers). Characters are
built by **Blender 5.3** Python scripts and exported as GLB. Design: `docs/design-brief.md`.

Any agent (Claude Code, Codex, Cursor, …) follows this file. Loop rules: `LOOP.md`.

## 0. Before any task
1. Read `.ai-context/README.md`, then `.ai-context/skill-map.md`, and load the skills it names for the task.
2. Read the `.ai-context/features/*.md` and `decisions/*.md` for the code you will touch.
3. A feature or anything bigger than one loop goes through the **game-feature-flow** skill (spec first).
   A focused fix or change goes through the **loop-engineering** skill (one bounded loop).
4. Run `python tools/loop/verify_gate.py --tier fast` to see the starting state.

## 1. Commands (run from the repo root)

| Purpose | Command |
|---|---|
| Inner-loop check (~1 s) | `python tools/loop/verify_gate.py --tier fast` |
| Gameplay gate (~4 s) | `python tools/loop/verify_gate.py --tier code` |
| Asset gate (~9 s) | `python tools/loop/verify_gate.py --tier asset` |
| Web gate: export + browser (~190 s) | `python tools/loop/verify_gate.py --tier web` |
| Everything | `python tools/loop/verify_gate.py --tier full` |
| Branding scan (no retired names) | `python tools/loop/verify_gate.py --tier brand` |
| Prove the checkers can fail | `python tools/loop/verify_gate.py --tier harness` |
| Start / verify / finish a loop | `python tools/loop/run_loop.py start --loop L1 --goal "..."` · `verify` · `status` · `finish --commit` · `abort --reason "..."` |
| Run some tests | `godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- --suite unit --filter hero` |
| Compile check | `godot --headless --path . --script res://tests/tools/compile_check.gd -- res://scripts/hero.gd` |
| Rebuild characters | `blender -b --python blender/build_characters.py -- "<abs project dir>"` |
| Measure an asset | `blender -b --factory-startup --python blender/validate_asset.py -- --spec assets/specs/<id>.json --measure` |
| Play locally | `python -m http.server 8060 --directory build/web` → http://localhost:8060/index.html |

Tool paths: `tools/loop/toolchain.json` (override with `ONI_GODOT`, `ONI_BLENDER`, `ONI_NODE`).
Gate exit codes: **0 PASS, 1 FAIL, 2 setup error.** Loop runner adds **3 STOP** (iteration cap: escalate).
Evidence for every run: `build/evidence/<timestamp>-<tier>/` (logs, `summary.json`, screenshots, contact sheets).

## 2. Repository map

| Path | What | Owner loop |
|---|---|---|
| `scripts/*.gd` | gameplay (`hero.gd`, `training_dummy.gd`, `follow_camera.gd`, `touch_controls.gd`) | L1 |
| `scripts/debug/debug_bridge.gd` | autoload exposing state to tests/playtests (ADR 006) | LH |
| `scenes/*.tscn` | `main`, `hero_asahi`, `enemy_oni`, `training_dummy` | L1 / L4 |
| `tests/unit/`, `tests/asset/` | Godot test suites (extend `TestCase`) | L1 / L2 |
| `tests/framework/`, `tests/run_tests.gd`, `tests/tools/` | test runner, error capture, compile check | LH |
| `blender/` | build + validate scripts, `.blend`, previews (`.gdignore`d) | L2 |
| `assets/characters/*.glb`, `assets/specs/*.json` | generated models + their budgets | L2 |
| `export_presets.cfg` | Web preset | L3 |
| `tools/loop/` | gate, loop runner, hooks, web playtest (`.gdignore`d) | LH |
| `.github/` | CI, Pages deploy, issue templates | LH |
| `docs/` | design brief, feature specs, rubrics | spec step |
| `.ai-context/` | durable memory: skill map, ADRs, feature notes | every loop |

## 3. Coding rules
- **GDScript:** static types everywhere (`var x: int`, `-> void`), `class_name` for shared types,
  named constants for tuning (no magic numbers), functions < 50 lines, early returns, tabs.
  Signals for "something happened", direct calls for "do this". Read the skill before using a new API.
- **New observable entity:** `add_to_group(&"debug_state")` + read-only `get_debug_state() -> Dictionary` (ADR 006).
- **Scenes:** edit `.tscn` text carefully; exported node refs need `node_paths=PackedStringArray(...)`
  on the node header. Don't hand-write `uid=`; Godot regenerates it.
- **Assets:** change the Blender build script, never the GLB (ADR 003). Update the spec first when
  adding bones/animations so the gate turns red, then build until green.
- **Python (harness):** stdlib only in `tools/loop/` (Pillow only via the venv), type hints, no
  bare `except`, `[SETUP]` + exit 2 for harness problems.
- **Tests:** red first. Test through the real scene and the `TouchControls` input path. Every test ends
  with `return true`. Use `physics_frames()` / `wait_until()`; never `OS.delay_msec` or real-time sleeps.
- Original work only: no names, characters, art, music or levels from existing games.

## 4. Never do
- Never edit `tools/loop/fixtures/` or loosen a test, budget or playtest step to get a PASS.
- Never call a loop done without gate exit 0 **and** the reviewer step (LOOP.md section 5).
- Never touch files outside the loop's action surface. Stop and re-plan instead.
- Never commit `build/`, `.loop/`, `.godot/`, `tools/loop/.venv/`, `tools/loop/web/node_modules/`.
- Never push, deploy or publish without explicit human approval.
- Never use `mcp__blender__*` instructions from Blender skills: there is no Blender MCP here.
  Use headless `blender -b --python`.

## 5. Gotchas that cost time before
- Godot exits 0 even after `SCRIPT ERROR`; trust only the gate (it captures errors and scans logs).
- Godot errors inside `_initialize()` before `quit()` hang the process; the gate's timeouts report exit 124.
- `class_name` types are unknown until `godot --headless --import` has run once (the gate does it).
- Hero input buffer is a single bool: press once per combo step in tests/plans.
- Headless browser FPS (~5) is software rendering, not a performance result.
- Web keyboard needs canvas focus (`{"focus": true}` in plans).

## 6. Setup on a fresh clone
See `tools/loop/README.md` (npm install for Playwright, Python venv, Godot web templates).
