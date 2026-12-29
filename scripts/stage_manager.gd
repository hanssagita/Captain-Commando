class_name StageManager
extends Node
## Lantern Street flow: at an encounter's trigger X the screen locks and enemies walk in from off-screen.

signal encounter_started(index: int)
signal encounter_cleared(index: int)
signal stage_ended
signal enemy_spawned(enemy: Enemy)

enum Phase { WALK, FIGHT, ADVANCE, END, GAME_OVER }

const ARENA_HALF_WIDTH: float = 5.5  # on screen at 1280x720, mid lane only (~96 px/m); test_arena_framing
const START_LEFT_LIMIT: float = -8.0  # left wall at the start: the street scenery begins further left
const END_X: float = 54.0
const HERO_END_PAD: float = 3.0
const CAMERA_END_MARGIN: float = 2.0
const GO_HIDE_DISTANCE: float = 4.0
const STAGE_START_MAX_DIGITS: int = 3
const SKIP_LEAD_IN: float = 3.0
const STAGE_START_JS: String = "new URLSearchParams(location.search).get('stage_start')"
const RETRY_DELAY: float = 1.0
const END_BANNER: String = "STAGE 1 · STILL IN DEVELOPMENT — more coming soon"
const SPAWN_OFFSET_X: float = 13.0
const SPAWN_Y: float = 1.0
const LANE_Z: Array[float] = [0.0, 1.0, -1.0]
const ENEMY_PREFIX: String = "Enemy_"
const ONI: String = "res://scenes/enemy_oni.tscn"
const BLUE_ONI: String = "res://scenes/enemy_oni_blue.tscn"
const KARAKASA: String = "res://scenes/enemy_karakasa.tscn"
const KAPPA: String = "res://scenes/enemy_kappa.tscn"
const ENCOUNTERS: Array[Dictionary] = [
	{"lock_x": 10.0, "spawns": [
		{"scene": ONI, "side": 1}, {"scene": ONI, "side": -1, "delay": 2.5}]},
	{"lock_x": 26.0, "spawns": [
		{"scene": KARAKASA, "side": 1}, {"scene": KARAKASA, "side": -1, "delay": 0.5},
		{"scene": KAPPA, "side": 1, "delay": 4.0}]},
	{"lock_x": 42.0, "spawns": [
		{"scene": BLUE_ONI, "side": 1}, {"scene": KAPPA, "side": -1, "delay": 1.0},
		{"scene": ONI, "side": 1, "delay": 5.0}, {"scene": KARAKASA, "side": -1, "delay": 6.0}]},
]

@export var hero: Hero
@export var camera: FollowCamera
@export var touch_controls: TouchControls
## Called to restart the run; replaceable so tests do not reload their own scene.
var on_retry: Callable = _reload_scene
## Each entry: {"lock_x": float, "spawns": [{"scene": String, "side": +1 right / -1 left, "delay": seconds}]}.
## Spawns must be listed in ascending delay order (they are consumed in array order).
var encounters: Array[Dictionary] = ENCOUNTERS.duplicate(true)

var encounter: int = 0
var locked: bool = false
var alive: int = 0
var spawned: int = 0
var phase: Phase = Phase.WALK

var _elapsed: float = 0.0
var _cleared_lock_x: float = 0.0
var _game_over_time: float = 0.0
var _enemy_counter: int = 0
var _free_limits: Dictionary = {}


func _ready() -> void:
	add_to_group(&"debug_state")
	if hero == null or camera == null:
		return
	hero.died.connect(_on_hero_died)
	hero.x_min = START_LEFT_LIMIT
	camera.min_x = START_LEFT_LIMIT
	# Debug-only shortcut for web playtests (ADR 008): never active in release builds.
	if OS.has_feature("web") and OS.is_debug_build():
		var start: int = parse_stage_start(JavaScriptBridge.eval(STAGE_START_JS))
		if start > 0:
			skip_to(start - 1)


func get_debug_state() -> Dictionary:
	return {
		"encounter": encounter, "locked": locked, "alive": alive, "spawned": spawned,
		"phase": Phase.keys()[phase],
	}


func _physics_process(delta: float) -> void:
	if hero == null or camera == null:
		return
	if phase == Phase.GAME_OVER:
		_update_game_over(delta)
		return
	if not locked:
		_update_free()
		return
	_elapsed += delta
	_spawn_due()
	if spawned == _spawns().size() and alive == 0:
		_unlock()


