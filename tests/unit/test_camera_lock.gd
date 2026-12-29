extends TestCase
## Screen lock: the follow camera and the hero both honour configurable X limits.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const LAND_FRAMES: int = 90
const SETTLE_FRAMES: int = 120
const LIMIT_TOLERANCE: float = 0.05

var main: Node3D
var hero: Hero
var camera: FollowCamera
var touch: TouchControls


func before_each() -> void:
	main = spawn(MAIN_SCENE) as Node3D
	hero = main.get_node("Hero") as Hero
	camera = main.get_node("Camera") as FollowCamera
	touch = main.get_node("TouchLayer/TouchControls") as TouchControls
	(main.get_node("Stage") as StageManager).encounters = []  # these tests set the limits themselves
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func after_each() -> void:
	touch.move_vector = Vector2.ZERO


func test_camera_stops_at_max_x() -> bool:
	camera.max_x = 5.0
	hero.position.x = 20.0
	await physics_frames(SETTLE_FRAMES)
	assert_near(camera.global_position.x, 5.0, 0.25, "camera clamped to max_x")
	return true


func test_camera_stops_at_min_x() -> bool:
	camera.min_x = -1.0
	hero.position.x = -10.0
	await physics_frames(SETTLE_FRAMES)
	assert_near(camera.global_position.x, -1.0, 0.25, "camera clamped to min_x")
	return true


func test_hero_stops_at_x_max() -> bool:
	var limit: float = hero.position.x + 2.0
	hero.x_max = limit
	touch.move_vector = Vector2(1, 0)
	await physics_frames(60)
	assert_true(hero.position.x <= limit + LIMIT_TOLERANCE, "hero x %.3f <= x_max" % hero.position.x)
	assert_true(hero.position.x >= limit - 0.5, "hero walked up to the limit")
	return true


func test_hero_stops_at_x_min() -> bool:
	var limit: float = hero.position.x - 0.5
	hero.x_min = limit
	touch.move_vector = Vector2(-1, 0)
	await physics_frames(60)
	assert_true(hero.position.x >= limit - LIMIT_TOLERANCE, "hero x %.3f >= x_min" % hero.position.x)
	return true
