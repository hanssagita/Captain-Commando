extends TestCase
## Hud: the hero HP bar follows health signals and never blocks touches.

const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const LAND_FRAMES: int = 90

var hero: Hero
var hud: Hud


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 1, 20)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)
	hero = (load(HERO_SCENE) as PackedScene).instantiate() as Hero
	hero.position = Vector3(0, 0.95, 0)
	add_child(hero)
	hud = Hud.new()
	hud.hero = hero
	add_child(hud)
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func test_hero_bar_starts_full_and_follows_damage() -> bool:
	assert_near(hud.hero_bar.value, 1.0, 0.001, "full at start")
	hero.take_hit(30, Vector3.LEFT, 0.0, 0.0)
	assert_near(hud.hero_bar.value, 0.7, 0.001, "70 percent after 30 damage")
	return true


func test_hud_never_blocks_touch_input() -> bool:
	for control: Control in hud.find_children("*", "Control", true, false):
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % control.name)
	return true


func test_hud_draws_below_the_touch_buttons() -> bool:
	assert_lt(float(hud.layer), 1.0, "TouchLayer (layer 1) stays on top")
	return true


func test_debug_state_reports_bars() -> bool:
	assert_true(hud.is_in_group(&"debug_state"), "debug provider")
	hero.take_hit(50, Vector3.LEFT, 0.0, 0.0)
	var state: Dictionary = hud.get_debug_state()
	assert_near(float(state["hero_bar"]), 0.5, 0.001, "hero_bar")
	return true
