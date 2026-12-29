class_name Enemy
extends CharacterBody3D
## Stage enemy: walks up to the hero. Same take_hit() contract as Hero and TrainingDummy.
## Model convention: at Visual yaw 0 the model faces -X (like enemy_oni.glb in its wrapper).

signal damaged(enemy: Enemy)
signal defeated(enemy: Enemy)

enum State { APPROACH, WINDUP, ACTIVE, RECOVER, HURT, DOWN, DEAD }

const FRICTION: float = 12.0
const FLASH_TIME: float = 0.12
const FLASH_MAX_ALPHA: float = 0.6
const SQUASH_RECOVERY: float = 12.0
const HIT_COLOR: Color = Color(1.0, 0.25, 0.2, 0.0)
const HIT_SQUASH: Vector3 = Vector3(1.1, 0.9, 1.1)
const KO_TIME: float = 0.9
const DOWN_TIME: float = 0.7
const HOP_HEIGHT: float = 0.4
const HOP_RATE: float = 9.0
const FALL_KILL_Y: float = -8.0
const WAKE_INVULN_TIME: float = 0.4
const KO_PITCH: float = PI * 0.5
const KO_FALL_RATE: float = 8.0
const HITBOX_HEIGHT: float = 1.4
const HITBOX_DEPTH: float = 1.6
const ATTACK_Z_TOLERANCE: float = 0.6
const MAX_ATTACKERS: int = 2
const HOLD_DISTANCE_X: float = 3.0
const LEAN_BACK: float = -0.35
const LEAN_FORWARD: float = 0.25
const LEAN_RATE: float = 14.0
const TELEGRAPH_COLOR: Color = Color(1.0, 0.85, 0.1, 0.45)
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
var _phase_time: float = 0.0
var _cooldown: float = 0.0
var _swing_landed: bool = false
var _down_timer: float = 0.0
var _wake_invuln: float = 0.0
var _hop_phase: float = 0.0

@onready var _visual: Node3D = $Visual
@onready var _hitbox: Area3D = $Hitbox
@onready var _hitbox_shape: CollisionShape3D = $Hitbox/HitboxShape


func _ready() -> void:
	assert(stats != null, "Enemy needs EnemyStats")
	add_to_group(&"debug_state")
	add_to_group(&"enemies")
	health = stats.max_health
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(stats.reach, HITBOX_HEIGHT, HITBOX_DEPTH)
	_hitbox_shape.shape = box
	_overlay = StandardMaterial3D.new()
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.albedo_color = HIT_COLOR
	for node: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _overlay


func _physics_process(delta: float) -> void:
	_wake_invuln = maxf(0.0, _wake_invuln - delta)
	if position.y < FALL_KILL_Y and state != State.DEAD:
		_die()
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	match state:
		State.APPROACH:
			_update_approach(delta)
		State.WINDUP, State.ACTIVE, State.RECOVER:
			_update_swing(delta)
		State.HURT:
			_slide_to_rest(delta)
			_stun_timer -= delta
			if _stun_timer <= 0.0:
				state = State.APPROACH
		State.DOWN:
			_update_down(delta)
		State.DEAD:
			_slide_to_rest(delta)
	move_and_slide()
	position.z = clampf(position.z, -Hero.LANE_HALF_DEPTH, Hero.LANE_HALF_DEPTH)
	_update_visual(delta)


func _process(delta: float) -> void:
	_visual.scale = _visual.scale.lerp(Vector3.ONE, clampf(SQUASH_RECOVERY * delta, 0.0, 1.0))
	_flash = maxf(0.0, _flash - delta)
	if state == State.WINDUP:
		_overlay.albedo_color = TELEGRAPH_COLOR
	else:
		_overlay.albedo_color = Color(HIT_COLOR, FLASH_MAX_ALPHA * _flash / FLASH_TIME)
	if state != State.DEAD:
		_update_hop(delta)
		_visual.rotation.z = lerpf(_visual.rotation.z, _lean_target(), clampf(LEAN_RATE * delta, 0.0, 1.0))
		return
	_visual.rotation.z = move_toward(_visual.rotation.z, -KO_PITCH, KO_FALL_RATE * delta)
	_ko_timer -= delta
	if _ko_timer <= 0.0:
		queue_free()


func _update_hop(delta: float) -> void:
	var hopping: bool = stats.hop and state == State.APPROACH and velocity.length() > 0.1
	if hopping:
		_hop_phase += HOP_RATE * delta
	var height: float = absf(sin(_hop_phase)) * HOP_HEIGHT if hopping else 0.0
	_visual.position.y = lerpf(_visual.position.y, height, clampf(LEAN_RATE * delta, 0.0, 1.0))


