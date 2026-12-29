class_name TouchControls
extends Control
## Left-half drag = virtual joystick. Bottom-right: ATTACK and JUMP buttons.
## Multitouch aware: each control tracks its own finger index.

const STICK_RADIUS: float = 80.0
const KNOB_RADIUS: float = 34.0
const BUTTON_RADIUS: float = 56.0
const BUTTON_HIT_SCALE: float = 1.4
const MARGIN: float = 120.0
const NO_FINGER: int = -1
const COLOR_BASE: Color = Color(1, 1, 1, 0.18)
const COLOR_KNOB: Color = Color(1, 1, 1, 0.45)
const COLOR_JUMP: Color = Color(1, 0.8, 0.3, 0.35)
const COLOR_JUMP_DOWN: Color = Color(1, 0.8, 0.3, 0.7)
const COLOR_ATTACK: Color = Color(1, 0.35, 0.3, 0.35)
const COLOR_ATTACK_DOWN: Color = Color(1, 0.35, 0.3, 0.7)

var move_vector: Vector2 = Vector2.ZERO
var jump_pressed: bool = false
var attack_pressed: bool = false

var _stick_finger: int = NO_FINGER
var _jump_finger: int = NO_FINGER
var _attack_finger: int = NO_FINGER
var _stick_origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_origin = _idle_stick_origin()
	resized.connect(_on_resized)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_press(event)
	else:
		_release(event.index)
	queue_redraw()


func _press(event: InputEventScreenTouch) -> void:
	var hit_radius: float = BUTTON_RADIUS * BUTTON_HIT_SCALE
	if _attack_finger == NO_FINGER and event.position.distance_to(_attack_center()) <= hit_radius:
		_attack_finger = event.index
		attack_pressed = true
	elif _jump_finger == NO_FINGER and event.position.distance_to(_jump_center()) <= hit_radius:
		_jump_finger = event.index
		jump_pressed = true
	elif _stick_finger == NO_FINGER and event.position.x < size.x * 0.5:
		_stick_finger = event.index
		_stick_origin = event.position
		move_vector = Vector2.ZERO


func _release(index: int) -> void:
	if index == _stick_finger:
		_stick_finger = NO_FINGER
		move_vector = Vector2.ZERO
		_stick_origin = _idle_stick_origin()
	elif index == _jump_finger:
		_jump_finger = NO_FINGER
		jump_pressed = false
	elif index == _attack_finger:
		_attack_finger = NO_FINGER
		attack_pressed = false


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index != _stick_finger:
		return
	move_vector = ((event.position - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	queue_redraw()


func _idle_stick_origin() -> Vector2:
	return Vector2(MARGIN, size.y - MARGIN)


func _attack_center() -> Vector2:
	return Vector2(size.x - MARGIN, size.y - MARGIN)


func _jump_center() -> Vector2:
	return Vector2(size.x - MARGIN - 130.0, size.y - MARGIN - 70.0)


func _on_resized() -> void:
	if _stick_finger == NO_FINGER:
		_stick_origin = _idle_stick_origin()
	queue_redraw()


func _draw() -> void:
	draw_circle(_stick_origin, STICK_RADIUS, COLOR_BASE)
	draw_circle(_stick_origin + move_vector * STICK_RADIUS, KNOB_RADIUS, COLOR_KNOB)
	_draw_button(_attack_center(), "HIT", COLOR_ATTACK_DOWN if attack_pressed else COLOR_ATTACK)
	_draw_button(_jump_center(), "JUMP", COLOR_JUMP_DOWN if jump_pressed else COLOR_JUMP)


func _draw_button(center: Vector2, label: String, color: Color) -> void:
	draw_circle(center, BUTTON_RADIUS, color)
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_string(font, center + Vector2(-text_size.x * 0.5, 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
