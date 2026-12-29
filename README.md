# Captain Commando — Godot 4.8 3D Practice Game

A tiny 3D practice game for **desktop and mobile web**. A capsule player runs and jumps on a flat ground plane, a follow camera tracks it, and an on-screen touch joystick and jump button work on phones.

| | |
|---|---|
| Engine | Godot 4.8 (stable) |
| Renderer | `gl_compatibility` (Compatibility, the only renderer available on Web) |
| Stretch | mode `canvas_items`, aspect `expand` |
| Web export | single-threaded, so it needs no special server headers |
| Language | GDScript (typed) |

---

## Controls

| Action | Keyboard | Touch / mouse |
|---|---|---|
| Move (left/right + lane depth) | `W A S D` or arrow keys | Drag on the **left half** of the screen (virtual joystick) |
| Attack (tap 3x for combo) | `J` or `X` | **HIT** circle, bottom right |
| Jump | `Space` | **JUMP** circle, above-left of HIT |

Hero "Asahi" (Japanese-style martial artist) through Lantern Street, a one-screen-at-a-time stage: walk right, the screen locks, oni and yokai walk in from both sides (at most 2 attack at once), clear them to get "GO >>", three fights, then a gate that says the stage is still in development. Hits 1-2 are jabs; hit 3 launches the enemy. Hit-stop freezes the game briefly on every hit. The HUD shows your HP and the last enemy hit; if you are defeated press HIT/J to retry. Design: see `docs/design-brief.md`.

- Joystick and jump can be used at the same time (multitouch).
- Mouse click-drag also drives the joystick on desktop (`emulate_touch_from_mouse`), which makes the touch UI testable without a phone.
- On the web build, **click the canvas once** so the browser gives it keyboard focus.

---

## Project layout

```
Captain Commando/
├─ project.godot            # project settings (renderer, stretch, main scene)
├─ export_presets.cfg       # "Web" export preset -> build/web/index.html
├─ icon.svg
├─ scenes/
│  ├─ main.tscn             # Node3D root: Ground, Sun, Hero, Camera, WorldEnv, TouchLayer, Stage, Hud
│  └─ hero_asahi / enemy (+ enemy_oni, _oni_blue, _karakasa, _kappa) / training_dummy .tscn
├─ scripts/
│  ├─ hero.gd               # brawler hero: lane move, jump, 3-hit combo, hit-stop (class_name Hero)
│  ├─ training_dummy.gd     # punching bag: HP, knockback, combo counter, respawn
│  ├─ follow_camera.gd      # side-view camera, follows on X
│  ├─ touch_controls.gd     # joystick + HIT + JUMP buttons (class_name TouchControls)
│  └─ debug/debug_bridge.gd # autoload: game state for tests/playtests (debug web builds only)
├─ docs/                    # design-brief.md, features/ (specs), art + playtest rubrics
├─ blender/
│  ├─ build_characters.py   # builds Asahi + Oni Grunt, exports GLB, renders previews
│  ├─ validate_asset.py     # asset gate: checks a GLB against assets/specs/<id>.json
│  └─ previews/*.png        # Blender preview renders (front, 3/4, side, back)
├─ assets/characters/       # hero_asahi.glb (hero), enemy_oni.glb (enemy)
├─ assets/specs/            # measurable budgets per asset (tris, height, bones, clips)
├─ tests/                   # headless Godot tests (unit/, asset/, framework/, tools/)
├─ tools/loop/              # verify gate, loop runner, hooks, browser playtests (not shipped)
├─ AGENTS.md / CLAUDE.md / LOOP.md   # AI operating manual + loop contract
├─ .ai-context/             # AI memory: skill map, decisions (ADRs), feature notes
├─ build/                   # web/, web-debug/, evidence/ (generated, safe to delete)
└─ .claude/                 # agents/, skills/ (loop-engineering, game-feature-flow), PRPs/
```

### Scene tree (`scenes/main.tscn`)
```
main (Node3D)
├─ Ground (StaticBody3D)  ── GroundMesh, GroundShape   140x1x60 box, top at y=0
├─ Sun (DirectionalLight3D)                             shadows on
├─ Hero (hero_asahi.tscn, hero.gd)      ── Shape, Visual/Model (GLB), Hitbox   capsule r=0.4 h=1.8
├─ Camera (Camera3D, follow_camera.gd)                  top-level, offset (0, 8, 9)
├─ WorldEnv (WorldEnvironment)                          procedural sky
└─ TouchLayer (CanvasLayer)
   └─ TouchControls (Control, touch_controls.gd)        full-rect overlay
```

---

## Requirements

