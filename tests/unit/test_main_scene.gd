extends TestCase
## main.tscn wiring for the Lantern Street slice: Stage, Hud, ground and the first screen lock.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const LAND_FRAMES: int = 90
const GROUND_END_MARGIN: float = 5.0

var main: Node3D
var hero: Hero
var stage: StageManager


func before_each() -> void:
	main = spawn(MAIN_SCENE) as Node3D
	hero = main.get_node("Hero") as Hero
	stage = main.get_node("Stage") as StageManager
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func test_stage_and_hud_are_wired_and_static_target_is_gone() -> bool:
	var hud: Hud = main.get_node("Hud") as Hud
	assert_true(stage.hero == hero, "stage.hero")
	assert_true(stage.camera == main.get_node("Camera"), "stage.camera")
	assert_true(stage.touch_controls == main.get_node("TouchLayer/TouchControls"), "stage.touch_controls")
	assert_true(hud.hero == hero and hud.stage == stage, "hud wired to hero and stage")
	assert_true(main.get_node_or_null("Oni") == null, "no static Oni any more")
	assert_gt(float(stage.get_index()), float(main.get_node("Camera").get_index()), "Stage readies after Camera")
	assert_gt(float(stage.get_index()), float(hero.get_index()), "Stage readies after Hero")
	assert_lt(float(hud.layer), float((main.get_node("TouchLayer") as CanvasLayer).layer), "Hud under the touch buttons")
	return true


func test_project_is_named_oni_rush() -> bool:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Oni Rush", "project name (window and exported page title)")
	return true


func test_ground_reaches_past_the_end_wall() -> bool:
	var shape: BoxShape3D = (main.get_node("Ground/GroundShape") as CollisionShape3D).shape as BoxShape3D
	var needed: float = StageManager.END_X + StageManager.HERO_END_PAD + GROUND_END_MARGIN
	assert_gt(shape.size.x * 0.5, needed, "ground half width covers the end zone")
	return true


func test_crossing_the_first_trigger_locks_the_screen() -> bool:
	hero.position.x = float(StageManager.ENCOUNTERS[0]["lock_x"]) + 0.5
	await wait_until(func() -> bool: return stage.locked, 10)
	assert_true(stage.locked, "locked in the real scene")
	assert_eq((main.get_node("Camera") as FollowCamera).max_x, float(StageManager.ENCOUNTERS[0]["lock_x"]), "camera pinned")
	await wait_until(func() -> bool: return stage.alive > 0, 30)
	assert_gt(float(stage.alive), 0.0, "enemies arrive")
	return true
