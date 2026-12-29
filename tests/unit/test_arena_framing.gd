extends TestCase
## The locked arena must keep the hero fully on screen at both edges (mid lane; the front lane is
## ~4 m from the camera and clips sooner, see stage-flow.md). Projects by hand with the project's base
## size (16:9 only; narrower aspects show less width), because the headless test viewport is square and would distort unproject_position().

const MAIN_SCENE: String = "res://scenes/main.tscn"
const LOCK_X: float = 10.0
const HERO_HALF_WIDTH: float = 0.5
const EDGE_HEIGHT: float = 1.0
const SCREEN_MARGIN_PX: float = 40.0
const CONVERGE_FRAMES: int = 150


func _screen_x(camera: Camera3D, point: Vector3, width: float, height: float) -> float:
	var local: Vector3 = camera.global_transform.affine_inverse() * point
	var depth: float = -local.z
	return width * 0.5 + local.x / (depth * tan(deg_to_rad(camera.fov) * 0.5)) * height * 0.5


func test_hero_stays_on_screen_at_both_arena_edges() -> bool:
	var main: Node3D = spawn(MAIN_SCENE) as Node3D
	var hero: Hero = main.get_node("Hero") as Hero
	var camera: FollowCamera = main.get_node("Camera") as FollowCamera
	camera.min_x = LOCK_X
	camera.max_x = LOCK_X
	hero.position.x = LOCK_X
	await physics_frames(CONVERGE_FRAMES)
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	for side: float in [-1.0, 1.0]:
		var edge: Vector3 = Vector3(LOCK_X + side * (StageManager.ARENA_HALF_WIDTH + HERO_HALF_WIDTH), EDGE_HEIGHT, 0.0)
		var x: float = _screen_x(camera, edge, width, height)
		assert_true(x >= SCREEN_MARGIN_PX and x <= width - SCREEN_MARGIN_PX, "arena edge %+d at %.0f px of %.0f" % [int(side), x, width])
	return true
