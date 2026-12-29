class_name Enemy
extends CharacterBody3D
## Stage enemy: walks up to the hero. Same take_hit() contract as Hero and TrainingDummy.
## Model convention: at Visual yaw 0 the model faces -X (like enemy_oni.glb in its wrapper).

signal damaged(enemy: Enemy)
signal defeated(enemy: Enemy)

enum State { APPROACH, HURT, DEAD }

const FRICTION: float = 12.0
const FLASH_TIME: float = 0.12
const FLASH_MAX_ALPHA: float = 0.6
const SQUASH_RECOVERY: float = 12.0
const HIT_COLOR: Color = Color(1.0, 0.25, 0.2, 0.0)
const HIT_SQUASH: Vector3 = Vector3(1.1, 0.9, 1.1)
const KO_TIME: float = 0.9
const KO_PITCH: float = PI * 0.5
const KO_FALL_RATE: float = 8.0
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
var _flash: float = 0.0
var _stun_timer: float = 0.0
var _ko_timer: float = 0.0
var _overlay: StandardMaterial3D

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	assert(stats != null, "Enemy needs EnemyStats")
	add_to_group(&"debug_state")
	add_to_group(&"enemies")
	health = stats.max_health
	_overlay = StandardMaterial3D.new()
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.albedo_color = HIT_COLOR
	for node: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _overlay


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	match state:
		State.APPROACH:
			_update_approach()
		State.HURT:
			_slide_to_rest(delta)
			_stun_timer -= delta
			if _stun_timer <= 0.0:
				state = State.APPROACH
		State.DEAD:
			_slide_to_rest(delta)
	move_and_slide()
	position.z = clampf(position.z, -Hero.LANE_HALF_DEPTH, Hero.LANE_HALF_DEPTH)
	_update_visual(delta)


func _process(delta: float) -> void:
	_visual.scale = _visual.scale.lerp(Vector3.ONE, clampf(SQUASH_RECOVERY * delta, 0.0, 1.0))
	_flash = maxf(0.0, _flash - delta)
	_overlay.albedo_color.a = FLASH_MAX_ALPHA * _flash / FLASH_TIME
	if state != State.DEAD:
		return
	_visual.rotation.z = move_toward(_visual.rotation.z, -KO_PITCH, KO_FALL_RATE * delta)
	_ko_timer -= delta
	if _ko_timer <= 0.0:
		queue_free()


## Same contract as Hero.take_hit and TrainingDummy.take_hit.
func take_hit(damage: int, direction: Vector3, knockback: float, launch: float) -> void:
	if state == State.DEAD:
		return
	health = maxi(0, health - damage)
	velocity.x = direction.x * knockback
	if launch > 0.0:
		velocity.y = launch
	_flash = FLASH_TIME
	_visual.scale = HIT_SQUASH
	damaged.emit(self)
	if health == 0:
		state = State.DEAD
		remove_from_group(&"enemies")
		_ko_timer = KO_TIME
		defeated.emit(self)
		return
	state = State.HURT
	_stun_timer = stats.stun_time


func _slide_to_rest(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)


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
