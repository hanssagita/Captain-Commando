extends TestCase
## StageManager: screen lock at an encounter trigger X and off-screen, uniquely named spawns.

const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const ENEMY_SCENE: String = "res://scenes/enemy_oni.tscn"
const LAND_FRAMES: int = 90
const LOCK_X: float = 10.0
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
		{"scene": ENEMY_SCENE, "side": 1}, {"scene": ENEMY_SCENE, "side": -1}]}]
	add_child(stage)
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func test_no_lock_before_trigger() -> bool:
	await physics_frames(30)
	assert_false(stage.locked, "not locked at x=0")
	assert_eq(stage.alive, 0, "nothing spawned yet")
	assert_eq(camera.max_x, INF, "camera free")
	assert_eq(hero.x_max, INF, "hero free")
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
	hero.position.x = LOCK_X + 0.5
	await wait_until(func() -> bool: return stage.alive == 2, 30)
	assert_eq(stage.alive, 2, "both enemies spawned")
	var names: Array[String] = []
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), 2, "two Enemy nodes in the group")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		var distance: float = absf((enemy as Node3D).position.x - LOCK_X)
		assert_true(distance >= MIN_SPAWN_DISTANCE, "spawned %.1f m from the camera centre" % distance)
		assert_true(String(enemy.name).begins_with("Enemy_"), "Enemy_<n> name")
		assert_false(names.has(String(enemy.name)), "unique name %s" % enemy.name)
		names.append(String(enemy.name))
	return true
