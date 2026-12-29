# Plan: Godot 4.8 3D Practice Game (Desktop + Mobile Web)

## Summary
New Godot 4.8 project in `D:\code\Captain Commando`, scaffolded with `cli-anything-godot --json` (absolute paths). Compatibility renderer, `canvas_items`+`expand` stretch, single-threaded Web export preset. One `main.tscn` (Node3D): ground, sun, capsule `CharacterBody3D` player (WASD/arrows + touch joystick/jump overlay), follow camera. Export to `build/web/index.html`, serve over local HTTP.

## User Story
As a hobbyist game dev, I want a tiny 3D playable that runs in desktop and phone browsers, so that I have a working practice base for Captain Commando.

## Problem → Solution
Empty folder → runnable Godot project + web build served at `http://localhost:8060/index.html`.

## Metadata
- **Complexity**: Small-Medium (~8 files, ~150 lines GDScript/tscn, 1 big one-time download)
- **Source PRD**: N/A
- **PRD Phase**: N/A
- **Estimated Files**: project.godot, icon.svg, export_presets.cfg, scenes/main.tscn, scripts/{player,follow_camera,touch_controls}.gd

---

## UX Design

### Before
N/A — empty folder.

### After
```
Desktop                          Phone (landscape)
┌──────────────────────┐         ┌────────────────────────────┐
│     ┌─capsule─┐      │         │                            │
│  ───┴─────────┴───   │         │  (◉)  joystick   [JUMP]    │
│     flat ground      │         │  left half       right     │
│  WASD/arrows, Space  │         │                            │
└──────────────────────┘         └────────────────────────────┘
```

### Interaction Changes
| Touchpoint | Before | After | Notes |
|---|---|---|---|
| Move | none | WASD / arrows / left-half touch joystick | world-axis relative (camera angle fixed) |
| Jump | none | Space / right-side touch circle | optional extra, tiny |
| Camera | none | smooth follow, fixed offset | no rotation |

---

## Environment Findings (already verified)

| Item | Finding |
|---|---|
| CLI | `cli-anything-godot.exe` at `C:\Users\hans\AppData\Local\Programs\Python\Python312\Scripts` |
| Godot | `4.8.stable.official.6b1d9928d`, `C:\Users\hans\AppData\Local\Programs\Godot\godot.exe` (CLI finds it) |
| Python | 3.12.10 (use for local web server) |
| **Export templates** | `%APPDATA%\Godot\export_templates\` is **EMPTY** → export fails until 4.8 Web templates installed (Task 1) |
| CLI gaps | CLI has only `project create`, `scene create/read/add-node`, `script run/inline/validate`, `export presets/build`. **No** preset creation, no node-property or resource editing → hand-write `export_presets.cfg` and edit `.tscn` text |

## External Documentation

| Topic | Source | Key Takeaway |
|---|---|---|
| Web export | docs.godotengine.org → Exporting for the Web | Compatibility renderer is the only Web renderer. Single-thread (`thread_support=false`) needs no COOP/COEP headers, works on any static server. Must be served over HTTP(S), `file://` fails (wasm/fetch). |
| Export templates | github.com/godotengine/godot-builds releases → `4.8-stable` → `Godot_v4.8-stable_export_templates.tpz` | `.tpz` is a zip; contains `templates/web_nothreads_release.zip`, `web_nothreads_debug.zip`, `version.txt`. Verify exact URL/name exists. |
| Touch | Godot docs → InputEventScreenTouch/Drag | Handle by `index` for multitouch (joystick + jump together). |

---

## Patterns to Mirror
Greenfield — no codebase patterns. Conventions to adopt (Godot style guide):
- Files/dirs: `snake_case` (`player.gd`, `main.tscn`); nodes: `PascalCase`; vars/funcs: `snake_case`; constants `UPPER_SNAKE`.
- Typed GDScript (`var speed: float = 6.0`).
- No logging needed; use `push_warning` only for real misconfig.

