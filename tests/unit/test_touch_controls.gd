extends TestCase
## TouchControls (scripts/touch_controls.gd): joystick, buttons and multitouch.

const VIEW: Vector2 = Vector2(1280, 720)

var controls: TouchControls


func before_each() -> void:
	controls = TouchControls.new()
	add_child(controls)
	controls.size = VIEW
	await physics_frames(1)


func test_left_half_drag_moves_stick() -> bool:
	_touch(0, Vector2(200, 500), true)
	_drag(0, Vector2(200 + TouchControls.STICK_RADIUS, 500))
	assert_near(controls.move_vector.x, 1.0, 0.001, "full right")
	_drag(0, Vector2(200 + TouchControls.STICK_RADIUS * 3.0, 500))
	assert_near(controls.move_vector.length(), 1.0, 0.001, "clamped to unit length")
	_touch(0, Vector2(200, 500), false)
	assert_eq(controls.move_vector, Vector2.ZERO, "released stick recenters")
	return true


func test_attack_button_press_and_release() -> bool:
	var center: Vector2 = controls._attack_center()
	_touch(1, center, true)
	assert_true(controls.attack_pressed, "attack pressed")
	_touch(1, center, false)
	assert_false(controls.attack_pressed, "attack released")
	return true


func test_stick_and_jump_work_together() -> bool:
	_touch(0, Vector2(200, 500), true)
	_touch(1, controls._jump_center(), true)
	_drag(0, Vector2(200, 500 - TouchControls.STICK_RADIUS))
	assert_true(controls.jump_pressed, "jump held")
	assert_near(controls.move_vector.y, -1.0, 0.001, "stick still tracks finger 0")
	_touch(1, controls._jump_center(), false)
	assert_false(controls.jump_pressed, "jump released")
	assert_near(controls.move_vector.y, -1.0, 0.001, "stick unaffected by jump release")
	return true


func test_right_half_touch_outside_buttons_is_ignored() -> bool:
	_touch(0, Vector2(VIEW.x * 0.75, 100), true)
	_drag(0, Vector2(VIEW.x * 0.75 + 50, 100))
	assert_eq(controls.move_vector, Vector2.ZERO, "no stick on right half")
	return true


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	controls._input(event)


func _drag(index: int, at: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = at
	controls._input(event)
