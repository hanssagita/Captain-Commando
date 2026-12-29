# Plan: Lantern Street — first playable stage slice (Oni Rush)

## Summary
Turn the current "hero vs one punching bag" scene into a small but complete stage: one street ("Lantern Street"),
three screen-locked encounters against four oni/yokai types (existing Oni Grunt + three new originals: **Blue Oni**,
**Karakasa**, **Kappa**), enemies that approach and hit back, hero HP + game over/retry, a HUD, and a
"STILL IN DEVELOPMENT" wall when the player keeps walking right after the last fight.
Everything is original Oni Rush content (Japanese-folklore monsters, own designs, own layout). Nothing is copied
from any existing arcade game.

## User Story
As a player (desktop or phone browser), I want to fight through one short street of waves and reach the end,
so that I can tell the core brawler loop is fun and playable before more stages are built.

## Problem → Solution
Today: hero can punch an immortal, passive Oni that respawns; no enemy offense, no hero HP, no goal, no camera lock,
no HUD (M3/M4 not started) → Playable slice: walk → lock → fight 2–4 enemies → "GO →" → repeat ×3 → end sign.

## Metadata
- **Complexity**: XL (split into ~18 bounded loops; see Tickets)
- **Source PRD**: N/A
- **PRD Phase**: N/A (covers design-brief M3 + first half of M4: enemy AI, screen locks, stage slice)
- **Estimated Files**: ~14 new scripts/resources/scenes + 3 Blender specs/GLBs + 7 new test files + edits to 6 files

---

## UX Design

### Before
```
[Hero]                [Oni (stands still, respawns)]      camera follows hero forever, nothing happens
```
### After
```
 HERO ████████░░ x1                          ENEMY NAME ██████░░   <- HUD (last enemy hit)
 ┌──────────────────────────── street ────────────────────────────┐
 │  walk → [LOCK at x=10] fight 2 oni → [GO →] → [LOCK x=26] 3 yokai → [GO →] → [LOCK x=42] 4 enemies →
 │  [GO →] → walk to torii gate x=54 → banner "STAGE 1 · STILL IN DEVELOPMENT — more coming soon"
 └─────────────────────────────────────────────────────────────────┘
 Hero dies → "DEFEATED — tap / press J to retry" → stage reloads
```
### Interaction Changes
| Touchpoint | Before | After | Notes |
|---|---|---|---|
| Walking right | endless | camera + hero stop at lock x until encounter cleared | camera lock, hero x-limits |
| Enemy | passive dummy | approaches, telegraphs (lean + yellow flash), attacks, staggers, knocked down, KO + disappears | max 2 attackers at once |
| Hero | immortal | 100 HP, hurt stagger, 0.8 s i-frames, death → retry | |
| End | none | in-development banner at the torii gate | wall at x=57 |
| Mobile | same buttons | same buttons; tap anywhere to retry | no new controls |

---

## Mandatory Reading

| Priority | File | Lines | Why |
|---|---|---|---|
| P0 | `AGENTS.md`, `LOOP.md`, `.claude/skills/game-feature-flow/SKILL.md` | all | process: spec → tickets → bounded loops; diff budgets |
| P0 | `scripts/hero.gd` | 1-201 | state machine, `take_hit` contract (`_check_hits` L120-128), hitbox/hurtbox layers |
| P0 | `scripts/training_dummy.gd` | 1-102 | `take_hit` signature, flash overlay, squash, `get_debug_state`, `_home` gotcha |
| P0 | `scenes/enemy_oni.tscn` | all | enemy scene anatomy (Shape, Visual/Model 90° basis, Hurtbox layer 4, Label) |
| P0 | `scenes/main.tscn` | all | Hero/Camera/TouchLayer wiring, `node_paths` syntax, Ground 120×60 |
| P0 | `scripts/follow_camera.gd` | 1-29 | add `min_x`/`max_x` here |
| P0 | `scripts/debug/debug_bridge.gd` + `.ai-context/decisions/006-*.md` | all | debug_state providers keyed by **node name** |
| P1 | `tests/framework/test_case.gd`, `tests/unit/test_training_dummy.gd`, `test_camera_and_bridge.gd` | all | test style, `spawn()`, `physics_frames`, `wait_until` |
| P1 | `blender/build_characters.py` | 15-110 (Builder), 243-322 (`build_oni`), 324-419 | primitive builder API + export + previews |
| P1 | `assets/specs/enemy_oni.json`, `tests/asset/test_assets.gd` | all | spec fields the asset gate enforces |
| P1 | `tools/loop/web/README.md`, `plans/smoke.json`, `touch.json`, `toolchain.json` | all | playtest step ops, plan registration, loop budgets |
| P2 | `docs/design-brief.md`, `docs/art-rubric.md`, `docs/playtest-rubric.md`, `docs/features/_TEMPLATE.md` | all | art direction, scoring |
| P2 | `.ai-context/features/*.md`, `decisions/003,004,005,007` | all | gotchas already paid for |

## External Documentation
No web research needed — only Godot 4.8 features already used in this repo (CharacterBody3D, Area3D, Resource,
signals, groups, CanvasLayer/Control). Load skills (see Skills) instead of searching.

---

## Patterns to Mirror