func _lean_target() -> float:
	match state:
		State.DOWN:
			return -KO_PITCH
		State.WINDUP:
			return LEAN_BACK
		State.ACTIVE:
			return LEAN_FORWARD
	return 0.0


## Same contract as Hero.take_hit and TrainingDummy.take_hit.
func take_hit(damage: int, direction: Vector3, knockback: float, launch: float) -> void:
	if state == State.DEAD or state == State.DOWN or _wake_invuln > 0.0:
		return
	health = maxi(0, health - damage)
	velocity.x = direction.x * knockback
	if launch > 0.0:
		velocity.y = launch
	_end_swing()
	_flash = FLASH_TIME
	_visual.scale = HIT_SQUASH
	damaged.emit(self)
	if health == 0:
		_die()
		return
	if launch > 0.0:
		state = State.DOWN
		_down_timer = DOWN_TIME
		return
	state = State.HURT
	_stun_timer = stats.stun_time


## Knocked down: invulnerable while airborne and lying, then a short wake-up window (no juggling).
func _update_down(delta: float) -> void:
	_slide_to_rest(delta)
	if velocity.y > 0.0 or not is_on_floor():
		return
	_down_timer -= delta
	if _down_timer <= 0.0:
		state = State.APPROACH
		_wake_invuln = WAKE_INVULN_TIME


## Fell out of the world or ran out of health: counts as defeated exactly once.
func _die() -> void:
	health = 0
	_end_swing()
	state = State.DEAD
	remove_from_group(&"enemies")
	_ko_timer = KO_TIME
	defeated.emit(self)


func _slide_to_rest(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)


func _update_approach(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var hero: Node3D = _find_hero()
	if hero == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_hero: Vector3 = hero.global_position - global_position
	if absf(to_hero.x) > FACING_THRESHOLD:
		facing = signf(to_hero.x)
	var slot_free: bool = _attack_slot_free()
	var stop_x: float = STOP_DISTANCE_X if slot_free else HOLD_DISTANCE_X
	var walk_x: float = signf(to_hero.x) if absf(to_hero.x) > stop_x else 0.0
	var walk_z: float = signf(to_hero.z) if absf(to_hero.z) > Z_TOLERANCE else 0.0
	velocity.x = walk_x * stats.move_speed
	velocity.z = walk_z * stats.move_speed
	var hero_alive: bool = not (hero is Hero and (hero as Hero).state == Hero.State.DEAD)
	var in_range: bool = absf(to_hero.x) <= stats.attack_range and absf(to_hero.z) <= ATTACK_Z_TOLERANCE
	if hero_alive and in_range and slot_free and _cooldown <= 0.0:
		_begin_swing()


func _attack_slot_free() -> bool:
	return get_tree().get_nodes_in_group(&"attacking").size() < MAX_ATTACKERS


func _begin_swing() -> void:
	add_to_group(&"attacking")
	state = State.WINDUP
	_phase_time = 0.0
	_swing_landed = false
	velocity.x = 0.0
	velocity.z = 0.0
	_hitbox.position = Vector3(facing * (0.3 + stats.reach * 0.5), 0.1, 0.0)


func _update_swing(delta: float) -> void:
	_phase_time += delta
	match state:
		State.WINDUP:
			if _phase_time >= stats.windup:
				_enter_phase(State.ACTIVE)
				_hitbox.monitoring = true
		State.ACTIVE:
			velocity.x = facing * stats.lunge_speed
			_check_hero_hit()
			if _phase_time >= stats.active:
				_hitbox.monitoring = false
				_enter_phase(State.RECOVER)
		State.RECOVER:
			_slide_to_rest(delta)
			if _phase_time >= stats.recovery:
				_end_swing()


func _enter_phase(next: State) -> void:
	state = next
	_phase_time = 0.0


func _check_hero_hit() -> void:
	if _swing_landed:
		return
	for area: Area3D in _hitbox.get_overlapping_areas():
		var victim: Node = area.get_parent()
		if victim.has_method("take_hit"):
			_swing_landed = true
			victim.take_hit(stats.damage, Vector3(facing, 0.0, 0.0), stats.knockback, 0.0)
			return


## Leaves any swing phase: hitbox off, cooldown started. Safe to call when not swinging.
func _end_swing() -> void:
	_hitbox.set_deferred("monitoring", false)
	remove_from_group(&"attacking")
	if state in [State.WINDUP, State.ACTIVE, State.RECOVER]:
		_cooldown = stats.cooldown
		state = State.APPROACH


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