## "?stage_start=N" (1-based) -> a positive int, else 0 (no skip).
static func parse_stage_start(raw: Variant) -> int:
	if raw == null or str(raw).length() > STAGE_START_MAX_DIGITS or not str(raw).is_valid_int():
		return 0
	return maxi(0, str(raw).to_int())


## Debug shortcut: stand `SKIP_LEAD_IN` m before encounter `index`; past the last one = in front of the gate.
func skip_to(index: int) -> void:
	encounter = clampi(index, 0, encounters.size())
	phase = Phase.WALK
	var x: float = END_X - SKIP_LEAD_IN
	if encounter < encounters.size():
		x = float(encounters[encounter]["lock_x"]) - SKIP_LEAD_IN
	else:
		phase = Phase.ADVANCE
		_apply_end_limits()
	hero.position.x = x
	camera.global_position.x = x


func _on_hero_died() -> void:
	phase = Phase.GAME_OVER
	_game_over_time = 0.0


func _update_game_over(delta: float) -> void:
	_game_over_time += delta
	if _game_over_time >= RETRY_DELAY and _retry_pressed():
		Engine.time_scale = 1.0
		set_physics_process(false)  # the reload is deferred: fire once
		on_retry.call()


func _retry_pressed() -> bool:
	var keys: bool = Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_X) \
		or Input.is_physical_key_pressed(KEY_SPACE)
	return keys or (touch_controls != null and (touch_controls.attack_pressed or touch_controls.jump_pressed))


func _reload_scene() -> void:
	get_tree().reload_current_scene()


func _update_free() -> void:
	var x: float = hero.position.x
	if encounter < encounters.size():
		if x >= float(encounters[encounter]["lock_x"]):
			_lock()
		elif phase == Phase.ADVANCE and x >= _cleared_lock_x + GO_HIDE_DISTANCE:
			phase = Phase.WALK
	elif phase == Phase.ADVANCE and x >= END_X:
		phase = Phase.END
		stage_ended.emit()


func _spawns() -> Array:
	return encounters[encounter]["spawns"]


func _lock() -> void:
	var lock_x: float = float(encounters[encounter]["lock_x"])
	locked = true
	phase = Phase.FIGHT
	_elapsed = 0.0
	spawned = 0
	_free_limits = {"cam_min": camera.min_x, "cam_max": camera.max_x, "hero_min": hero.x_min, "hero_max": hero.x_max}
	camera.min_x = lock_x
	camera.max_x = lock_x
	hero.x_min = lock_x - ARENA_HALF_WIDTH
	hero.x_max = lock_x + ARENA_HALF_WIDTH
	encounter_started.emit(encounter)


func _unlock() -> void:
	var cleared: int = encounter
	locked = false
	phase = Phase.ADVANCE
	_cleared_lock_x = float(encounters[encounter]["lock_x"])
	camera.min_x = _free_limits["cam_min"]
	camera.max_x = _free_limits["cam_max"]
	hero.x_min = _free_limits["hero_min"]
	hero.x_max = _free_limits["hero_max"]
	encounter += 1
	if encounter >= encounters.size():
		_apply_end_limits()
	encounter_cleared.emit(cleared)


func _apply_end_limits() -> void:
	hero.x_max = END_X + HERO_END_PAD
	camera.max_x = END_X - CAMERA_END_MARGIN


func _spawn_due() -> void:
	var lock_x: float = float(encounters[encounter]["lock_x"])
	while spawned < _spawns().size() and _elapsed >= float(_spawns()[spawned].get("delay", 0.0)):
		_spawn(lock_x, _spawns()[spawned])
		spawned += 1


func _spawn(lock_x: float, entry: Dictionary) -> void:
	var packed: PackedScene = load(entry["scene"]) as PackedScene
	var enemy: Enemy = packed.instantiate() as Enemy if packed != null else null
	if enemy == null:
		push_error("StageManager: %s is not an Enemy scene" % entry["scene"])
		return
	_enemy_counter += 1
	enemy.name = "%s%d" % [ENEMY_PREFIX, _enemy_counter]
	var lane: float = LANE_Z[_enemy_counter % LANE_Z.size()]
	enemy.position = Vector3(lock_x + float(entry["side"]) * SPAWN_OFFSET_X, SPAWN_Y, lane)
	enemy.defeated.connect(_on_enemy_defeated)
	alive += 1
	add_child(enemy)
	enemy_spawned.emit(enemy)


func _on_enemy_defeated(_enemy: Enemy) -> void:
	alive -= 1