### NAMING_CONVENTION
```gdscript
// SOURCE: scripts/hero.gd:1-24
class_name Hero
extends CharacterBody3D
const WALK_SPEED: float = 5.0
const ATTACKS: Array = [ {"windup": 0.08, "active": 0.10, ...} ]
@export var touch_controls: TouchControls
var _attack_time: float = 0.0          # private = leading underscore
@onready var _hitbox: Area3D = $Hitbox
```
Static types everywhere, SCREAMING_CASE constants, tabs, `## doc` comments, functions < 50 lines, early returns.

### HIT_CONTRACT (the one interface every damageable thing implements)
```gdscript
// SOURCE: scripts/hero.gd:120-128 (caller) and scripts/training_dummy.gd:42 (callee)
for area: Area3D in _hitbox.get_overlapping_areas():
    var victim: Node = area.get_parent()
    if victim == self or _hit_targets.has(victim) or not victim.has_method("take_hit"): continue
    victim.take_hit(int(data["damage"]), Vector3(facing, 0.0, 0.0), float(data["knockback"]), float(data["launch"]))
func take_hit(damage: int, direction: Vector3, knockback: float, launch: float) -> void:
```
Enemies attack the hero through the SAME signature. Hero gets a `Hurtbox` Area3D on **layer 8**; enemy attack
`Hitbox` Area3D uses **mask 8**. Existing: enemy `Hurtbox` layer 4, hero `Hitbox` mask 4.

### STATE_MACHINE
```gdscript
// SOURCE: scripts/hero.gd:7, 57-61
enum State { FREE, ATTACK }
match state:
    State.FREE: _update_free(attack_just_pressed)
    State.ATTACK: _update_attack(delta, attack_just_pressed)
```
Extend with `HURT`, `DEAD` (hero) and `APPROACH, WINDUP, ACTIVE, RECOVER, HURT, DOWN, DEAD` (enemy).

### DEBUG_STATE
```gdscript
// SOURCE: scripts/training_dummy.gd:30-31, 100-102 ; scripts/debug/debug_bridge.gd:52-54
add_to_group(&"debug_state")
func get_debug_state() -> Dictionary:   # read-only, plain values
    return {"x": position.x, "y": position.y, "health": health, "combo": combo, "ko": health == 0}
# DebugBridge keys the snapshot by String(node.name)  → every spawned enemy needs a UNIQUE explicit name.
```

### FLASH_AND_SQUASH (reuse for enemy hurt feedback)
```gdscript
// SOURCE: scripts/training_dummy.gd:33-38, 66-69
_overlay = StandardMaterial3D.new(); _overlay.transparency = TRANSPARENCY_ALPHA; _overlay.shading_mode = SHADING_MODE_UNSHADED
for node: Node in _visual.find_children("*", "MeshInstance3D", true, false): (node as MeshInstance3D).material_overlay = _overlay
_visual.scale = _visual.scale.lerp(Vector3.ONE, clampf(SQUASH_RECOVERY * delta, 0.0, 1.0))
```
Windup telegraph = same overlay with a yellow colour; hit flash = existing red.

### SCENE_WIRING
```
// SOURCE: scenes/main.tscn:44-46, 51-56   (exported node refs need node_paths on the node header; no hand-written uid=)
[node name="Hero" parent="." instance=ExtResource("1_hero") node_paths=PackedStringArray("touch_controls")]
touch_controls = NodePath("../TouchLayer/TouchControls")
```

### TEST_STRUCTURE
```gdscript
// SOURCE: tests/unit/test_training_dummy.gd:1-27, 42-46
extends TestCase
func before_each() -> void:
    ... add floor StaticBody3D, dummy = spawn(SCENE) as TrainingDummy, dummy.position = Vector3(0, 0.9, 0)
    await wait_until(func() -> bool: return dummy.is_on_floor(), 60)
func test_combo_resets_after_window() -> bool:
    dummy.take_hit(1, Vector3.RIGHT, 0.0, 0.0)
    await physics_frames(int(TrainingDummy.COMBO_WINDOW / FRAME) + 10)
    assert_eq(dummy.combo, 0, "combo reset after window")
    return true            # EVERY test ends with return true; no OS.delay_msec / real sleeps
```

### ASSET_BUILD
```python
# SOURCE: blender/build_characters.py:55-110 (Builder.box/cone/rod/sphere/dome/torus), 243 build_oni(), 324 export_glb(builder, filename)
# Palette constants at L134-152 (ONI_RED, IVORY, GOLD, TIGER, MANE ...). Characters face -Y, feet at z=0, ~2 m tall.
# main() builds → export_glb → previews (render_view) → saves characters.blend.
```

### ASSET_SPEC
```json
// SOURCE: assets/specs/enemy_oni.json
{"id": "enemy_oni", "role": "enemy", "glb": "assets/characters/enemy_oni.glb", "source": "blender/build_characters.py",
 "godot_scene": "scenes/enemy_oni.tscn", "max_tris": 7500, "height_m": [2.0, 2.6], "feet_z_tolerance": 0.03,
 "center_tolerance_m": 0.25, "max_mesh_objects": 90, "max_materials": 16, "max_file_kb": 1024,
 "required_bones": [], "required_animations": [], "previews": ["blender/previews/oni_front.png", ...]}
```

### PLAYTEST_PLAN
```json
// SOURCE: tools/loop/web/plans/smoke.json
{"viewport": [1280, 720], "minFps": 0, "steps": [{"focus": true},
  {"until": {"path": "Hero.on_floor", "op": "==", "value": true}}, {"capture": "01_boot"},
  {"down": "KeyD"}, {"until": {"path": "Hero.x", "op": ">", "value": 0.5}, "timeoutMs": 6000}, {"up": "KeyD"},
  {"hold": ["KeyJ", 70]}, {"wait": 120}, ...]}
```

