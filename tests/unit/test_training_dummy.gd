extends TestCase
## TrainingDummy (scripts/training_dummy.gd): damage, combo window, KO and respawn.

const DUMMY_SCENE: String = "res://scenes/training_dummy.tscn"
const FRAME: float = 1.0 / 60.0

var dummy: TrainingDummy
var label: Label3D


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)
	dummy = spawn(DUMMY_SCENE) as TrainingDummy
	dummy.position = Vector3(0, 0.9, 0)
	label = dummy.get_node("Label") as Label3D
	await wait_until(func() -> bool: return dummy.is_on_floor(), 60)


func test_take_hit_reduces_health_and_counts_combo() -> bool:
	dummy.take_hit(10, Vector3.RIGHT, 2.0, 0.0)
	dummy.take_hit(5, Vector3.RIGHT, 2.0, 0.0)
	assert_eq(dummy.health, TrainingDummy.MAX_HEALTH - 15, "health")
	assert_eq(dummy.combo, 2, "combo")
	assert_true(label.text.contains("COMBO x2"), "label shows combo")
	return true


func test_knockback_and_launch_set_velocity() -> bool:
	dummy.take_hit(1, Vector3.LEFT, 3.0, 5.0)
	assert_eq(dummy.velocity.x, -3.0, "knockback x")
	assert_eq(dummy.velocity.y, 5.0, "launch y")
	return true


func test_combo_resets_after_window() -> bool:
	dummy.take_hit(1, Vector3.RIGHT, 0.0, 0.0)
	await physics_frames(int(TrainingDummy.COMBO_WINDOW / FRAME) + 10)
	assert_eq(dummy.combo, 0, "combo reset after window")
	return true


func test_ko_then_respawn_at_home() -> bool:
	await physics_frames(2)
	var home: Vector3 = dummy.global_position
	dummy.take_hit(TrainingDummy.MAX_HEALTH + 50, Vector3.RIGHT, 4.0, 0.0)
	assert_eq(dummy.health, 0, "health clamps at 0")
	assert_eq(label.text, "K.O.", "KO label")
	dummy.take_hit(10, Vector3.RIGHT, 4.0, 0.0)
	assert_eq(dummy.combo, 1, "hits ignored while KO")
	await physics_frames(int(TrainingDummy.RESPAWN_DELAY / FRAME) + 10)
	assert_eq(dummy.health, TrainingDummy.MAX_HEALTH, "full health after respawn")
	assert_near(dummy.global_position.distance_to(home), 0.0, 0.1, "back at home position")
	return true


func test_debug_state_reports_dummy() -> bool:
	var state: Dictionary = dummy.get_debug_state()
	assert_eq(state["health"], TrainingDummy.MAX_HEALTH, "health")
	assert_eq(state["ko"], false, "not KO")
	return true
