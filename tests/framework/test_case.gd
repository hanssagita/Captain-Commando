class_name TestCase
extends Node
## Base class for every test file under res://tests/.
##
## A test is any method named `test_*` that ends with `return true`. The runner adds the
## test case to the tree, so tests can instantiate scenes and await physics frames.
## A test that dies on a runtime error never reaches `return true` and is counted as failed.
## Every error Godot logs while a test runs (SCRIPT ERROR, push_error) also fails that test.

var failures: Array[String] = []
var assertions: int = 0


## Called before each test. Override for setup; may await.
func before_each() -> void:
	pass


## Called after each test, even after a failure. Override for teardown; may await.
func after_each() -> void:
	pass


func fail(message: String) -> void:
	failures.append(message)


func assert_true(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		fail("%s: expected true" % label)


func assert_false(condition: bool, label: String) -> void:
	assertions += 1
	if condition:
		fail("%s: expected false" % label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	assertions += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		fail("%s: expected %s (%s), got %s (%s)" % [label, expected, type_string(typeof(expected)), actual, type_string(typeof(actual))])


func assert_near(actual: float, expected: float, tolerance: float, label: String) -> void:
	assertions += 1
	if absf(actual - expected) > tolerance:
		fail("%s: expected %.4f ± %.4f, got %.4f" % [label, expected, tolerance, actual])


func assert_gt(actual: float, bound: float, label: String) -> void:
	assertions += 1
	if not actual > bound:
		fail("%s: expected > %.4f, got %.4f" % [label, bound, actual])


func assert_lt(actual: float, bound: float, label: String) -> void:
	assertions += 1
	if not actual < bound:
		fail("%s: expected < %.4f, got %.4f" % [label, bound, actual])


func assert_not_null(value: Variant, label: String) -> void:
	assertions += 1
	if value == null:
		fail("%s: expected non-null" % label)


## Waits `count` physics frames. The runner uses --fixed-fps 60, so one frame = 1/60 s.
func physics_frames(count: int) -> void:
	for _i: int in count:
		await get_tree().physics_frame


## Waits until `predicate` returns true or `max_frames` physics frames pass.
## Returns whether the predicate became true.
func wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i: int in max_frames:
		if predicate.call():
			return true
		await get_tree().physics_frame
	return bool(predicate.call())


## Instantiates a scene as a child of this test case; it is freed with the test case.
func spawn(scene_path: String) -> Node:
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		fail("could not load scene %s" % scene_path)
		return null
	var node: Node = packed.instantiate()
	add_child(node)
	return node
