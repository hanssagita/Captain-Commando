# Contributing to Oni Rush (`Captain-Commando`)

Thank you for your interest in contributing! Whether you are fixing a bug, tuning combat feel, sculpting a new yokai in Blender, adding sound effects, or sharing playtest notes, your help is welcome.

---

## Ways You Can Help

- **Gameplay & Systems (GDScript):** Combat combos, enemy AI, pickups, camera framing, edge walls/fall reset, gamepad support, audio integration.
- **3D Art & Animation (Blender 5.3):** Rigging and animating Asahi and enemies, improving silhouettes/props, new original characters and Lantern Street dressing.
- **Visual Polish & Shaders:** Toon shading and outlines compatible with Godot's `gl_compatibility` WebGL2 renderer.
- **UI & Mobile UX:** Touch control comfort, responsive HUD layouts for narrow/portrait screens, clearer encounter-lock cues.
- **Playtesting & Docs:** Testing the [live GitHub Pages build](https://hanssagita.github.io/Captain-Commando/) on desktop or mobile and filing a [playtest feedback issue](https://github.com/hanssagita/Captain-Commando/issues/new?template=playtest_feedback.yml).

---

## Original Content Policy

Everything committed to this repository must be **original work** (or properly licensed CC0 / MIT-compatible assets with attribution recorded in your PR). Public Japanese folklore (oni, kappa, karakasa, tengu, torii gates, lanterns) is welcome inspiration — **do not** use names, characters, sprites, models, music, or level layouts from existing commercial games.

---

## Development Setup

### Prerequisites

- **Git**
- **Godot 4.8 (stable)** — required for gameplay, scene, and test work.
- **Python 3.12+** — runs the verification gate (`tools/loop/verify_gate.py`).
- **Blender 5.3** *(only for `blender/` and `assets/` changes)*.
- **Node.js 22+ & Godot 4.8 Web export templates** *(only for web export and Playwright browser playtests)*.

### Tool Path Overrides

By default, `tools/loop/toolchain.json` points to Windows install locations, and falls back to tools found on your `PATH`. On Linux, macOS, or custom installs you can override paths with environment variables:

| Variable | Purpose | Example |
|---|---|---|
| `ONI_GODOT` | Godot 4.8 executable | `/usr/local/bin/godot` |
| `ONI_BLENDER` | Blender 5.3 executable | `/usr/bin/blender` |
| `ONI_NODE` | Node.js executable | `/usr/bin/node` |
| `ONI_WEB_CHANNEL` | Playwright browser channel (`msedge`, `chrome`, `chromium`) | `chromium` |
| `ONI_PYTHON_VENV` | Python executable with `Pillow` + `numpy` for contact sheets | `tools/loop/.venv/bin/python` |

### First-Time Setup

```bash
git clone https://github.com/hanssagita/Captain-Commando.git
cd Captain-Commando

# Build Godot's global class_name cache
godot --headless --path . --import

# Optional: browser playtest dependencies (required only for --tier web / --tier harness)
cd tools/loop/web
npm ci
npx playwright install --with-deps chromium   # skip if Edge/Chrome is installed
cd ../../..
```

---

## Engineering & Asset Guidelines

### GDScript (`scripts/`, `scenes/`, `tests/`)
- Use **static types everywhere** (`var x: int = 0`, `func foo() -> void:`), `class_name` for shared types, tabs for indentation, and named constants for tuning values (no magic numbers).
- Keep functions short (`< 50` lines) with early returns.
- Use **signals** for "something happened" and direct method calls for "do this".
- Keep the project compatible with **Godot 4.8 `gl_compatibility`** and **single-threaded Web export** (`variant/thread_support=false`).
- Do **not** hand-edit `uid=` values in `.tscn` files; Godot regenerates them.
- Any new observable gameplay entity should join `&"debug_state"` and expose a read-only `get_debug_state() -> Dictionary` (see `.ai-context/decisions/006-debug-bridge-state-protocol.md`).

### 3D Assets (`blender/`, `assets/`)
- Edit the **Blender Python build script** (`blender/build_characters.py`), **never** the exported `.glb` directly.
- When adding bones, clips, or new characters, update `assets/specs/<id>.json` first, rebuild the `.glb` and preview renders, then verify with `--tier asset`.
- Keep geometry and texture budgets lean so the web build stays fast on mobile devices.

### Testing & Verification Discipline
- Write or update headless tests in `tests/unit/` or `tests/asset/` (extend `TestCase`, return `true`, use `physics_frames()` / `wait_until()` — never real-time sleeps).
- **Never** edit `tools/loop/fixtures/` or loosen tests, spec budgets, or playtest plans just to force CI to pass.
- Do **not** commit generated folders: `build/`, `.godot/`, `.loop/`, `tools/loop/.venv/`, `tools/loop/web/node_modules/`.

---

## Running Verification Locally

Run the gate tier matching your changes before pushing:

```bash
python3 tools/loop/verify_gate.py --tier fast     # compile + unit tests (~1 s)
python3 tools/loop/verify_gate.py --tier code     # + import, smoke boot, log scan (~4 s)
python3 tools/loop/verify_gate.py --tier asset    # Blender specs + previews + asset tests
ONI_WEB_CHANNEL=chromium python3 tools/loop/verify_gate.py --tier web
python3 tools/loop/verify_gate.py --tier harness  # negative-fixture self-test (required for tools/loop/ edits)
```

Exit codes: `0` = PASS, `1` = FAIL, `2` = missing tool / setup error.

---

## Pull Request Workflow

1. Fork the repository and create a branch from `main` (e.g. `feat/audio-sfx`, `fix/camera-edge-framing`).
2. Keep PRs focused on a single feature or fix.
3. Run the relevant `verify_gate.py` tier locally.
4. Use [Conventional Commits](https://www.conventionalcommits.org/) style for commit titles, for example:
   - `feat(gameplay): add food pickup healing`
   - `feat(asset): add tengu yokai enemy model`
   - `fix(ui): adjust HUD banner width on narrow phones`
   - `docs: clarify Linux setup instructions`
   - `chore(ci): update Godot cache key`
5. Open a PR filling out the checklist in the PR template, and include screenshots or short clips for visual/UI/3D changes.
6. Wait for the **CI Status** check to pass and address review comments.

---

## Using AI Coding Assistants

This repository includes structured instructions and durable memory for AI coding tools in [`AGENTS.md`](AGENTS.md), [`LOOP.md`](LOOP.md), and [`.ai-context/`](.ai-context/). If you use an AI assistant to help write a PR, please have it follow those guidelines, and always review and test the generated changes yourself before submitting.

---

## Code of Conduct

By participating, you agree to uphold our [Code of Conduct](CODE_OF_CONDUCT.md).
