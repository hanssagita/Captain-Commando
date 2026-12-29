class_name StageManager
extends Node
## Lantern Street flow: at an encounter's trigger X the screen locks and enemies walk in from off-screen.

signal encounter_started(index: int)

const ARENA_HALF_WIDTH: float = 7.0
const SPAWN_OFFSET_X: float = 13.0
const SPAWN_Y: float = 1.0
const LANE_Z: Array[float] = [0.0, 1.0, -1.0]
const ENEMY_PREFIX: String = "Enemy_"

@export var hero: Hero
@export var camera: FollowCamera
## Each entry: {"lock_x": float, "spawns": [{"scene": String, "side": +1 right / -1 left}]}.
var encounters: Array[Dictionary] = []

var encounter: int = 0
var locked: bool = false
var alive: int = 0

var _enemy_counter: int = 0


func _physics_process(_delta: float) -> void:
	if locked or hero == null or camera == null or encounter >= encounters.size():
		return
	if hero.position.x >= float(encounters[encounter]["lock_x"]):
		_lock()


func _lock() -> void:
	var lock_x: float = float(encounters[encounter]["lock_x"])
	locked = true
	camera.min_x = lock_x
	camera.max_x = lock_x
	hero.x_min = lock_x - ARENA_HALF_WIDTH
	hero.x_max = lock_x + ARENA_HALF_WIDTH
	for entry: Dictionary in encounters[encounter]["spawns"]:
		_spawn(lock_x, entry)
	encounter_started.emit(encounter)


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


func _on_enemy_defeated(_enemy: Enemy) -> void:
	alive -= 1
