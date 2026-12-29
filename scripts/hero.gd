class_name Hero
extends CharacterBody3D
## Greybox brawler hero: lane movement (X + Z), jump, 3-hit combo, hit-stop.

signal attack_landed(combo_index: int, target: Node)
signal health_changed(current: int, maximum: int)
signal died

enum State { FREE, ATTACK, HURT, DEAD }

const WALK_SPEED: float = 5.0
const JUMP_VELOCITY: float = 6.5
const LANE_HALF_DEPTH: float = 3.5
const FACING_THRESHOLD: float = 0.1
const TURN_RATE: float = 18.0
const HITSTOP_TIME_SCALE: float = 0.04
const FIST_REST_X: float = 0.5
const FIST_PULLBACK_X: float = 0.25
const HITBOX_HEIGHT: float = 1.4
const HITBOX_DEPTH: float = 1.6
const MAX_HEALTH: int = 100
const HURT_TIME: float = 0.25
const IFRAME_TIME: float = 0.8
const HURT_FRICTION: float = 14.0
const KO_PITCH: float = PI * 0.5
const KO_FALL_RATE: float = 8.0
## Per-hit tuning: timings in seconds, reach in metres.
const ATTACKS: Array = [
	{"windup": 0.08, "active": 0.10, "recovery": 0.16, "damage": 8, "knockback": 2.0, "launch": 0.0, "hitstop": 0.05, "reach": 1.2, "fist_scale": 1.0},
	{"windup": 0.07, "active": 0.10, "recovery": 0.16, "damage": 9, "knockback": 2.5, "launch": 0.0, "hitstop": 0.06, "reach": 1.2, "fist_scale": 1.1},
	{"windup": 0.12, "active": 0.14, "recovery": 0.32, "damage": 16, "knockback": 7.0, "launch": 5.0, "hitstop": 0.12, "reach": 1.5, "fist_scale": 1.6},
]

@export var touch_controls: TouchControls
## Screen-lock limits on X (set by the stage manager).
@export var x_min: float = -INF
@export var x_max: float = INF

var facing: float = 1.0
var state: State = State.FREE
var combo_index: int = -1
var health: int = MAX_HEALTH

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _attack_time: float = 0.0
var _attack_buffered: bool = false
var _attack_was_down: bool = false
var _hit_targets: Array[Node] = []
var _hitstop_active: bool = false
var _hurt_time: float = 0.0
var _iframes: float = 0.0

@onready var _visual: Node3D = $Visual
@onready var _fist: MeshInstance3D = $Visual/Fist
@onready var _hitbox: Area3D = $Hitbox
@onready var _hitbox_shape: CollisionShape3D = $Hitbox/HitboxShape


func _ready() -> void:
	add_to_group(&"debug_state")
	add_to_group(&"hero")


func _physics_process(delta: float) -> void:
	var attack_down: bool = _attack_down()
	var attack_just_pressed: bool = attack_down and not _attack_was_down
	_attack_was_down = attack_down

	_iframes = maxf(0.0, _iframes - delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta

	match state:
		State.FREE:
			_update_free(attack_just_pressed)
		State.ATTACK:
			_update_attack(delta, attack_just_pressed)
		State.HURT:
			_update_hurt(delta)
		State.DEAD:
			_slide_to_rest(delta)

	move_and_slide()
	position.z = clampf(position.z, -LANE_HALF_DEPTH, LANE_HALF_DEPTH)
	position.x = clampf(position.x, x_min, x_max)
	_update_visual(delta)


func _update_free(attack_just_pressed: bool) -> void:
	var input_vec: Vector2 = _move_vector()
	velocity.x = input_vec.x * WALK_SPEED
	velocity.z = input_vec.y * WALK_SPEED
	if absf(input_vec.x) > FACING_THRESHOLD:
		facing = signf(input_vec.x)
	if _jump_requested() and is_on_floor():
		velocity.y = JUMP_VELOCITY
	if attack_just_pressed and is_on_floor():
		_start_attack(0)


func _update_hurt(delta: float) -> void:
	_slide_to_rest(delta)
	_hurt_time -= delta
	if _hurt_time <= 0.0:
		state = State.FREE


func _slide_to_rest(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, HURT_FRICTION * delta)
	velocity.z = move_toward(velocity.z, 0.0, HURT_FRICTION * delta)


## Same contract as every damageable thing (see TrainingDummy.take_hit): damage, push direction, knockback, launch.
func take_hit(damage: int, direction: Vector3, knockback: float, launch: float) -> void:
	if state == State.DEAD or _iframes > 0.0:
		return
	health = clampi(health - damage, 0, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)
	_cancel_attack()
	velocity.x = direction.x * knockback
	if launch > 0.0:
		velocity.y = launch
	_iframes = IFRAME_TIME
	if health == 0:
		state = State.DEAD
		died.emit()
		return
	state = State.HURT
	_hurt_time = HURT_TIME


func _cancel_attack() -> void:
	combo_index = -1
	_attack_buffered = false
	_attack_time = 0.0
	_hit_targets.clear()


func _update_attack(delta: float, attack_just_pressed: bool) -> void:
	velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 6.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED * 6.0 * delta)
	if attack_just_pressed:
		_attack_buffered = true

	var data: Dictionary = ATTACKS[combo_index]
	var windup: float = data["windup"]
	var active_end: float = windup + float(data["active"])
	var total: float = active_end + float(data["recovery"])
	_attack_time += delta

	if _attack_time >= windup and _attack_time < active_end:
		_check_hits(data)

	var has_next: bool = combo_index + 1 < ATTACKS.size()
	if _attack_time >= active_end and _attack_buffered and has_next:
		_start_attack(combo_index + 1)
	elif _attack_time >= total:
		_end_attack()