---

## Files to Change

| File | Action | Justification |
|---|---|---|
| `project.godot` | CREATE (via CLI) + UPDATE | renderer, stretch, main scene, touch emulation |
| `icon.svg` | CREATE (CLI default) | export icon |
| `export_presets.cfg` | CREATE (hand) | Web preset |
| `scenes/main.tscn` | CREATE (CLI) + UPDATE (hand) | world |
| `scripts/player.gd` | CREATE | movement |
| `scripts/follow_camera.gd` | CREATE | camera follow |
| `scripts/touch_controls.gd` | CREATE | joystick + jump overlay |
| `build/web/*` | CREATE (export) | output |

## NOT Building
- Combat, enemies, levels, audio, menus, save data, PWA/offline, threaded export, HTTPS/CI deploy, camera rotation, tests framework (GUT).

---

## Step-by-Step Tasks

### Task 1: Install Web export templates (blocker)
- **ACTION**: Get 4.8-stable templates into `%APPDATA%\Godot\export_templates\4.8.stable\`.
- **IMPLEMENT**: Easiest: open Godot editor → *Editor → Manage Export Templates → Download and Install*. Scripted alt: download `Godot_v4.8-stable_export_templates.tpz` into a NEW empty temp dir (scratchpad), unzip, copy only `templates\version.txt`, `web_nothreads_release.zip`, `web_nothreads_debug.zip` (plus `web_dlink_*` not needed) into `%APPDATA%\Godot\export_templates\4.8.stable\`.
- **GOTCHA**: Folder name must be exactly `4.8.stable`. File is large (~1 GB) — only extract web files. Untrusted download: extract in its own dir, do not run anything from it.
- **VALIDATE**: `Get-ChildItem $env:APPDATA\Godot\export_templates\4.8.stable` lists `web_nothreads_release.zip`.

### Task 2: Create project
- **ACTION**: `cli-anything-godot --json project create "D:\code\Captain Commando" --name "Captain Commando"`
- **GOTCHA**: Folder already exists with only `.claude/` — if CLI refuses non-empty dir, run `godot --headless --path ... ` after hand-writing `project.godot`. Quote path (has space).
- **VALIDATE**: `cli-anything-godot --json -p "D:\code\Captain Commando" project info` → name set.

### Task 3: Configure project.godot
- **ACTION**: Edit `project.godot` to contain:
```ini
config_version=5

[application]
config/name="Captain Commando"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.8", "GL Compatibility")
config/icon="res://icon.svg"

