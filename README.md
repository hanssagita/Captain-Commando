# Oni Rush *(repo: Captain-Commando)*

An open-source, original **Japanese-fantasy 3D lane brawler** built with **Godot 4.8** and **Blender 5.3** — playable directly in **desktop and mobile browsers** with zero installs.

[![Play Now](https://img.shields.io/badge/Play%20Now-GitHub%20Pages-e63946?style=for-the-badge)](https://hanssagita.github.io/Captain-Commando/)
[![CI](https://github.com/hanssagita/Captain-Commando/actions/workflows/ci.yml/badge.svg)](https://github.com/hanssagita/Captain-Commando/actions/workflows/ci.yml)
[![Deploy Pages](https://github.com/hanssagita/Captain-Commando/actions/workflows/deploy-pages.yml/badge.svg)](https://github.com/hanssagita/Captain-Commando/actions/workflows/deploy-pages.yml)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

<p align="center">
  <img src="blender/previews/lineup_three_quarter.png" alt="Asahi and Red Oni 3D character lineup rendered from Blender" width="720" />
</p>

> **Note on naming & originality:** The repository and Godot project config currently use `Captain-Commando` / `Captain Commando`, while the game's working title is **Oni Rush**. All characters, models, stages, and code are **100% original**, inspired by public Japanese folklore (oni, kappa, karakasa, haori, hachimaki, kanabo). See [`docs/design-brief.md`](docs/design-brief.md) for the vision.

---

## Play in Your Browser

**Live demo:** <https://hanssagita.github.io/Captain-Commando/>

- Works on **desktop** (click the canvas once to give it keyboard focus) and **mobile** (rotate to **landscape** for the best layout).
- Single-threaded WebGL2 (`gl_compatibility`) export — no special server headers (`COOP`/`COEP`) required.
- Found a bug or have gameplay feedback? Open a **[Playtest Feedback](https://github.com/hanssagita/Captain-Commando/issues/new?template=playtest_feedback.yml)** issue!

### Controls

| Action | Keyboard | Touch / Mouse |
|---|---|---|
| Move (left/right + lane depth) | `W A S D` or Arrow keys | Drag on the **left half** of the screen (virtual joystick) |
| Attack (tap 3× for combo) | `J` or `X` | **HIT** button, bottom right |
| Jump | `Space` | **JUMP** button, above-left of HIT |
| Retry (when defeated) | `J` or `X` | **HIT** button |

- Virtual joystick and jump/attack buttons support **multitouch** on phones and tablets.
- Desktop mouse dragging also drives the joystick (`emulate_touch_from_mouse`) so touch UI is testable without a phone.

---

## What's Playable Today (Lantern Street Slice)

Walk down **Lantern Street**, a dusk-lit lane stage featuring:

- **Hero — Asahi:** lane movement (`X` + `Z`), jumping, 3-hit combo (jab → jab → launcher), brief hit-stop on impact, HP, defeat & retry flow.
- **Three locked combat encounters:** the camera locks at each fight zone until the wave is cleared, then flashes **GO >>**.
- **2-slot enemy aggro AI:** enemies approach, telegraph windups, attack, take knockback/launch, knock down, and wake up — with at most 2 attacking at once.
- **Stage dressing & end gate:** cobblestone street, shopfronts, paper lanterns, and a torii gate marking the end of the current slice (`STAGE 1 - STILL IN DEVELOPMENT`).

### Character Roster

| Asahi (Hero) | Red Oni | Blue Oni | Karakasa | Kappa |
| :---: | :---: | :---: | :---: | :---: |
| <img src="blender/previews/asahi_front.png" width="130" alt="Asahi" /> | <img src="blender/previews/oni_front.png" width="130" alt="Red Oni" /> | <img src="blender/previews/oni_blue_front.png" width="130" alt="Blue Oni" /> | <img src="blender/previews/karakasa_front.png" width="130" alt="Karakasa" /> | <img src="blender/previews/kappa_front.png" width="130" alt="Kappa" /> |
| Fast martial artist, 3-hit combo | Heavy kanabo brawler | Faster oni variant | Umbrella yokai hopper | Grappler yokai |

All character models are generated procedurally by Python scripts in [`blender/`](blender/) and exported to GLB with measurable budgets in [`assets/specs/`](assets/specs/).

---

## Tech Stack

| Layer | Technology |
|---|---|
| Engine | **Godot 4.8** (`gl_compatibility` renderer, canvas expand stretch) |
| Language | **GDScript** (strictly typed) |
| 3D Pipeline | **Blender 5.3** headless Python scripts → `.glb` |
| Web Export | Single-threaded WebAssembly (`.wasm` + `.pck`, ~31.7 MB uncompressed) |
| Testing & CI | Headless Godot unit/asset runner + Playwright browser playtests on **GitHub Actions** |
| Hosting | **GitHub Pages** (auto-deployed from `main`) |

---

## Quick Start (Local Development)

Pick the setup level that matches what you want to work on:

| Goal | Tools Needed |
|---|---|
| Just play or report feedback | Any modern desktop/mobile browser ([live link](https://hanssagita.github.io/Captain-Commando/)) |
| Edit gameplay, scenes, HUD, or run unit tests | **Godot 4.8** (optional: Python 3.12 for the gate script) |
| Edit or add 3D characters | **Blender 5.3** + **Godot 4.8** |
| Export web builds or run browser playtests | **Godot 4.8** + **4.8 Web export templates** + **Node.js 22+** |

### 1. Clone and Run in Godot

```bash
git clone https://github.com/hanssagita/Captain-Commando.git
cd Captain-Commando
```

Open **Godot 4.8** → **Import** → select `project.godot` → press **F5** to play.

From the command line (assuming `godot` is on your `PATH`):

```bash
godot --path . --import   # first time only: builds global class_name cache
godot --path .            # run the game
```

### 2. Run the Automated Checks

Every check returns a real exit code (`0` PASS, `1` FAIL, `2` setup error) and saves logs/screenshots under `build/evidence/`.
Override tool paths anytime with environment variables: `ONI_GODOT`, `ONI_BLENDER`, `ONI_NODE`, `ONI_WEB_CHANNEL`, `ONI_PYTHON_VENV`.

```bash
# Gameplay checks (no Blender or Node required)
python3 tools/loop/verify_gate.py --tier fast    # compile check + unit tests (~1 s)
python3 tools/loop/verify_gate.py --tier code    # + import, smoke boot, log scan (~4 s)

# 3D asset budget checks (requires Blender 5.3)
python3 tools/loop/verify_gate.py --tier asset

# Web export + Playwright browser playtests (requires Godot Web templates + Node 22+)
cd tools/loop/web && npm ci && cd ../../..
python3 tools/loop/verify_gate.py --tier web     # set ONI_WEB_CHANNEL=chromium on Linux/macOS

# Full suite / harness negative-fixture self-test
python3 tools/loop/verify_gate.py --tier full
python3 tools/loop/verify_gate.py --tier harness
```

### 3. Export & Serve the Web Build Locally

1. Install **Godot 4.8 Web export templates** (`Editor → Manage Export Templates → Download and Install`).
2. Export using the preconfigured `Web` preset:

```bash
mkdir -p build/web
godot --headless --path . --export-release "Web" "build/web/index.html"
python3 -m http.server 8060 --directory build/web
```

3. Open <http://localhost:8060/index.html> (double-clicking `index.html` over `file://` won't work in browsers).
4. To test on a phone over the same Wi-Fi, pass `--bind 0.0.0.0` and open `http://<your-pc-ip>:8060/index.html`.

### 4. Rebuild 3D Characters from Blender

```bash
blender -b --python blender/build_characters.py -- "$(pwd)"
```

---

## Project Layout

```text
Captain-Commando/
├── .github/
│   ├── actions/setup-godot/    # Reusable composite action (Godot 4.8 + Web templates cache)
│   ├── workflows/
│   │   ├── ci.yml              # Tiered CI gate: code, asset, web playtests, harness self-test
│   │   └── deploy-pages.yml    # Builds release Web export and deploys to GitHub Pages
│   ├── ISSUE_TEMPLATE/         # Bug report, feature request, and playtest feedback forms
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── dependabot.yml          # Weekly updates for Actions and Playwright deps
├── assets/
│   ├── characters/             # Exported .glb character models
│   └── specs/                  # Measurable asset budgets (tris, height, bones, clips)
├── blender/                    # Procedural Blender 5.3 build scripts, validator, previews
├── docs/                       # Design brief, feature specs, art & playtest rubrics
├── scenes/                     # Godot scenes (main, hero_asahi, enemies, training_dummy)
├── scripts/                    # Typed GDScript gameplay, AI, stage flow, HUD, touch UI
├── tests/                      # Headless Godot unit, asset, and selftest suites
├── tools/loop/                 # Verification gate, loop runner, Playwright browser tests
├── .ai-context/                # Durable project memory: ADRs, feature notes, skill map
├── AGENTS.md / LOOP.md         # Engineering workflow & AI-assistant guidelines
├── CONTRIBUTING.md             # How to contribute
└── export_presets.cfg          # Single-threaded Web export preset
```

---

## Troubleshooting

| Symptom | Cause / Fix |
|---|---|
| `No export template found` | Install Godot `4.8.stable` export templates via the Editor or GitHub Releases. |
| `Could not find type "TouchControls"` | Run `godot --headless --path . --import` once to rebuild the `class_name` cache. |
| Blank page opening `index.html` directly | Serve over HTTP (`python3 -m http.server 8060 --directory build/web`). |
| `SharedArrayBuffer` error on web | Keep **Thread Support** disabled in `export_presets.cfg` (`variant/thread_support=false`). |
| Keys don't respond in browser | Click the game canvas once to focus it. |
| Old build still loads after update | Hard-refresh (`Ctrl+F5` / `Cmd+Shift+R`) or open an incognito window. |

---

## Roadmap & Ways to Contribute

This project is actively looking for contributors across **code, 3D art, shaders, audio, UI, and playtesting**. Check out [`docs/design-brief.md`](docs/design-brief.md) and open issues for ideas:

- **Character Rigs & Animations (M2b / M3):** Rig Asahi and enemies in Blender (`idle`, `walk`, `combo 1–3`, `jump`, `hurt`, `KO`).
- **Toon Outline Shader & Polish (M4):** Web-friendly inverted-hull or post-process outline shader + visual cues for encounter locks.
- **Audio & SFX:** Retro-inspired hit impacts, footsteps, enemy telegraphs, and original Japanese-fantasy stage music.
- **Mobile & HUD Polish:** Narrow/portrait viewport layout tweaks, front-lane camera framing, and attack-button overlap improvements.
- **Gameplay Expansion (M5):** Pickups (food/coins), dash & jump attacks, more enemies/bosses, additional heroes & stages, PWA offline support.

Read **[CONTRIBUTING.md](CONTRIBUTING.md)** before opening your first pull request, and please review our **[Code of Conduct](CODE_OF_CONDUCT.md)**.

---

## License

Released under the **[MIT License](LICENSE)** — Copyright © 2026 `hanssagita`.