---

## Design (architecture)

**Approach**: data-driven, single `Enemy` script + `EnemyStats` Resource per type (YAGNI: no per-type subclasses),
one `StageManager` node that owns encounters/camera lock/end zone, one `Hud`. Gameplay is group-based (no new autoload).

**Alternatives rejected**
- Per-enemy subclasses / behaviour trees: overkill for 4 types that differ only in numbers + one lunge/hop flag. (`game-ai` skill: small FSM is enough.)
- Rigging/animating enemies first (M2b/M3 art): big, blocks gameplay. Enemies use **procedural poses** (lean, squash, hop bob, tint) like the dummy does today.
- Reusing `TrainingDummy` as the enemy: it respawns and never acts. Keep it untouched for its tests; new `Enemy` has same `take_hit` contract.
- Debug cheat hooks to skip fights in the web test: breaks "never loosen". Only a debug-web `?stage_start=N` teleport (no invulnerability, no auto-kill).

### Roster (all original; per `docs/design-brief.md` ideas)
| Id | Look (Blender, primitives) | Role | HP | Speed | Attack | Dmg |
|---|---|---|---|---|---|---|
| `oni` (exists) | red oni, kanabo | slow heavy | 60 | 1.8 | overhead club, windup 0.55, reach 1.6 | 14 |
| `oni_blue` (new) | recolour of oni: blue skin, darker mane, no club studs gold→steel; ≈10 % smaller | fast | 45 | 3.2 | double jab, windup 0.25 | 8 |
| `karakasa` (new) | one-legged paper umbrella yokai: umbrella canopy body, one big eye, long tongue, single geta leg | hopper/diver | 30 | 3.6 (hop bob) | hop-dive lunge, windup 0.35, `lunge_speed` 7 | 7 |
| `kappa` (new) | green, bowl-head with water dish, beak, shell on back, crouched | mid grappler/lunger | 55 | 2.6 | crouch (windup 0.45) then shoulder lunge `lunge_speed` 6, long recovery 0.7 (punishable) | 10 |
Hero 100 HP; hero attack damage 8/9/16 → grunt dies in ~2 combos (health numbers are starting values to tune in the L1 loops, not magic: they live in `.tres`).

### Stage layout (units = metres, X is the stage axis, hero starts x=-3)
| Beat | Trigger / lock x | Spawns (side R/L, delay s) |
|---|---|---|
| Walk-in | start → 10 | none (shows camera + lanterns) |
| E1 | 10 | oni R 0 · oni L 2.5 |
| GO → | after E1 clear | camera unlocks, prompt "GO →" blinks |
| E2 | 26 | karakasa R 0 · karakasa L 0.5 · kappa R 4 |
| E3 | 42 | oni_blue R 0 · kappa L 1 · oni R 5 · karakasa L 6 |
| End zone | torii gate x=54, hero `x_max=57` | banner "STILL IN DEVELOPMENT" |
Spawn x = lock_x ± 13 (camera half-width: fov 50, distance ≈ 11.8 → 9.8 m at 16:9, 11.9 m at 19.5:9, 7.3 m at 4:3).
Hero arena x-limits during a lock = lock_x ± 7 (fits 4:3). Max 2 enemies in `attacking` group at once; max 4 alive.

### NOT Building
- Rig/animation clips, M2b/M3 skeletal work, outline shader, audio, music.
- Boss, grabs/throws, jump attack, special move, pickups/food/props, score, lives/continues, 2P, high scores.
- Multiple stages/levels, menus, title screen, save data, settings, pause menu.
- Copying any existing game's characters, art, layouts or text.
- Harness changes beyond registering the new plan + feature-note paths (separate LH ticket).

---

## Files to Change

| File | Action | Justification |
|---|---|---|
| `scripts/follow_camera.gd` | UPDATE | `min_x`/`max_x` clamp for locks |
| `scripts/hero.gd`, `scenes/hero_asahi.tscn` | UPDATE | health, `take_hit`, HURT/DEAD, i-frames, `x_min/x_max`, `Hurtbox` layer 8, debug state fields |
| `scripts/enemy_stats.gd` | CREATE | `class_name EnemyStats extends Resource` |
| `resources/enemies/{oni,oni_blue,karakasa,kappa}.tres` | CREATE | per-type numbers |
| `scripts/enemy.gd` | CREATE | `class_name Enemy` FSM, attack slots, KO |
| `scenes/enemy_oni.tscn` | UPDATE | switch script `training_dummy.gd` → `enemy.gd` + stats + attack Hitbox; rename root `Enemy` |
| `scenes/enemy_oni_blue.tscn`, `enemy_karakasa.tscn`, `enemy_kappa.tscn` | CREATE | wrappers like `enemy_oni.tscn` |
| `scripts/stage_manager.gd`, `scripts/encounter_data.gd` | CREATE | encounters, spawn, lock, GO, end zone, game over |
| `scripts/hud.gd`, `scenes/hud.tscn` | CREATE | HP bars, GO prompt, banners, retry |
| `scenes/stage_lantern_street.tscn` | CREATE | street dressing (greybox: shopfronts, paper lanterns, torii gate, backdrop) |
| `scenes/main.tscn` | UPDATE | drop static Oni; add StageManager, Hud, stage dressing; widen Ground to 140 |
| `blender/build_characters.py` (+ `blender/build_enemies.py` if >200 lines) | UPDATE/CREATE | merge-by-material pass, 3 new builders, previews |
| `assets/specs/{enemy_oni_blue,enemy_karakasa,enemy_kappa}.json` (+ tighten `enemy_oni.json`) | CREATE/UPDATE | budgets, previews |
| `assets/characters/*.glb`, `blender/previews/*.png` | GENERATED | never hand-edit (ADR 003) |
| `tests/unit/test_{camera_lock,hero_health,enemy_ai,enemy_attack,stage_manager,hud}.gd` | CREATE | red-first tests |
| `tests/unit/test_camera_and_bridge.gd` | UPDATE | `Oni` snapshot key → `Stage` provider + `Hero` (same coverage) |
| `tools/loop/web/plans/{smoke,touch}.json` | UPDATE | probe `Stage.*`/`Enemy_1.health` instead of `Oni.health` |
| `tools/loop/web/plans/stage.json`, `tools/loop/toolchain.json` | CREATE/UPDATE | full-stage playtest, register plan + `feature_notes` (LH ticket) |
| `.ai-context/features/{enemy-ai,stage-flow,hud,roster-assets}.md`, ADRs 008-010, `docs/features/lantern-street.md`, `docs/design-brief.md` | CREATE/UPDATE | promote knowledge |

