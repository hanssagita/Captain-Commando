extends TestCase
## StageManager: screen lock at an encounter trigger X and off-screen, uniquely named spawns.

const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const ENEMY_SCENE: String = "res://scenes/enemy_oni.tscn"
const LAND_FRAMES: int = 90
const LOCK_X: float = 10.0
const FAR_LOCK_X: float = 100.0
const MIN_SPAWN_DISTANCE: float = 11.0

var hero: Hero
var camera: FollowCamera
var stage: StageManager


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200, 1, 20)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(60, -0.5, 0)
	add_child(floor_body)
	hero = (load(HERO_SCENE) as PackedScene).instantiate() as Hero
	hero.position = Vector3(0, 0.95, 0)
	add_child(hero)
	camera = FollowCamera.new()
	camera.target = hero
	add_child(camera)
	stage = StageManager.new()
	stage.hero = hero
	stage.camera = camera
	stage.encounters = [{"lock_x": LOCK_X, "spawns": [
		{"scene": ENEMY_SCENE, "side": 1}, {"scene": ENEMY_SCENE, "side": -1}]},
		{"lock_x": FAR_LOCK_X, "spawns": []}]
	add_child(stage)
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func test_no_lock_before_trigger() -> bool:
	await physics_frames(30)
	assert_false(stage.locked, "not locked at x=0")
	assert_eq(stage.alive, 0, "nothing spawned yet")
	assert_eq(camera.max_x, INF, "camera free")
	assert_eq(hero.x_max, INF, "hero free")
	return true


func test_start_has_a_left_wall() -> bool:
	assert_eq(hero.x_min, StageManager.START_LEFT_LIMIT, "hero cannot walk off the left end")
	assert_eq(camera.min_x, StageManager.START_LEFT_LIMIT, "camera stops at the left end")
	return true


func test_left_wall_survives_a_lock_and_unlock() -> bool:
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	_kill_all()
	await physics_frames(2)
	assert_eq(hero.x_min, StageManager.START_LEFT_LIMIT, "hero left wall restored after the fight")
	assert_eq(camera.min_x, StageManager.START_LEFT_LIMIT, "camera left wall restored after the fight")
	return true


func test_trigger_locks_camera_and_hero() -> bool:
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.locked, 10)
	assert_true(stage.locked, "locked after crossing lock_x")
	assert_eq(camera.min_x, LOCK_X, "camera min pinned")
	assert_eq(camera.max_x, LOCK_X, "camera max pinned")
	assert_eq(hero.x_min, LOCK_X - StageManager.ARENA_HALF_WIDTH, "hero left limit")
	assert_eq(hero.x_max, LOCK_X + StageManager.ARENA_HALF_WIDTH, "hero right limit")
	return true


func test_enemies_spawn_off_screen_with_unique_names() -> bool:
	var announced: Array[Node] = []
	stage.enemy_spawned.connect(func(enemy: Enemy) -> void: announced.append(enemy))
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	assert_eq(stage.alive, 2, "both enemies spawned")
	var names: Array[String] = []
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), 2, "two Enemy nodes in the group")
	assert_eq(announced.size(), 2, "enemy_spawned fired once per spawn")
	assert_true(announced.all(func(e: Node) -> bool: return e.get_parent() == stage), "announced after add_child")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		var distance: float = absf((enemy as Node3D).position.x - LOCK_X)
		assert_true(distance >= MIN_SPAWN_DISTANCE, "spawned %.1f m from the camera centre" % distance)
		assert_true(String(enemy.name).begins_with("Enemy_"), "Enemy_<n> name")
		assert_false(names.has(String(enemy.name)), "unique name %s" % enemy.name)
		names.append(String(enemy.name))
	return true


func _kill_all() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.take_hit(9999, Vector3.RIGHT, 0.0, 0.0)


func test_delayed_spawn_keeps_the_lock_until_defeated() -> bool:
	stage.encounters = [{"lock_x": LOCK_X, "spawns": [
		{"scene": ENEMY_SCENE, "side": 1}, {"scene": ENEMY_SCENE, "side": -1, "delay": 1.0}]}]
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 1, 30)
	_kill_all()
	await physics_frames(20)
	assert_eq(stage.alive, 0, "first enemy defeated")
	assert_true(stage.locked, "still locked: the delayed spawn is pending")
	await wait_until(func() -> bool: return stage.alive == 1, 90)
	assert_eq(stage.alive, 1, "delayed enemy arrived")
	_kill_all()
	await physics_frames(2)
	assert_false(stage.locked, "unlocked once the last enemy fell")
	return true


