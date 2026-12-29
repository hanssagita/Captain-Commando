class_name Enemy
extends CharacterBody3D
## Stage enemy: walks up to the hero. Will share the take_hit() contract of Hero and TrainingDummy.
## Model convention: at Visual yaw 0 the model faces -X (like enemy_oni.glb in its wrapper).

enum State { APPROACH }

const STOP_DISTANCE_X: float = 1.1
const Z_TOLERANCE: float = 0.15
const FACING_THRESHOLD: float = 0.1
const TURN_RATE: float = 14.0

@export var stats: EnemyStats

var health: int = 0
var state: State = State.APPROACH
var facing: float = -1.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hero: Node3D

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	assert(stats != null, "Enemy needs EnemyStats")
	add_to_group(&"debug_state")
	add_to_group(&"enemies")
	health = stats.max_health


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	match state:
		State.APPROACH:
			_update_approach()
	move_and_slide()
	position.z = clampf(position.z, -Hero.LANE_HALF_DEPTH, Hero.LANE_HALF_DEPTH)
	_update_visual(delta)


func _update_approach() -> void:
	var hero: Node3D = _find_hero()
	if hero == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_hero: Vector3 = hero.global_position - global_position
	if absf(to_hero.x) > FACING_THRESHOLD:
		facing = signf(to_hero.x)
	var walk_x: float = signf(to_hero.x) if absf(to_hero.x) > STOP_DISTANCE_X else 0.0
	var walk_z: float = signf(to_hero.z) if absf(to_hero.z) > Z_TOLERANCE else 0.0
	velocity.x = walk_x * stats.move_speed
	velocity.z = walk_z * stats.move_speed


func _find_hero() -> Node3D:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as Node3D
	return _hero


func _update_visual(delta: float) -> void:
	var target_yaw: float = PI if facing > 0.0 else 0.0
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))


## Snapshot for DebugBridge (automated playtests); read-only.
func get_debug_state() -> Dictionary:
	return {"x": position.x, "y": position.y, "health": health, "state": State.keys()[state], "kind": stats.display_name}
