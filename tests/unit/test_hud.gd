extends TestCase
## Hud: the hero HP bar follows health signals and never blocks touches.

const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const ENEMY_SCENE: String = "res://scenes/enemy_oni.tscn"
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


func _place_enemy() -> Enemy:
	var enemy: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	enemy.position = Vector3(12, 1.0, 0)
	add_child(enemy)
	return enemy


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


func test_enemy_bar_shows_the_last_enemy_hit_then_hides() -> bool:
	var enemy: Enemy = _place_enemy()
	hud.track(enemy)
	hud.track(enemy)  # tracking twice must not double-connect
	assert_false(hud.enemy_panel.visible, "hidden before any hit")
	enemy.take_hit(20, Vector3.RIGHT, 0.0, 0.0)
	assert_true(hud.enemy_panel.visible, "visible after a hit")
	assert_eq(hud.enemy_name.text, "Oni Grunt", "shows the enemy name")
	assert_near(hud.enemy_bar.value, 40.0 / 60.0, 0.001, "ratio of remaining health")
	assert_eq(hud.get_debug_state()["enemy_visible"], true, "reported to the debug bridge")
	await physics_frames(60)
	assert_true(hud.enemy_panel.visible, "still visible after 1 s")
	await wait_until(func() -> bool: return not hud.enemy_panel.visible, 200)
	assert_false(hud.enemy_panel.visible, "hides after the timeout")
	return true


func test_enemies_spawned_by_the_stage_are_tracked() -> bool:
	var stage: StageManager = StageManager.new()
	add_child(stage)
	var staged_hud: Hud = Hud.new()
	staged_hud.stage = stage
	add_child(staged_hud)
	var enemy: Enemy = _place_enemy()
	stage.enemy_spawned.emit(enemy)
	enemy.take_hit(10, Vector3.RIGHT, 0.0, 0.0)
	assert_true(staged_hud.enemy_panel.visible, "bar follows a stage-spawned enemy")
	return true


func _staged_hud() -> Hud:
	var stage: StageManager = StageManager.new()
	add_child(stage)
	var staged_hud: Hud = Hud.new()
	staged_hud.stage = stage
	add_child(staged_hud)
	return staged_hud


func test_prompt_follows_the_stage_phase() -> bool:
	var staged_hud: Hud = _staged_hud()
	await physics_frames(2)
	assert_false(staged_hud.prompt.visible, "no prompt while walking")
	staged_hud.stage.phase = StageManager.Phase.ADVANCE
	await physics_frames(2)
	assert_true(staged_hud.prompt.visible, "GO prompt after a clear")
	assert_true(staged_hud.prompt.text.begins_with("GO"), "GO text")
	assert_true(staged_hud.get_debug_state()["go_visible"], "reported as go_visible")
	assert_eq(staged_hud.get_debug_state()["banner"], "", "no banner while advancing")
	staged_hud.stage.phase = StageManager.Phase.END
	await physics_frames(2)
	assert_eq(staged_hud.prompt.text, StageManager.END_BANNER, "end banner text")
	assert_eq(staged_hud.get_debug_state()["banner"], StageManager.END_BANNER, "banner reported")
	assert_false(staged_hud.get_debug_state()["go_visible"], "no GO at the end")
	staged_hud.stage.phase = StageManager.Phase.GAME_OVER
	await physics_frames(2)
	assert_true(staged_hud.prompt.text.contains("retry"), "retry prompt when defeated")
	assert_false(staged_hud.get_debug_state()["go_visible"], "no GO when defeated")
	assert_eq(staged_hud.get_debug_state()["prompt_text"], Hud.RETRY_TEXT, "defeat prompt reported")
	assert_true(staged_hud.get_debug_state()["prompt_visible"], "prompt_visible reported")
	return true


func test_fight_phase_hides_the_prompt() -> bool:
	var staged_hud: Hud = _staged_hud()
	staged_hud.stage.phase = StageManager.Phase.ADVANCE
	await physics_frames(2)
	staged_hud.stage.phase = StageManager.Phase.FIGHT
	await physics_frames(2)
	assert_false(staged_hud.prompt.visible, "prompt hidden during a fight")
	return true


func test_prompt_stays_hidden_without_a_stage() -> bool:
	await physics_frames(2)
	assert_false(hud.prompt.visible, "no stage, no prompt")
	return true