func test_defeating_everyone_unlocks_and_signals() -> bool:
	var cleared: Array[int] = []
	stage.encounter_cleared.connect(func(index: int) -> void: cleared.append(index))
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	_kill_all()
	await physics_frames(2)
	assert_false(stage.locked, "unlocked")
	assert_eq(cleared, [0], "encounter_cleared(0) emitted once")
	assert_eq(camera.max_x, INF, "camera released")
	assert_eq(hero.x_max, INF, "hero released")
	assert_eq(stage.encounter, 1, "next encounter armed")
	return true


func test_unlock_restores_the_previous_limits() -> bool:
	camera.max_x = 80.0
	hero.x_min = -5.0
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	_kill_all()
	await physics_frames(2)
	assert_eq(camera.max_x, 80.0, "camera limit restored, not reset")
	assert_eq(hero.x_min, -5.0, "hero limit restored, not reset")
	return true


func test_enemy_lost_off_the_world_still_clears_the_encounter() -> bool:
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Node3D).position.y = Enemy.FALL_KILL_Y - 1.0
	await wait_until(func() -> bool: return not stage.locked, 30)
	assert_false(stage.locked, "fall-killed enemies count as defeated")
	return true


func test_default_layout_is_three_valid_encounters() -> bool:
	var fresh: StageManager = StageManager.new()
	assert_eq(fresh.encounters.size(), 3, "three encounters")
	var locks: Array[float] = []
	var counts: Array[int] = []
	for data: Dictionary in fresh.encounters:
		locks.append(float(data["lock_x"]))
		counts.append((data["spawns"] as Array).size())
	assert_eq(locks, [10.0, 26.0, 42.0], "lock positions")
	assert_eq(counts, [2, 3, 4], "enemies per encounter")
	var last_lock: float = -INF
	for data: Dictionary in fresh.encounters:
		assert_gt(float(data["lock_x"]), last_lock, "lock_x ascends")
		last_lock = float(data["lock_x"])
		var last_delay: float = 0.0
		for entry: Dictionary in data["spawns"]:
			var enemy: Node = (load(entry["scene"]) as PackedScene).instantiate()
			assert_true(enemy is Enemy, "%s is an Enemy scene" % entry["scene"])
			enemy.free()
			assert_true(float(entry.get("delay", 0.0)) >= last_delay, "delays ascend")
			last_delay = float(entry.get("delay", 0.0))
	fresh.free()
	return true


func test_debug_state_reports_the_stage() -> bool:
	assert_true(stage.is_in_group(&"debug_state"), "debug provider")
	assert_eq(stage.get_debug_state()["phase"], "WALK", "WALK before the trigger")
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	var state: Dictionary = stage.get_debug_state()
	assert_eq(state["locked"], true, "locked")
	assert_eq(state["alive"], 2, "alive")
	assert_eq(state["spawned"], 2, "spawned")
	assert_eq(state["encounter"], 0, "encounter")
	assert_eq(state["phase"], "FIGHT", "phase")
	_kill_all()
	await physics_frames(2)
	assert_eq(stage.get_debug_state()["encounter"], 1, "advanced after the clear")
	assert_eq(stage.get_debug_state()["phase"], "ADVANCE", "ADVANCE after the clear")
	return true


func _clear_first_encounter() -> void:
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	_kill_all()
	await physics_frames(2)


func test_go_prompt_phase_ends_after_walking_past_the_arena() -> bool:
	await _clear_first_encounter()
	assert_eq(stage.phase, StageManager.Phase.ADVANCE, "ADVANCE after a clear")
	hero.position.x = LOCK_X + StageManager.GO_HIDE_DISTANCE + 0.5
	await physics_frames(2)
	assert_eq(stage.phase, StageManager.Phase.WALK, "WALK once the hero moved on")
	return true


func test_last_clear_confines_hero_and_camera_to_the_end_zone() -> bool:
	stage.encounters = [{"lock_x": LOCK_X, "spawns": [{"scene": ENEMY_SCENE, "side": 1}]}]
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 1, 30)
	_kill_all()
	await physics_frames(2)
	assert_eq(hero.x_max, StageManager.END_X + StageManager.HERO_END_PAD, "hero wall behind the gate")
	assert_eq(camera.max_x, StageManager.END_X - StageManager.CAMERA_END_MARGIN, "camera stops before the wall")
	var ended: Array[bool] = []
	stage.stage_ended.connect(func() -> void: ended.append(true))
	hero.position.x = StageManager.END_X - 1.0
	await physics_frames(2)
	assert_eq(stage.phase, StageManager.Phase.ADVANCE, "GO prompt stays until the gate")
	hero.position.x = 80.0
	await physics_frames(3)
	assert_eq(stage.phase, StageManager.Phase.END, "END reached")
	assert_eq(ended.size(), 1, "stage_ended emitted once")
	assert_true(hero.position.x <= StageManager.END_X + StageManager.HERO_END_PAD + 0.01, "hero cannot go further right")
	return true


