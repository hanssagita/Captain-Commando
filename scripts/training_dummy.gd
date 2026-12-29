class_name TrainingDummy
extends CharacterBody3D
## Enemy body used for testing: takes hits, flashes, gets knocked back,
## tracks combo, falls over at 0 HP and respawns. Visual can be any Node3D.

const MAX_HEALTH: int = 200
const FRICTION: float = 12.0
const COMBO_WINDOW: float = 1.0
const RESPAWN_DELAY: float = 2.0
const FLASH_TIME: float = 0.12
const FLASH_MAX_ALPHA: float = 0.6
const SQUASH_RECOVERY: float = 12.0
const HIT_COLOR: Color = Color(1.0, 0.25, 0.2, 0.0)
const KO_PITCH: float = PI * 0.5

var health: int = MAX_HEALTH
var combo: int = 0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _combo_timer: float = 0.0
var _flash: float = 0.0
var _ko_timer: float = 0.0
var _home: Vector3
var _overlay: StandardMaterial3D

@onready var _visual: Node3D = $Visual
@onready var _label: Label3D = $Label


func _ready() -> void:
	add_to_group(&"debug_state")
	_home = global_position
	_overlay = StandardMaterial3D.new()
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.albedo_color = HIT_COLOR
	for node: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _overlay
	_update_label()


func take_hit(damage: int, direction: Vector3, knockback: float, launch: float) -> void:
	if health <= 0:
		return
	health = maxi(0, health - damage)
	combo += 1
	_combo_timer = COMBO_WINDOW
	velocity.x = direction.x * knockback
	if launch > 0.0:
		velocity.y = launch
	_flash = FLASH_TIME
	_visual.scale = Vector3(1.1, 0.9, 1.1)
	if health == 0:
		_ko_timer = RESPAWN_DELAY
	_update_label()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)
	move_and_slide()


func _process(delta: float) -> void:
	_visual.scale = _visual.scale.lerp(Vector3.ONE, clampf(SQUASH_RECOVERY * delta, 0.0, 1.0))
	_flash = maxf(0.0, _flash - delta)
	_overlay.albedo_color.a = FLASH_MAX_ALPHA * _flash / FLASH_TIME

	if combo > 0 and health > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo = 0
			_update_label()

	if health == 0:
		_visual.rotation.z = move_toward(_visual.rotation.z, -KO_PITCH, 8.0 * delta)
		_ko_timer -= delta
		if _ko_timer <= 0.0:
			_respawn()


func _respawn() -> void:
	health = MAX_HEALTH
	combo = 0
	velocity = Vector3.ZERO
	global_position = _home
	_visual.rotation.z = 0.0
	_update_label()


func _update_label() -> void:
	if health == 0:
		_label.text = "K.O."
	else:
		_label.text = "HP %d/%d\nCOMBO x%d" % [health, MAX_HEALTH, combo]


## Snapshot for DebugBridge (automated playtests); read-only.
func get_debug_state() -> Dictionary:
	return {"x": position.x, "y": position.y, "health": health, "combo": combo, "ko": health == 0}
