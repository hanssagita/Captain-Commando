extends TestCase
## Enemy (scripts/enemy.gd): setup from stats and debug state.

const ENEMY_SCENE: String = "res://scenes/enemy.tscn"
const LAND_FRAMES: int = 90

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
	enemy = _place(ENEMY_SCENE, Vector3(8, 1.0, 1.5)) as Enemy
	await wait_until(func() -> bool: return enemy.is_on_floor(), LAND_FRAMES)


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


func test_debug_state_reports_kind_and_health() -> bool:
	var state: Dictionary = enemy.get_debug_state()
	assert_eq(state["health"], enemy.stats.max_health, "health")
	assert_eq(state["state"], "APPROACH", "state")
	assert_eq(state["kind"], "Oni Grunt", "kind")
	assert_true(state.has("x") and state.has("y"), "position keys")
	return true