func _start_attack(index: int) -> void:
	state = State.ATTACK
	combo_index = index
	_attack_time = 0.0
	_attack_buffered = false
	_hit_targets.clear()
	var data: Dictionary = ATTACKS[index]
	var reach: float = data["reach"]
	(_hitbox_shape.shape as BoxShape3D).size = Vector3(reach, HITBOX_HEIGHT, HITBOX_DEPTH)
	_hitbox.position = Vector3(facing * (0.3 + reach * 0.5), 0.1, 0.0)


func _end_attack() -> void:
	state = State.FREE
	combo_index = -1
	_attack_buffered = false


func _check_hits(data: Dictionary) -> void:
	for area: Area3D in _hitbox.get_overlapping_areas():
		var victim: Node = area.get_parent()
		if victim == self or _hit_targets.has(victim) or not victim.has_method("take_hit"):
			continue
		_hit_targets.append(victim)
		victim.take_hit(int(data["damage"]), Vector3(facing, 0.0, 0.0), float(data["knockback"]), float(data["launch"]))
		attack_landed.emit(combo_index, victim)
		_apply_hitstop(float(data["hitstop"]))


func _apply_hitstop(duration: float) -> void:
	if _hitstop_active or duration <= 0.0:
		return
	_hitstop_active = true
	Engine.time_scale = HITSTOP_TIME_SCALE
	# process_always, process_in_physics, ignore_time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func _update_visual(delta: float) -> void:
	var target_yaw: float = 0.0 if facing > 0.0 else PI
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))
	_fist.visible = state == State.ATTACK
	var target_roll: float = -KO_PITCH if state == State.DEAD else 0.0
	_visual.rotation.z = move_toward(_visual.rotation.z, target_roll, KO_FALL_RATE * delta)
	_fist.position.x = _fist_x()
	var scale_factor: float = 1.0
	if state == State.ATTACK:
		scale_factor = float(ATTACKS[combo_index]["fist_scale"])
	_fist.scale = Vector3.ONE * scale_factor


func _fist_x() -> float:
	if state != State.ATTACK:
		return FIST_REST_X
	var data: Dictionary = ATTACKS[combo_index]
	var windup: float = data["windup"]
	var active_end: float = windup + float(data["active"])
	var reach: float = data["reach"]
	if _attack_time < windup:
		return lerpf(FIST_REST_X, FIST_PULLBACK_X, _attack_time / windup)
	if _attack_time < active_end:
		return reach
	var recovery: float = data["recovery"]
	return lerpf(reach, FIST_REST_X, clampf((_attack_time - active_end) / recovery, 0.0, 1.0))


func _move_vector() -> Vector2:
	var vec: Vector2 = _keyboard_vector()
	if touch_controls != null:
		vec += touch_controls.move_vector
	return vec.limit_length(1.0)


func _keyboard_vector() -> Vector2:
	var right: bool = Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var left: bool = Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var down: bool = Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var up: bool = Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	return Vector2(int(right) - int(left), int(down) - int(up))


func _jump_requested() -> bool:
	if Input.is_physical_key_pressed(KEY_SPACE):
		return true
	return touch_controls != null and touch_controls.jump_pressed


func _attack_down() -> bool:
	if Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_X):
		return true
	return touch_controls != null and touch_controls.attack_pressed


## Snapshot for DebugBridge (automated playtests); read-only.
func get_debug_state() -> Dictionary:
	return {
		"x": position.x, "y": position.y, "z": position.z, "vy": velocity.y,
		"on_floor": is_on_floor(), "facing": facing,
		"state": State.keys()[state], "combo_index": combo_index, "health": health,
	}