[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[input_devices]
pointing/emulate_touch_from_mouse=true

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
```
- **GOTCHA**: Keep `config/features` 4.8 tag consistent with CLI-generated one. `import_etc2_astc=true` needed for mobile web textures. `emulate_touch_from_mouse` lets desktop mouse test the joystick.
- **VALIDATE**: `godot --headless --path "D:\code\Captain Commando" --import --quit` → no errors.

### Task 4: Create scene skeleton with CLI
- **ACTION**:
```
cli-anything-godot --json -p "D:\code\Captain Commando" scene create scenes/main.tscn --root-type Node3D
... scene add-node scenes/main.tscn --name Ground --type StaticBody3D --parent .
... --name GroundMesh --type MeshInstance3D --parent Ground
... --name GroundShape --type CollisionShape3D --parent Ground
... --name Sun --type DirectionalLight3D --parent .
... --name Player --type CharacterBody3D --parent .
... --name PlayerMesh --type MeshInstance3D --parent Player
... --name PlayerShape --type CollisionShape3D --parent Player
... --name Camera --type Camera3D --parent .
... --name TouchControls --type CanvasLayer --parent .
... --name Joystick --type Control --parent TouchControls   # optional: single Control child
```
- **GOTCHA**: `--parent` is path relative to root (`.` root, `Ground`, `Player`). CLI can't set properties/resources → Task 5.
- **VALIDATE**: `scene read scenes/main.tscn` shows all nodes.

### Task 5: Hand-edit `scenes/main.tscn` (resources + properties)
- **IMPLEMENT**: add `ext_resource` for 3 scripts and `sub_resource`s, set node props:
  - `BoxShape3D` size `(40, 1, 40)`; ground at `position (0,-0.5,0)`. `BoxMesh` same size + `StandardMaterial3D` albedo green-grey. (Box, not PlaneMesh, so the collider matches.)
  - `CapsuleShape3D` (radius 0.4, height 1.8) + `CapsuleMesh` (same); Player `position (0,1,0)`, `script = player.gd`; PlayerMesh/PlayerShape inherit same transform (origin 0).
  - Sun: `rotation_degrees (-50,-30,0)`, `shadow_enabled = true`.
  - Camera: `top_level = true`, `script = follow_camera.gd`, `target` NodePath to `../Player`, `current = true`.
  - `WorldEnvironment` (optional): `Environment` bg_mode sky/color + ambient light so shadows are not pitch black. Add `ProceduralSkyMaterial` sky — works in Compatibility.
  - TouchControls Control: full-rect anchors (`layout_mode=3`, `anchors_preset=15`), `script = touch_controls.gd`, `mouse_filter = 2` (ignore) not needed since handled via `_input`.
- **GOTCHA**: `.tscn` uses `[gd_scene load_steps=N format=3]` — wrong `load_steps` only warns. IDs of sub_resources must be unique strings. Don't give ext_resource scripts `uid=` (omit, Godot adds on first import).
- **VALIDATE**: `godot --headless --path ... --quit-after 5` runs with no parse errors; `scene read` still parses.

### Task 6: `scripts/player.gd`
```gdscript
extends CharacterBody3D

const SPEED: float = 6.0
const JUMP_VELOCITY: float = 5.0
const TURN_RATE: float = 12.0

@export var touch_controls: Node  # has `move_vector: Vector2`, `jump_pressed: bool`
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var input_vec := _keyboard_vector()
	if touch_controls:
		input_vec += touch_controls.move_vector
	input_vec = input_vec.limit_length(1.0)
	velocity.x = input_vec.x * SPEED
	velocity.z = input_vec.y * SPEED
	if _jump_requested() and is_on_floor():
		velocity.y = JUMP_VELOCITY
	if input_vec.length() > 0.1:
		var target_yaw := atan2(-input_vec.x, -input_vec.y)
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_RATE * delta)
	move_and_slide()

func _keyboard_vector() -> Vector2:
	var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) \
		- int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) \
		- int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	return Vector2(x, y)

func _jump_requested() -> bool:
	return Input.is_physical_key_pressed(KEY_SPACE) or (touch_controls != null and touch_controls.jump_pressed)
```
- **MIRROR**: Godot default 3D CharacterBody template.
- **GOTCHA**: Physical keys avoid needing InputMap entries (keeps `project.godot` hand-edit minimal; works for AZERTY too). Web: click canvas first for keyboard focus (`focus_canvas_on_start=true`). Wire `touch_controls` export in tscn (`touch_controls = NodePath("../TouchControls/Joystick")` style).
- **VALIDATE**: `cli-anything-godot -p ... script validate scripts/player.gd` OK.

### Task 7: `scripts/follow_camera.gd`
```gdscript
extends Camera3D

@export var target: Node3D
@export var offset: Vector3 = Vector3(0, 8, 9)
@export var follow_speed: float = 6.0

func _ready() -> void:
	top_level = true
	if target:
		global_position = target.global_position + offset
		look_at(target.global_position)

func _process(delta: float) -> void:
	if target == null:
		return
	var desired := target.global_position + offset
	global_position = global_position.lerp(desired, clampf(follow_speed * delta, 0.0, 1.0))
	look_at(target.global_position)
