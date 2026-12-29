extends TestCase
## Hero (scripts/hero.gd) in the real main scene, driven through its TouchControls,
## the same input path a phone uses. Keyboard input is not pressed in headless runs.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const DUMMY_SCENE: String = "res://scenes/training_dummy.tscn"
const DUMMY_POSITION: Vector3 = Vector3(3, 1.0, 0)
const LAND_FRAMES: int = 90

var main: Node3D
var hero: Hero
var dummy: TrainingDummy
var touch: TouchControls


func before_each() -> void:
	main = spawn(MAIN_SCENE) as Node3D
	hero = main.get_node("Hero") as Hero
	dummy = (load(DUMMY_SCENE) as PackedScene).instantiate() as TrainingDummy
	dummy.position = DUMMY_POSITION  # set before add_child: overlapping bodies ride each other
	main.add_child(dummy)
	touch = main.get_node("TouchLayer/TouchControls") as TouchControls
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func after_each() -> void:
	touch.move_vector = Vector2.ZERO
	touch.jump_pressed = false
	touch.attack_pressed = false


func test_scene_wiring_resolves_touch_controls() -> bool:
	assert_not_null(hero.touch_controls, "hero.touch_controls (node_paths export)")
	assert_true(hero.touch_controls == touch, "hero uses the scene's TouchControls")
	return true


func test_lands_on_ground() -> bool:
	assert_true(hero.is_on_floor(), "hero on floor after spawn")
	assert_eq(hero.state, Hero.State.FREE, "starts FREE")
	return true


func test_walks_right_at_walk_speed() -> bool:
	var start_x: float = hero.position.x
	touch.move_vector = Vector2(1, 0)
	await physics_frames(30)
	assert_near(hero.position.x - start_x, Hero.WALK_SPEED * 0.5, 0.2, "x distance after 0.5 s")
	assert_eq(hero.facing, 1.0, "faces right")
	return true


func test_walking_left_flips_facing() -> bool:
	touch.move_vector = Vector2(-1, 0)
	await physics_frames(10)
	assert_eq(hero.facing, -1.0, "faces left")
	assert_lt(hero.velocity.x, 0.0, "moving left")
	return true


func test_lane_depth_is_clamped() -> bool:
	touch.move_vector = Vector2(0, 1)
	await physics_frames(120)
	assert_near(hero.position.z, Hero.LANE_HALF_DEPTH, 0.001, "clamped to lane edge")
	return true


func test_jump_rises_and_lands() -> bool:
	var ground_y: float = hero.position.y
	touch.jump_pressed = true
	await physics_frames(1)
	touch.jump_pressed = false
	assert_gt(hero.velocity.y, 0.0, "upward velocity after jump")
	await physics_frames(20)
	assert_gt(hero.position.y, ground_y + 1.0, "airborne after 20 frames")
	var landed: bool = await wait_until(func() -> bool: return hero.is_on_floor(), 120)
	assert_true(landed, "lands again")
	return true


func test_attack_starts_and_recovers() -> bool:
	await _tap_attack()
	assert_eq(hero.state, Hero.State.ATTACK, "ATTACK after tap")
	assert_eq(hero.combo_index, 0, "first hit of the combo")
	var recovered: bool = await wait_until(func() -> bool: return hero.state == Hero.State.FREE, 60)
	assert_true(recovered, "returns to FREE after recovery")
	assert_eq(hero.combo_index, -1, "combo index reset")
	return true


func test_cannot_attack_in_air() -> bool:
	touch.jump_pressed = true
	await physics_frames(2)
	touch.jump_pressed = false
	await _tap_attack()
	assert_eq(hero.state, Hero.State.FREE, "no attack while airborne")
	return true


func test_three_hit_combo_damages_dummy_and_restores_time_scale() -> bool:
	var landed: Array[int] = []
	hero.attack_landed.connect(func(index: int, _target: Node) -> void: landed.append(index))
	touch.move_vector = Vector2(1, 0)
	await wait_until(func() -> bool: return dummy.position.x - hero.position.x < 1.2, 180)
	touch.move_vector = Vector2.ZERO
	await physics_frames(2)
	# One tap per combo step: extra taps inside the same attack share one input buffer.
	for step: int in Hero.ATTACKS.size():
		await _tap_attack()
		var advanced: bool = await wait_until(func() -> bool: return hero.combo_index == step, 60)
		assert_true(advanced, "combo reached hit %d" % (step + 1))
	await wait_until(func() -> bool: return hero.state == Hero.State.FREE, 120)
	assert_eq(landed, [0, 1, 2] as Array[int], "attack_landed per combo hit")
	var expected: int = TrainingDummy.MAX_HEALTH
	for data: Dictionary in Hero.ATTACKS:
		expected -= int(data["damage"])
	assert_eq(dummy.health, expected, "dummy health after full combo")
	assert_eq(Engine.time_scale, 1.0, "hit-stop restored time scale")
	return true


func test_debug_state_reports_hero() -> bool:
	var state: Dictionary = hero.get_debug_state()
	for key: String in ["x", "y", "z", "vy", "on_floor", "facing", "state", "combo_index"]:
		assert_true(state.has(key), "debug state has %s" % key)
	assert_eq(state["state"], "FREE", "state name")
	return true


func _tap_attack() -> void:
	touch.attack_pressed = true
	await physics_frames(1)
	touch.attack_pressed = false
	await physics_frames(1)