- **Godot 4.8 stable** (editor binary). Found on this machine at `C:\Users\hans\AppData\Local\Programs\Godot\godot.exe`.
- **Web export templates for 4.8** (only needed to export). Installed at `%APPDATA%\Godot\export_templates\4.8.stable\`. If missing:
  - Editor → **Editor → Manage Export Templates → Download and Install**, or
  - download `Godot_v4.8-stable_export_templates.tpz` from the `godot-builds` GitHub releases (`4.8-stable`), unzip it, and copy `web_nothreads_release.zip`, `web_nothreads_debug.zip` and `version.txt` into the folder above. The folder name must be exactly `4.8.stable`.
- **Python 3** (or any static file server) to serve the web build locally.
- Optional: `cli-anything-godot` (see [CLI tooling](#cli-tooling)).

---

## Run it

### 1. In the Godot editor (fastest, desktop)

1. Open Godot 4.8 → **Import** → select `D:\code\Captain Commando\project.godot`.
2. Press **F5** (Run Project). The main scene starts automatically.
3. Use `F6` to run the currently open scene instead.

### 2. From the command line (desktop window, no editor)

```powershell
$g = "C:\Users\hans\AppData\Local\Programs\Godot\godot.exe"
& $g --path "D:\code\Captain Commando"            # run the game
& $g --path "D:\code\Captain Commando" --editor   # open the editor
```

### 3. Web build, local

Build (see [Export](#export-the-web-build)), then serve **over HTTP**. Opening `index.html` by double-click (`file://`) does **not** work in browsers.

```powershell
python -m http.server 8060 --directory "D:\code\Captain Commando\build\web"
```

Open <http://localhost:8060/index.html>.

Other servers work too, since single-threaded builds need no special headers:

```powershell
npx serve "D:\code\Captain Commando\build\web" -l 8060
# or Godot's own: Editor top-right "Remote Debug -> Run in Browser" (Debug menu)
```

Stop the server with `Ctrl+C`, or by process id if it runs hidden:
`Get-NetTCPConnection -LocalPort 8060 -State Listen | Select OwningProcess` then `Stop-Process -Id <pid>`.

### 4. On a phone (same Wi-Fi)

1. Serve on all interfaces:
   ```powershell
   python -m http.server 8060 --bind 0.0.0.0 --directory "D:\code\Captain Commando\build\web"
   ```
2. Find your PC's IPv4 address: `ipconfig` (e.g. `192.168.1.23`).
3. On the phone open `http://192.168.1.23:8060/index.html`.
4. If it does not load, allow Python through **Windows Defender Firewall** for **Private** networks.
5. Rotate to landscape for the best layout. Joystick = left half, JUMP = bottom right.

Tip: no phone handy? In Chrome/Edge press `Ctrl+Shift+M` (DevTools device toolbar) to emulate touch and rotation.

---

## Export the web build

Preset **Web** is already configured in `export_presets.cfg`:
output `build/web/index.html`, `thread_support=false`, `extensions_support=false`, ETC2/ASTC textures for mobile, canvas resize policy "adaptive", focus canvas on start.

### With the Godot CLI
```powershell
New-Item -ItemType Directory -Force "D:\code\Captain Commando\build\web" | Out-Null   # Godot won't create it
$g = "C:\Users\hans\AppData\Local\Programs\Godot\godot.exe"
& $g --headless --path "D:\code\Captain Commando" --export-release "Web" "build/web/index.html"
```
Use `--export-debug` instead for a build that logs script errors to the browser console.

### With cli-anything-godot
```powershell
cli-anything-godot --json -p "D:\code\Captain Commando" export build --preset Web --output "D:\code\Captain Commando\build\web\index.html"
```

### From the editor
**Project → Export… → Web → Export Project** (untick *Export With Debug* for release).

### Expected output (`build/web/`)
`index.html`, `index.js`, `index.wasm` (~32 MB), `index.pck`, `index.png`, `index.icon.png`, `index.apple-touch-icon.png`, `index.audio.worklet.js`, `index.audio.position.worklet.js`. There must be **no** `index.worker.js`; if there is, threading is on.

---

## Deploy to the internet

Everything in `build/web/` is static. Upload the **contents** of the folder (with `index.html` at the root).

| Host | How |
|---|---|
| **itch.io** | Zip the contents of `build/web` (so `index.html` is at the zip root) → new project → Kind: *HTML* → upload zip → tick *This file will be played in the browser*. Or use `butler push build/web user/game:html5`. |
| **GitHub Pages** | Push `build/web` contents to a `gh-pages` branch (or a `/docs` folder) → Settings → Pages. |
| **Netlify / Cloudflare Pages / Vercel** | Drag and drop the `build/web` folder, or point the project at it as the publish directory. |
| **Any static host / S3 / nginx** | Serve the files; make sure `.wasm` is sent as `application/wasm`. Enable gzip or brotli (the 32 MB wasm compresses to roughly a quarter of that). |

Because the build is single-threaded, you do **not** need `Cross-Origin-Opener-Policy` / `Cross-Origin-Embedder-Policy` headers. HTTPS is recommended for public hosting (and required for some mobile browser features).

---

## Customize