```
- **VALIDATE**: `script validate`.

### Task 8: `scripts/touch_controls.gd` (joystick + jump, drawn in `_draw`)
- **IMPLEMENT**: `extends Control`; exposes `var move_vector := Vector2.ZERO`, `var jump_pressed := false`. In `_input(event)`:
  - `InputEventScreenTouch` pressed: if `event.position.x < size.x * 0.5` and no joystick finger → `_stick_index = event.index`, `_stick_origin = event.position`; elif inside jump circle (right-bottom, radius 70) → `_jump_index = event.index`, `jump_pressed = true`. Released: clear matching index, zero vector/flag.
  - `InputEventScreenDrag` with `index == _stick_index`: `move_vector = ((event.position - _stick_origin) / STICK_RADIUS).limit_length(1.0)`.
  - `_draw()`: base circle at `_stick_origin` (default bottom-left when idle, ~ `(140, size.y-140)`), knob offset by `move_vector*STICK_RADIUS`; jump circle at `(size.x-120, size.y-120)` + "JUMP" label via `ThemeDB.fallback_font`. Call `queue_redraw()` on change.
  - Optional: hide overlay on desktop → show only if `DisplayServer.is_touchscreen_available()` or `OS.has_feature("web_android")/("web_ios")`; keep visible while testing (mouse emulation) — simplest: always visible.
- **GOTCHA**: Use viewport coordinates (events arrive in canvas-space already scaled by stretch). With `expand`, `size` of full-rect Control tracks the real viewport so anchors keep buttons at corners. `mouse_filter = IGNORE` to not swallow nothing, since using `_input`. Call `get_viewport().set_input_as_handled()` only when consumed.
- **VALIDATE**: `script validate`; manual test (Task 12).

### Task 9: Write `export_presets.cfg`
```ini
[preset.0]

name="Web"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/web/index.html"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
```
- **GOTCHA**: Key list is from 4.3–4.4 era; 4.8 may add keys — missing keys fall back to defaults, but **verify `variant/thread_support=false` is honored**: open project once in editor (Project → Export) and confirm Threads unchecked, or `godot --headless --export-debug Web` and check output has no `.worker.js` (thread build only). `for_mobile=true` so ETC2/ASTC works on phones.
- **VALIDATE**: `cli-anything-godot --json -p "D:\code\Captain Commando" export presets` → lists `Web`.

### Task 10: Import + smoke run
- **ACTION**: `godot --headless --path "D:\code\Captain Commando" --import`, then `--quit-after 120` (runs main scene headless).
- **VALIDATE**: exit code 0, no `SCRIPT ERROR`/`ERROR:` lines.

### Task 11: Export web build
- **ACTION**: `cli-anything-godot --json -p "D:\code\Captain Commando" export build --preset Web --output "D:\code\Captain Commando\build\web\index.html"`
- **GOTCHA**: `build\web` dir must exist (`New-Item -ItemType Directory -Force`) — Godot won't create nested dirs reliably. CLI `--output` semantic (relative vs absolute) unverified → absolute used; fall back to raw `godot --headless --path ... --export-release "Web" "build/web/index.html"` if CLI errors. Release export fine since templates installed; use `--export-debug` while debugging.
- **VALIDATE**: `build/web/` has `index.html`, `index.js`, `index.pck`, `index.wasm`, `index.png`, `index.audio.worklet.js` (+ `index.audio.position.worklet.js`), and **no** `index.worker.js`.

### Task 12: Serve + manual test
- **ACTION**: `python -m http.server 8060 --directory "D:\code\Captain Commando\build\web"` (run in background; stop it by PID when done) → open `http://localhost:8060/index.html`.
- **Phone**: same Wi-Fi, `http://<PC-LAN-IP>:8060/index.html` (`ipconfig`; allow Python through Windows Firewall on private network). Or Chrome DevTools device toolbar (Ctrl+Shift+M) to test touch + rotation.
- **Manual checklist**:
  - [ ] Page loads, capsule on ground, shadows visible
  - [ ] WASD and arrows move; Space jumps; capsule can't fall off-world quickly (40×40 ground edge → add invisible walls? out of scope, mention only)
  - [ ] Camera follows smoothly
  - [ ] Touch joystick moves; jump circle works simultaneously (multitouch)
  - [ ] Resize/rotate window: overlay stays at corners, no letterbox bars (`expand`)
  - [ ] Browser console: no errors