---

## Step-by-Step Tasks (= loop tickets)

Every L1/L4 ticket: write/extend the failing test FIRST (red), then the smallest change, then
`python tools/loop/run_loop.py verify`, then `godot-reviewer`. L2: update spec first (red), build until green, then
`asset-evaluator` ≥ 7 + human art OK. **Diff budgets include test files** (L1 150, L2 200, L4 150 text lines;
`.md`, binaries, `.uid`, `.import` excluded) so tickets are small on purpose. Start each with
`python tools/loop/run_loop.py start --loop <L> --goal "<sentence>"`.

### T1 (L1) Camera bounds + hero X limits
- **ACTION**: `follow_camera.gd` clamps focus X to `[min_x, max_x]` (default ±INF); `hero.gd` gets `x_min`/`x_max` (default ±INF) clamped after `move_and_slide()` next to the Z clamp (L64).
- **MIRROR**: `position.z = clampf(position.z, -LANE_HALF_DEPTH, LANE_HALF_DEPTH)` (hero.gd:64); camera test style (`test_camera_follows_hero_on_x`).
- **GOTCHA**: camera runs in `_process` and lerps; assert with tolerance after 90 frames like the existing test. `min_x == max_x` = full lock.
- **VALIDATE**: new `test_camera_lock.gd::{test_camera_stops_at_max_x, test_hero_stops_at_x_max}`; `verify_gate --tier code`.

### T2 (L1) Hero health, hurt, death
- **ACTION**: `MAX_HEALTH=100`, `health`, `signal died`, `signal health_changed(current, max)`, `take_hit()` (damage, knockback, brief HURT state 0.25 s cancels attack, `IFRAME_TIME=0.8` ignores further hits, launch → airborne), `State.DEAD` (input ignored, falls over). Add `Hurtbox` Area3D (layer 8, mask 0, monitoring false) to `hero_asahi.tscn` mirroring the dummy's hurtbox. Debug state + `health`, `iframes`.
- **MIRROR**: `training_dummy.gd:42-55` take_hit + flash; HURT/DEAD in `match state` (hero.gd:57).
- **GOTCHA**: hero Hitbox mask is 4 and Hurtbox layer 8 — they must not see each other; `_check_hits` skips `victim == self`. Reset `_attack_buffered` and `_hit_targets` when hurt. Hit-stop `Engine.time_scale` must still reset (test runner resets it).
- **VALIDATE**: `test_hero_health.gd`: hit reduces HP and enters HURT; second hit inside i-frames ignored; hit during attack cancels combo; 0 HP → DEAD + `died` emitted once + no movement; existing `test_hero.gd` still green (hero must stay at 100 HP when nothing attacks).

### T3 (L1) EnemyStats + Enemy skeleton (move, face, hurt, KO)
- **ACTION**: `enemy_stats.gd` (fields: `display_name, max_health, move_speed, stun_time, attack_range, windup, active, recovery, cooldown, damage, knockback, reach, lunge_speed, hop`), `resources/enemies/*.tres` (oni first; others in T5), `enemy.gd`: `APPROACH` toward the nearest node in group `hero` (add `add_to_group(&"hero")` in `hero.gd` `_ready`), keep Z aligned, face the hero, `take_hit()` same contract → flash/squash/knockback → `HURT` (stun_time) → `DEAD`: tip over 0.8 s then `queue_free()`; `signal defeated(enemy)`; `signal damaged(enemy)` (HUD). `get_debug_state`: `x,y,health,state,kind`.
- **MIRROR**: all of `training_dummy.gd` (flash, squash, label), FSM from `hero.gd`. Lane clamp `Hero.LANE_HALF_DEPTH`.
- **GOTCHA**: `get_node_or_null` the hero each frame is wasteful → cache + re-resolve if freed. Never rely on node name for hero. Unique name set by spawner (`Enemy_1`..) BEFORE `add_child` (DebugBridge key + auto-rename). Remove the label HP text clutter: keep Label3D only for debugging, hidden in release (HUD shows bars).
- **VALIDATE**: `test_enemy_ai.gd`: walks toward hero (distance shrinks ≥ 1 m in 1 s), faces hero, hit damages + enters HURT, health 0 → `defeated` emitted once and node freed, hits ignored when DEAD, stats `.tres` loads with sane ranges.

