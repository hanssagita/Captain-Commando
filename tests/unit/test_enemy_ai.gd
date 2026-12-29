extends TestCase
## Enemy (scripts/enemy.gd): setup, approach and facing. Needs the hero in group 'hero'.

const ENEMY_SCENE: String = "res://scenes/enemy.tscn"
const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const LAND_FRAMES: int = 90

var hero: Hero
var enemy: Enemy


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 1, 20)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)
	hero = _place(HERO_SCENE, Vector3(0, 0.95, 0)) as Hero
	enemy = _place(ENEMY_SCENE, Vector3(8, 1.0, 1.5)) as Enemy
	await wait_until(func() -> bool: return enemy.is_on_floor() and hero.is_on_floor(), LAND_FRAMES)


## Position BEFORE add_child: overlapping bodies at the origin make one ride the other as a platform.
func _place(scene_path: String, at: Vector3) -> Node3D:
	var node: Node3D = (load(scene_path) as PackedScene).instantiate() as Node3D
	node.position = at
	add_child(node)
	return node


func test_enemy_starts_at_full_health_from_stats() -> bool:
	assert_eq(enemy.health, enemy.stats.max_health, "health from stats")
	assert_true(enemy.is_in_group(&"enemies"), "in group enemies")
	return true


func test_enemy_walks_toward_hero_and_faces_it() -> bool:
	var start: float = enemy.position.distance_to(hero.position)
	await physics_frames(60)
	assert_gt(start - enemy.position.distance_to(hero.position), 1.2, "distance shrinks")
	assert_eq(enemy.facing, -1.0, "faces left toward the hero")
	assert_near((enemy.get_node("Visual") as Node3D).rotation.y, 0.0, 0.1, "model yaw 0 when facing -X")
	return true


func test_enemy_stops_beside_hero_and_aligns_lane() -> bool:
	await physics_frames(300)
	assert_near(enemy.position.x - hero.position.x, Enemy.STOP_DISTANCE_X, 0.15, "stops at melee distance")
	assert_near(enemy.position.z, hero.position.z, 0.3, "lane aligned")
	return true


func test_debug_state_reports_kind_and_health() -> bool:
	var state: Dictionary = enemy.get_debug_state()
	assert_eq(state["health"], enemy.stats.max_health, "health")
	assert_eq(state["state"], "APPROACH", "state")
	assert_eq(state["kind"], "Oni Grunt", "kind")
	assert_true(state.has("x") and state.has("y"), "position keys")
	return true
