class_name Enemy
extends CharacterBody3D
## Stage enemy (skeleton: stats, health, debug state; behaviour is added ticket by ticket). Will share the take_hit() contract of Hero and TrainingDummy.
## Model convention: at Visual yaw 0 the model faces -X (like enemy_oni.glb in its wrapper).

enum State { APPROACH }

@export var stats: EnemyStats

var health: int = 0
var state: State = State.APPROACH
var facing: float = -1.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	assert(stats != null, "Enemy needs EnemyStats")
	add_to_group(&"debug_state")
	add_to_group(&"enemies")
	health = stats.max_health


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


## Snapshot for DebugBridge (automated playtests); read-only.
func get_debug_state() -> Dictionary:
	return {"x": position.x, "y": position.y, "health": health, "state": State.keys()[state], "kind": stats.display_name}