### T4 (L1) Enemy attacks + attack slots
- **ACTION**: states `WINDUP → ACTIVE → RECOVER`; attack `Hitbox` Area3D (mask 8) enabled only in ACTIVE, sized from `reach`; calls `hero.take_hit(damage, dir, knockback, 0)` once per attack; `lunge_speed` adds forward velocity in ACTIVE; windup telegraph = lean back + yellow overlay; only starts windup if `get_tree().get_nodes_in_group(&"attacking").size() < MAX_ATTACKERS (2)` and cooldown elapsed, else idles at `HOLD_DISTANCE` 3.0 m (strafes slowly on Z); joins group `attacking` for WINDUP..RECOVER, leaves on hurt/dead/free.
- **MIRROR**: hero `ATTACKS` timing table + `_check_hits` + `_hit_targets` once-per-swing guard (hero.gd:20-24, 120-128).
- **GOTCHA**: HURT must cancel an in-progress attack (leave `attacking` group, disable hitbox) or slots leak and the stage deadlocks. `queue_free` also leaves the group automatically. Hit-stop slows `_process`, not `Time.get_ticks`: use `delta` timers only.
- **VALIDATE**: `test_enemy_attack.gd`: hero takes damage only after windup elapses; hitbox ignores a hero out of range; a hit during WINDUP cancels (hero unharmed); 4 enemies around hero for 4 s never exceed 2 in `attacking` (sample every frame); hero i-frames stop double hits.

### T5 (L1) Knockdown + type tuning
- **ACTION**: `launch > 0` → `DOWN` (airborne, lands, lies 0.6 s, wake-up invulnerable 0.4 s) — prevents infinite juggle; hero 3rd hit launches (existing `launch: 5.0`). Fill `.tres` for `oni_blue`, `karakasa` (hop = sine bob on `Visual.position.y`), `kappa`.
- **GOTCHA**: DOWN ignores further hits only during wake-up window; KO from a launcher goes straight to DEAD.
- **VALIDATE**: `test_enemy_ai.gd` additions: launcher → DOWN then APPROACH; hit during wake-up invuln ignored; every `.tres` loads (`load("res://resources/enemies/%s.tres")`) with `max_health > 0`.

### T6 (L2) Asset prep: merge-by-material + tighter budgets
- **ACTION**: add `merge_by_material(builder)` in `build_characters.py` (join mesh parts sharing a material before export); apply to Asahi + Oni; tighten `max_mesh_objects` to ≤ 20 in both specs FIRST (gate red), rebuild until green; refresh previews.
- **WHY**: 70–84 mesh objects per character = 70+ draw calls (`character-pipeline.md`). 4 enemies + hero would be ~400 calls on mobile web.
- **GOTCHA**: tightening a budget is allowed; do not loosen. Preview PNGs must be newer than the GLB. Check silhouette unchanged on the contact sheet.
- **VALIDATE**: `verify_gate --tier asset`; `asset-evaluator` ≥ 7; tri counts unchanged ±2 %.

### T7 (L2) Blue Oni (recolour variant) · T8 (L2) Karakasa · T9 (L2) Kappa
- **ACTION**: for each: write `assets/specs/enemy_<id>.json` (copy of `enemy_oni.json`; height 1.6–2.4, `max_mesh_objects` ≤ 20, `max_tris` ≤ 6000, 3 previews) → red → add `build_<id>()` (Blue Oni = `build_oni(palette)` parameterised; Karakasa/Kappa new, primitives only, `merge_by_material` before export) → `export_glb(..., "enemy_<id>.glb")` → previews `<id>_{front,side,back}.png` → green. If `build_characters.py` would grow past ~600 lines, put new builders in `blender/build_enemies.py` and import shared helpers instead of duplicating.
- **PALETTE**: blue oni `#3a63c8` skin / `#2a3f8a` shade; karakasa canopy vermilion `#c8352b` with ivory ribs `#efe4c0`, single yellow eye; kappa green `#4f9d62` / shell `#2f6b45` / dish pale `#d9e8c4` / beak `#e2b13c`. Heroes stay indigo/white; enemies saturated (design brief).
- **GOTCHA**: characters face −Y in Blender; feet at z=0; origin centred (spec `center_tolerance_m`). Karakasa is one-legged: keep feet z=0 and centre of mass inside the tolerance. No Blender MCP: `blender -b --python blender/build_characters.py -- "D:/code/Captain Commando"`.
- **VALIDATE**: `verify_gate --tier asset` (Blender validator + Godot `test_assets.gd` auto-discovers the new spec); contact sheet in `build/evidence/<run>/contact_<id>.png`; `asset-evaluator` ≥ 7 on `docs/art-rubric.md`; **HUMAN art gate** after T7–T9 (silhouettes distinct from each other at 1/4 scale).

### T10 (L4) Enemy scenes + retrofit Oni
- **ACTION**: switch `enemy_oni.tscn` to `enemy.gd` + `oni.tres` + `Hitbox` (mask 8); create `enemy_oni_blue/karakasa/kappa.tscn` copying `enemy_oni.tscn` (capsule/hurtbox sized per model, `Visual/Model` 90° basis as the Oni). Keep `training_dummy.tscn` for tests.
- **MIRROR**: `enemy_oni.tscn:13-40`. Do not hand-write `uid=`.
- **GOTCHA**: `Model` transform has `-1.0` Y offset because the capsule centre is at 1.0 m; recheck per model height. Wrapper scene path must match the spec `godot_scene` (asset test loads it).
- **VALIDATE**: `verify_gate --tier full`; test instantiating all four scenes and calling `take_hit`.

