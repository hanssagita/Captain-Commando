extends TestCase
## Follow camera (scripts/follow_camera.gd) and DebugBridge (scripts/debug/debug_bridge.gd)
## in the main scene.

const MAIN_SCENE: String = "res://scenes/main.tscn"

var main: Node3D
var hero: Hero
var camera: Camera3D


func before_each() -> void:
	main = spawn(MAIN_SCENE) as Node3D
	hero = main.get_node("Hero") as Hero
	camera = main.get_node("Camera") as Camera3D
	await physics_frames(5)


func after_each() -> void:
	(main.get_node("TouchLayer/TouchControls") as TouchControls).move_vector = Vector2.ZERO


func test_camera_follows_hero_on_x() -> bool:
	var touch: TouchControls = main.get_node("TouchLayer/TouchControls") as TouchControls
	touch.move_vector = Vector2(1, 0)
	await physics_frames(60)
	touch.move_vector = Vector2.ZERO
	await physics_frames(90)
	assert_near(camera.global_position.x, hero.global_position.x, 0.25, "camera x converges on hero")
	assert_true(camera.current, "camera is current")
	return true


func test_debug_bridge_snapshot_lists_providers() -> bool:
	var bridge: Node = get_tree().root.get_node_or_null("DebugBridge")
	assert_not_null(bridge, "DebugBridge autoload registered")
	if bridge == null:
		return true
	var snap: Dictionary = bridge.call("snapshot")
	assert_true(snap.has("Hero"), "snapshot has Hero")
	assert_true(snap.has("Stage"), "snapshot has Stage")
	assert_true(snap.has("Hud"), "snapshot has Hud")
	assert_eq(snap.get("ready"), true, "ready flag")
	return true


func test_debug_bridge_publishes_the_oni_state_global() -> bool:
	var script: String = DebugBridge.publish_script("{\"ready\": true}")
	assert_true(script.contains("window.__oni_state = {\"ready\": true}"), "publishes window.__oni_state")
	assert_false(script.contains("__cc"), "no legacy global in the publish script")
	assert_false(DebugBridge.init_script().contains("__cc"), "no legacy global at init")
	assert_true(DebugBridge.init_script().contains("window.__oni_state = {ready: false}"), "init publishes ready:false")
	assert_true(DebugBridge.init_script().contains("walk('', window.__oni_state)"), "flat reader reads the new global")
	return true