---

## Testing Strategy
Practice project → no unit-test framework. Validation = headless script validation, headless smoke run, successful export, manual browser checklist above.

### Edge Cases Checklist
- [ ] Diagonal input not faster than cardinal (`limit_length(1.0)`)
- [ ] Keyboard + touch combined stays ≤ 1.0
- [ ] Finger lifted off-screen / touch cancelled clears vector (also handle `InputEventScreenTouch` pressed=false for index)
- [ ] Browser tab unfocus while key held (Godot web handles blur → keys released)
- [ ] Safari iOS: requires user gesture before audio (no audio in scope) — fine

---

## Validation Commands
```powershell
# Scripts
cli-anything-godot -p "D:\code\Captain Commando" script validate scripts/player.gd
cli-anything-godot -p "D:\code\Captain Commando" script validate scripts/follow_camera.gd
cli-anything-godot -p "D:\code\Captain Commando" script validate scripts/touch_controls.gd
# Project / scene / preset
cli-anything-godot --json -p "D:\code\Captain Commando" scene read scenes/main.tscn
cli-anything-godot --json -p "D:\code\Captain Commando" export presets
# Smoke
& "C:\Users\hans\AppData\Local\Programs\Godot\godot.exe" --headless --path "D:\code\Captain Commando" --import
& "C:\Users\hans\AppData\Local\Programs\Godot\godot.exe" --headless --path "D:\code\Captain Commando" --quit-after 120
# Export
cli-anything-godot --json -p "D:\code\Captain Commando" export build --preset Web --output "D:\code\Captain Commando\build\web\index.html"
Get-ChildItem "D:\code\Captain Commando\build\web"
```
EXPECT: all exit 0, no `ERROR`/`SCRIPT ERROR`, expected files in `build/web`.

## Acceptance Criteria
- [ ] `project.godot` uses `gl_compatibility`, stretch `canvas_items` + `expand`
- [ ] `export_presets.cfg` Web preset, `thread_support=false`, path `build/web/index.html`
- [ ] Main scene Node3D w/ ground, directional light, capsule CharacterBody3D, follow camera, touch overlay
- [ ] Web build exported, loads at `http://localhost:8060/index.html`
- [ ] Controls work on keyboard and touch

## Completion Checklist
- [ ] Typed GDScript, snake_case files
- [ ] No magic numbers (constants/exports)
- [ ] Only the CLI-gap files hand-edited
- [ ] Local server process stopped after test

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Export templates missing (confirmed empty) | Certain | Blocks export | Task 1 first |
| 4.8 `.tpz` URL/name differs | Med | Task 1 delay | Use editor *Manage Export Templates* |
| Hand-written preset keys outdated for 4.8 | Med | Thread/other option wrong | Verify in editor Export dialog / no `.worker.js` |
| CLI `project create` rejects non-empty dir | Low | Minor | Hand-write `project.godot`, then `--import` |
| CLI `export --output` path semantics | Low | Minor | Fall back to raw `godot --export-release` |
| Hand-edited tscn typo | Med | Scene won't load | `scene read` + headless run after each edit |
| Touch coords off under `expand` | Low | Joystick misplaced | Use Control `size`/anchors, test in DevTools device mode |
| `file://` open shows blank/CORS error | Certain if tried | Confusion | Always use the HTTP server |

## Notes
- Mouse-as-touch emulation lets desktop click-drag test the joystick.
- Future: add walls/edge fall reset, InputMap actions, PWA, itch.io upload.