### T11 (L1) StageManager core
- **ACTION**: `encounter_data.gd` (`class_name EncounterData`: `lock_x`, `spawns: Array[Dictionary]` of `{scene, side, delay}`) built in code as constants `ENCOUNTERS` inside `stage_manager.gd` (no editor resources, YAGNI). `StageManager` (Node, exports `hero`, `camera`): when `hero.x >= lock_x` → lock (camera `min_x=max_x=lock_x`, hero limits `lock_x ± 7`) → spawn per delay at `lock_x ± 13` with names `Enemy_<n>` and fixed `position.y`, set position BEFORE `add_child` → count alive via `defeated` → all spawned and 0 alive → unlock and emit `encounter_cleared(index)`. Debug provider `Stage`: `encounter, locked, alive, spawned, phase`.
- **GOTCHA**: do not use `_process` timers that run during hit-stop assumptions; use `delta`. Use explicit Callable disconnects if the manager is freed on retry.
- **VALIDATE**: `test_stage_manager.gd`: no lock before trigger; lock at trigger sets camera/hero limits; spawns appear ≥ 11 m from camera centre; after killing all (call `take_hit` with big damage) unlock + signal; names unique.

### T12 (L1) End zone, GO prompt, game over, retry, `?stage_start`
- **ACTION**: after the last clear, `phase = ADVANCE`; GO prompt on after each clear until hero passes `lock_x + 4`; `END_X = 54` trigger → phase `END` + banner text constants ("STAGE 1 · STILL IN DEVELOPMENT — more coming soon"); hero `x_max = 57`; hero `died` → phase `GAME_OVER` → retry on J/X/Space/touch tap → `Engine.time_scale = 1.0`, `get_tree().reload_current_scene()`. Debug-only (web + debug build) `?stage_start=N` via `JavaScriptBridge.eval("new URLSearchParams(location.search).get('stage_start')")` teleports hero/camera to encounter N − 3 m (same guards as `DebugBridge`, ADR 008 documents it; no invulnerability, no auto-kill).
- **GOTCHA**: `JavaScriptBridge` only exists on web; guard with `OS.has_feature("web") and OS.is_debug_build()`. Reload on `died`: reset hit-stop first.
- **VALIDATE**: tests for each phase transition, hero death → GAME_OVER → retry resets health/phase; `Hero.x` never exceeds 57.

### T13 (L1) HUD
- **ACTION**: `hud.tscn` (CanvasLayer under main, layer above TouchLayer? — place BELOW `TouchLayer` so buttons stay on top) + `hud.gd`: hero HP bar (top-left), "last hit enemy" name + bar (top-right, hides 2 s after last damage), centre prompts: "GO →" (blink), end banner, "DEFEATED — tap / press J to retry". Control nodes with `mouse_filter = IGNORE`, StyleBoxFlat in code (no textures). Subscribes to `hero.health_changed`, `Enemy.damaged`, stage signals. Debug provider `Hud`: `go_visible, banner, hero_bar, enemy_bar`.
- **MIRROR**: `touch_controls.gd` (plain Control, constants for colours/margins) and `.ai-context/features/touch-controls.md`.
- **GOTCHA**: fonts must be readable at 1280×720 and on a 360 px-tall phone; anchor with percentages, not pixel coords. HUD must not intercept touches meant for the joystick (mouse_filter).
- **VALIDATE**: `test_hud.gd` (bars follow signals, prompts toggle) + playtest-evaluator criterion 1 (readability).

### T14 (L4) Wire main + migrate old probes
- **ACTION**: `main.tscn`: remove static `Oni`, add `Stage` (StageManager, `node_paths` to Hero/Camera), `Hud`, widen Ground to `140×60` (x∈[−70,70]); camera `max_x = END_X − 2` after the last clear. Update `test_camera_and_bridge.gd` snapshot test (`Hero`, `Stage` present), `smoke.json`/`touch.json`: replace `Oni.health` probes with `Stage.alive`/`Enemy_1.health` after walking to lock 10 (assertions stay equivalent: "a hit lands and health drops").
- **GOTCHA**: this is the one allowed edit of old tests; justify in the ticket (entity renamed, same behaviour checked) — do not weaken assertions. Enemy_1 may come from either side: touch plan holds position and waits for `Stage.alive > 0` then attacks with `until Enemy_1.health < max`.
- **VALIDATE**: `verify_gate --tier full`.

### T15–T16 (L4) Stage dressing (greybox, original "Lantern Street")
- **ACTION**: `stage_lantern_street.tscn` instanced from main: (T15) cobbled street strip, 6–8 shopfront boxes with noren cloth + tiled roofs (BoxMesh/PrismMesh, `StandardMaterial3D` flat colours from the design palette), backdrop wall at z=−6, dusk sky/ambient tint; (T16) paper lanterns (emissive spheres on poles, OmniLight3D **none** — fake glow with unshaded materials for Compatibility/web), torii gate at x=54 with a hanging sign `Label3D` "STILL IN DEVELOPMENT" visible only after end phase.
- **GOTCHA**: Compatibility renderer: avoid many dynamic lights/shadows (ADR 001); share materials (≤ 12) and use `MultiMeshInstance3D` or few meshes for lanterns; keep total draw calls low. No assets from other games; no real brand/shop names.
- **VALIDATE**: gate `full`; screenshot review by `playtest-evaluator` (readability: characters stand out from background — enemies are saturated, background is desaturated/dark).