| Want to change | Where |
|---|---|
| Walk speed, jump, combo damage/timing/knockback/hit-stop | consts at top of `scripts/hero.gd` (`WALK_SPEED`, `JUMP_VELOCITY`, `ATTACKS` table) |
| Camera distance/angle/smoothness | `offset`, `follow_speed` exports on the Camera node, or defaults in `scripts/follow_camera.gd` |
| Joystick/jump size, margins, colors | consts at top of `scripts/touch_controls.gd` |
| Ground size/color, sun angle | `scenes/main.tscn` in the editor (select the node → Inspector) |
| Window size, stretch | Project Settings → Display → Window |
| Hide touch UI on desktop | in `touch_controls.gd` `_ready()`: `visible = DisplayServer.is_touchscreen_available()` (note: on desktop with mouse-emulation off, you lose click-testing) |
| Window title / name | Project Settings → Application → Config → Name |

After changing scripts or scenes, **re-export** and refresh the browser (hard refresh `Ctrl+F5` to bypass cache).

---

## Testing & AI development harness

Every change is verified by one command with a real exit code (0 PASS, 1 FAIL, 2 setup error):

```powershell
python tools/loop/verify_gate.py --tier fast      # compile + unit tests            (~1 s)
python tools/loop/verify_gate.py --tier code      # + import, smoke boot, log scan  (~4 s)
python tools/loop/verify_gate.py --tier asset     # Blender spec checks + Godot asset tests (~9 s)
python tools/loop/verify_gate.py --tier web       # web export + browser playtests (~40 s)
python tools/loop/verify_gate.py --tier full      # all of the above
python tools/loop/verify_gate.py --tier harness   # proves each checker still fails on bad input
```

Evidence (logs, screenshots, contact sheets, `summary.json`) goes to `build/evidence/<timestamp>-<tier>/`.

| Piece | Where |
|---|---|
| Godot tests (headless, `--fixed-fps 60`) | `tests/unit/`, `tests/asset/`, runner `tests/run_tests.gd` |
| Asset budgets per GLB | `assets/specs/*.json`, checked by `blender/validate_asset.py` |
| Browser playtests (Playwright + Edge) | `tools/loop/web/playtest.mjs`, plans in `tools/loop/web/plans/` |
| Game state for tests/agents (debug web builds) | `scripts/debug/debug_bridge.gd` → `window.__cc_state` |
| AI workflow: loops, budgets, stop rules | `LOOP.md`, `AGENTS.md`, `CLAUDE.md`, `tools/loop/run_loop.py` |
| Durable AI memory (skill map, ADRs, feature notes) | `.ai-context/` |
| Feature specs + review rubrics | `docs/features/`, `docs/art-rubric.md`, `docs/playtest-rubric.md` |

Setup on a new machine: `tools/loop/README.md`. With Claude Code: `/game-feature-flow` for a milestone,
`/loop-engineering` for a single bounded change.

---

## CLI tooling

Project was scaffolded with [`cli-anything-godot`](https://github.com/HKUDS/CLI-Anything). Handy commands (add `--json` for machine-readable output, use absolute paths):

```powershell
$p = "D:\code\Captain Commando"
cli-anything-godot --json engine status
cli-anything-godot --json -p $p project info
cli-anything-godot --json -p $p project scenes
cli-anything-godot --json -p $p scene read scenes/main.tscn
cli-anything-godot -p $p scene add-node scenes/main.tscn --name Crate --type StaticBody3D --parent .
cli-anything-godot -p $p script validate scripts/hero.gd
cli-anything-godot --json -p $p export presets
```

The CLI cannot set node properties or create export presets, so those are edited as text (`.tscn`, `export_presets.cfg`) or in the editor.

---

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `No export template found at the expected path` | Web templates missing or wrong version. Install 4.8 templates into `%APPDATA%\Godot\export_templates\4.8.stable\`. |
| `Can't open file for writing` on export | `build/web` folder doesn't exist. Create it first. |
| `Invalid export preset name` | Name is case/space sensitive: use `"Web"`. |
| Blank page / console error when opening `index.html` directly | `file://` doesn't work. Serve over HTTP (see above). |
| `SharedArrayBuffer` error | Thread support got turned on. Set Web preset **Thread Support** off, re-export. |
| Page stuck at loading bar | Large wasm still downloading/compiling (slow on phones). Check browser console; try hard refresh. |
| Keys do nothing in browser | Click the canvas to focus it. |
| Phone can't reach `http://<ip>:8060` | Server bound only to localhost (use `--bind 0.0.0.0`), different Wi-Fi/VLAN, or firewall blocks Python. |
| Joystick offset or in the wrong place after rotating | Reload the page; the overlay re-lays out from the viewport size. |
| Old version still shows after re-export | Browser cache. Hard refresh or open a private window. |
| `Could not find type "TouchControls"` from `script validate` | Global class cache not built yet. Run `godot --headless --path <proj> --import` once. |
| Player falls forever | Walked off the 40×40 ground; there are no edge walls yet (restart the scene). |

---

## Roadmap ideas
- Edge walls or a fall-reset plane.
- InputMap actions + rebinding, gamepad support.
- Collectibles / enemies, score HUD.
- PWA (installable, offline) via the Web preset's *Progressive Web App* option.
- CI job: `godot --headless --export-release "Web"` + deploy to GitHub Pages/itch.io.