func test_end_banner_says_still_in_development() -> bool:
	assert_true(StageManager.END_BANNER.contains("STILL IN DEVELOPMENT"), "banner text")
	return true


func _wire_retry() -> Array[int]:
	var reloads: Array[int] = []
	stage.touch_controls = TouchControls.new()
	stage.on_retry = func() -> void: reloads.append(1)
	return reloads


func test_hero_death_ends_the_run_and_stops_spawning() -> bool:
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	hero.take_hit(Hero.MAX_HEALTH, Vector3.LEFT, 0.0, 0.0)
	await physics_frames(2)
	var frozen: Array[int] = [stage.spawned, stage.alive]
	await physics_frames(200)
	assert_eq([stage.spawned, stage.alive], frozen, "no more spawns after the hero died")
	assert_eq(stage.phase, StageManager.Phase.GAME_OVER, "GAME_OVER after the hero died")
	assert_eq(stage.get_debug_state()["phase"], "GAME_OVER", "reported to the debug bridge")
	return true


func test_retry_waits_then_reloads_and_resets_time_scale() -> bool:
	var reloads: Array[int] = _wire_retry()
	hero.take_hit(Hero.MAX_HEALTH, Vector3.LEFT, 0.0, 0.0)
	stage.touch_controls.attack_pressed = true
	await physics_frames(int(StageManager.RETRY_DELAY * 60.0) - 10)
	assert_eq(reloads.size(), 0, "a held HIT does not retry before the delay")
	Engine.time_scale = 0.5
	await wait_until(func() -> bool: return reloads.size() > 0, 300)
	await physics_frames(5)
	assert_eq(reloads.size(), 1, "retry fires exactly once while the reload is pending")
	assert_eq(Engine.time_scale, 1.0, "time scale restored")
	return true


func test_no_retry_without_input() -> bool:
	var reloads: Array[int] = _wire_retry()
	hero.take_hit(Hero.MAX_HEALTH, Vector3.LEFT, 0.0, 0.0)
	await physics_frames(int(StageManager.RETRY_DELAY * 60.0) + 30)
	assert_eq(reloads.size(), 0, "waits for the player")
	return true


func test_jump_button_also_retries() -> bool:
	var reloads: Array[int] = _wire_retry()
	hero.take_hit(Hero.MAX_HEALTH, Vector3.LEFT, 0.0, 0.0)
	stage.touch_controls.jump_pressed = true
	await wait_until(func() -> bool: return reloads.size() > 0, 300)
	assert_eq(reloads.size(), 1, "JUMP retries")
	return true


func test_parse_stage_start_accepts_only_positive_integers() -> bool:
	assert_eq(StageManager.parse_stage_start(null), 0, "missing parameter")
	assert_eq(StageManager.parse_stage_start("2"), 2, "number")
	assert_eq(StageManager.parse_stage_start("abc"), 0, "garbage")
	assert_eq(StageManager.parse_stage_start("-1"), 0, "negative")
	assert_eq(StageManager.parse_stage_start("0"), 0, "zero")
	assert_eq(StageManager.parse_stage_start(""), 0, "empty")
	assert_eq(StageManager.parse_stage_start("2abc"), 0, "trailing junk")
	assert_eq(StageManager.parse_stage_start("99999999999999999999"), 0, "oversized value is rejected")
	stage.skip_to(StageManager.parse_stage_start("999") - 1)
	assert_eq(stage.encounter, 2, "a large value clamps to the gate")
	return true


func test_skip_to_moves_hero_and_camera_before_that_encounter() -> bool:
	stage.skip_to(1)
	var expected_x: float = FAR_LOCK_X - StageManager.SKIP_LEAD_IN
	assert_eq(stage.encounter, 1, "encounter armed")
	assert_eq(hero.position.x, expected_x, "hero placed before the lock")
	assert_near(camera.global_position.x, expected_x, 0.1, "camera already there")
	assert_false(stage.locked, "not locked yet: the player still triggers it")
	return true


func test_skip_past_the_last_encounter_lands_at_the_gate() -> bool:
	stage.skip_to(99)
	assert_eq(stage.encounter, 2, "all encounters skipped")
	assert_eq(hero.position.x, StageManager.END_X - StageManager.SKIP_LEAD_IN, "in front of the gate")
	assert_eq(hero.x_max, StageManager.END_X + StageManager.HERO_END_PAD, "end-zone limits applied")
	assert_eq(stage.phase, StageManager.Phase.ADVANCE, "ready to reach END")
	return true