### T17 (L3) Full-stage playtest plan
- **ACTION**: `tools/loop/web/plans/stage.json`: boot → `capture` → walk right until `Stage.locked == true` (assert `Camera` doesn't pass lock x by checking `Hero.x ≤ lock+7`) → fight (`hold J` combos repeated, `until Stage.alive == 0`, generous `timeoutMs`) → `Stage.phase == ADVANCE` + capture GO → second plan variant starting at `?stage_start=2` walks to the gate → `expect Stage.phase == "END"` + capture banner. Keep each plan short; split into `stage_fight.json` and `stage_end.json` if one plan > 40 steps.
- **GOTCHA**: headless FPS ≈ 5 (ADR 005): game time is slower than wall time → use `until` with long timeouts, never `wait`. Press once per combo step (single-bool buffer). Hero can die while mashing: plan includes a `Hero.health > 0` expect and uses retry path in a separate plan if flaky.
- **VALIDATE**: `verify_gate --tier web`; `playtest-evaluator` ≥ 7, every AC in `missing_coverage` empty.

### T18 (LH) Register new plans + feature-note mapping (harness, kept separate)
- **ACTION**: add `stage_fight.json`/`stage_end.json` to `toolchain.json` `web.plans`; add `feature_notes` entries (`scripts/enemy.gd` → `enemy-ai.md`, `scripts/stage_manager.gd` → `stage-flow.md`, `scripts/hud.gd` → `hud.md`, `resources/` → `enemy-ai.md`); raise `web.max_total_mb` only if the export size gate trips (justify).
- **VALIDATE**: `verify_gate --tier harness` + `--tier full`; no fixtures touched.

### T19 Acceptance and promotion
- `verify_gate --tier full` PASS; `playtest-evaluator` ≥ 7 on stage plans; HUMAN plays desktop + phone browser (checklist below). Promote notes/ADRs: **ADR 008** (debug `?stage_start`), **ADR 009** (procedural enemy poses instead of rigs until M3), **ADR 010** (physics layers: 1 world, 4 enemy hurtbox, 8 hero hurtbox; attack slots via group). Update `docs/design-brief.md` milestone table (M3 AI partial, M4 stage slice). Nothing pushed/deployed without approval.

---

## Testing Strategy

### Unit tests (new files, all red-first)
| Test | Input | Expected | Edge? |
|---|---|---|---|
| `test_camera_stops_at_max_x` | `max_x=5`, hero walks to 20 | camera x ≈ 5 | lock |
| `test_hero_stops_at_x_max` | `x_max=3` | hero x ≤ 3 | |
| `test_hero_hit_enters_hurt_and_ignores_iframes` | 2 hits 0.1 s apart | −1 hit damage only | i-frames |
| `test_hero_dies_once` | 150 damage | `died` ×1, DEAD, no input | overkill |
| `test_enemy_approaches_hero` | hero 6 m away | distance shrinks | |
| `test_enemy_hit_during_windup_cancels` | hit in WINDUP | hero unharmed, slot freed | slot leak |
| `test_attack_slots_cap_at_two` | 4 enemies ringed | max `attacking` ≤ 2 every frame | |
| `test_launcher_knocks_down_then_wakes` | launch 5 | DOWN → APPROACH, wake invuln | juggle |
| `test_every_enemy_stats_loads` | 4 `.tres` | all fields > 0 | |
| `test_stage_locks_and_clears` | hero past 10 | camera/hero locked → kill all → unlocked | |
| `test_spawn_positions_offscreen` | any encounter | ≥ 11 m from camera x | aspect |
| `test_end_zone_banner_and_wall` | hero at 60 | x ≤ 57, banner on | |
| `test_game_over_and_retry` | hero dies, press retry | health 100, phase WALK, time_scale 1 | |
| `test_hud_bars_follow_signals` | health_changed / damaged | bar values match | |

### Edge-case checklist
- [ ] Hit-stop never leaves `Engine.time_scale != 1` (also after death/retry)
- [ ] Two enemies killed in the same frame → one `encounter_cleared`
- [ ] Hero dies while enemies mid-attack → no script errors on freed hero
- [ ] Enemy freed while `attacking` → slot released
- [ ] 4:3 and 19.5:9 aspect: spawns off-screen, arena fits, HUD readable
- [ ] Touch: joystick + HIT + JUMP still reachable; retry by tap
- [ ] Retry twice in a row (scene reload leaves no stale state)

## Validation Commands
```bash
# inner loop after each edit (~1 s)
python tools/loop/verify_gate.py --tier fast
# gameplay (~4 s)           # assets (~9 s)                       # web export + browser (~40 s)
python tools/loop/verify_gate.py --tier code ; python tools/loop/verify_gate.py --tier asset ; python tools/loop/verify_gate.py --tier web
# before finishing every loop
python tools/loop/run_loop.py verify
# single suite
godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- --suite unit --filter enemy
# rebuild monsters
blender -b --python blender/build_characters.py -- "D:/code/Captain Commando"
# play
python -m http.server 8060 --directory build/web   # http://localhost:8060/index.html
```
EXPECT: gate exit 0 (1 = fail, 2 = setup, 3 = loop STOP). Baseline checked 2026-12-29: `--tier fast` PASS.

### Manual validation (human, at the acceptance gate)
- [ ] Desktop Chrome/Edge: start → walk → lock at 10 → beat 2 oni → "GO →" → … → gate → banner
- [ ] Phone browser: same with touch controls, 30+ fps feel, no accidental page scroll
- [ ] Die on purpose → retry works; try standing still and being swarmed (max 2 attack at once)
- [ ] Each monster is recognisable at a glance and its attack is readable before it hits
- [ ] Nothing resembles another game's characters or levels

## Acceptance Criteria (spec table for `docs/features/lantern-street.md`)
| # | Criterion | Check | Loop |
|---|---|---|---|
| AC1 | 3 new monsters exist with distinct silhouettes | 3 asset specs green + asset-evaluator ≥ 7 + human art OK | L2 |
| AC2 | Enemies approach, telegraph, attack, get hurt, get knocked down, die | `test_enemy_ai`, `test_enemy_attack` | L1 |
| AC3 | ≤ 2 enemies attack simultaneously | `test_attack_slots_cap_at_two` | L1 |
| AC4 | Hero has HP, takes damage, dies, can retry | `test_hero_health`, `test_stage_manager::test_game_over_and_retry` | L1 |
| AC5 | Camera + hero lock until the encounter is cleared; GO → prompt | `test_camera_lock`, `test_stage_manager` | L1 |
| AC6 | 3 encounters spawn the roster off-screen as per layout | `test_stage_manager` + `stage_fight.json` | L1/L3 |
| AC7 | Walking right after the last fight shows "STILL IN DEVELOPMENT" and cannot pass x=57 | `test_end_zone_banner_and_wall` + `stage_end.json` | L1/L3 |
| AC8 | HUD readable, controls not obstructed | `test_hud` + playtest-evaluator criteria 1 & 3 | L1/L3 |
| AC9 | Web build stays within size/perf gates; ≤ 20 mesh objects per new character | `verify_gate --tier web`, spec budgets | L2/L3 |
| AC10 | Original content only | human review + no names from other games in repo | human |

## Completion Checklist
- [ ] Code follows static typing, constants-not-magic-numbers, functions < 50 lines, early returns
- [ ] New observable entities in group `debug_state` with read-only `get_debug_state()`
- [ ] Every ticket: red test first, gate exit 0, reviewer PASS, `.ai-context` promoted, `finish --commit`
- [ ] No test/budget/plan loosened (only the documented Oni→Stage probe migration in T14)
- [ ] GLBs regenerated from scripts only; previews newer than GLBs
- [ ] No push/deploy without explicit approval

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Diff budget (150 lines incl. tests) breaks big tickets | High | Medium | Tickets pre-split (T1–T5, T11–T13, T15–T16); split further rather than raise budgets |
| Web perf: many 80-mesh characters | High | High | T6 merge-by-material first; cap 4 alive; ≤ 20 mesh objects per new asset |
| Playtest flakiness at ~5 fps software rendering | Medium | Medium | `until` with long timeouts, `?stage_start`, split plans, no timing-based asserts |
| Hero dies during the scripted web fight | Medium | Medium | Lower enemy damage in `.tres`, hero i-frames, `Hero.health` expects, retry plan |
| Stun-lock / infinite juggle either way | Medium | Medium | DOWN + wake-up invuln, enemy `stun_time`, hero i-frames |
| Attack-slot leak deadlocks the stage | Medium | High | slot release on hurt/dead/free + dedicated test |
| Models face wrong way / feet offset (`hero-combat.md` note) | Medium | Low | spec `feet_z_tolerance`, contact-sheet review, per-model `Model` transform in T10 |
| Monster art doesn't read well at game scale | Medium | Medium | asset-evaluator + human art gate before T10 |
| Originality drift while dressing the street | Low | High | brief palette only, invented names, human review AC10 |

## Notes
- **Skills to load** (from `.ai-context/skill-map.md`): `game-feature-flow`, `loop-engineering` (every ticket); L1: `godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups`, `godot-physics`, `game-ai`, `game-feel`, `camera-systems`, `level-design`, `game-ui-ux`, `godot-ui-control`, `godot-gdscript-headless-testing`, `tdd-workflow`; L2: `blender-pro-workflow`, `blender-modeling`, `blender-materials`, `blender-export`, `blender-rendering`, `create-game-assets`; L3: `web-game-playtest`, `godot-export`, `performance-optimization`. Reviewers: `godot-reviewer`, `asset-evaluator`, `playtest-evaluator`.
- Assumptions I made (change before approving the spec if wrong): (1) the 3 new monsters are Blue Oni, Karakasa, Kappa; (2) no rig/animations, procedural poses only; (3) single life + retry, no score; (4) one debug-only `?stage_start` URL parameter is acceptable (ADR 008).
- Process: `game-feature-flow` requires a human-approved spec before loops; copy the AC table and ticket table above into `docs/features/lantern-street.md` (template) and ask for approval, then run T1…T19 in order. T6–T9 (assets) can run in parallel with T1–T5 (gameplay) since they touch different action surfaces.
- Ordering: T1 → T2 → T3 → T4 → T5 | T6 → T7 → T8 → T9 | then T10 → T11 → T12 → T13 → T14 → T15 → T16 → T17 → T18 → T19.
