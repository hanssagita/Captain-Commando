extends TestCase
## Monster wrapper scenes (scenes/enemy_*.tscn inherit scenes/enemy.tscn): stats, model, feet on the ground.

const MONSTERS: Dictionary = {
	"res://scenes/enemy_oni.tscn": "Oni Grunt",
	"res://scenes/enemy_oni_blue.tscn": "Blue Oni",
	"res://scenes/enemy_karakasa.tscn": "Karakasa",
	"res://scenes/enemy_kappa.tscn": "Kappa",
}
const SPAWN_Y: float = 1.0
const FEET_TOLERANCE: float = 0.15
const SETTLE_FRAMES: int = 60
const DROP_HEIGHT: float = 0.5
const HERO_HITBOX: Vector3 = Vector3(1.2, 1.4, 1.6)
const HERO_HITBOX_OFFSET_X: float = 0.9


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40, 1, 20)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)


func _spawn_monster(path: String, at: Vector3) -> Enemy:
	var node: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	node.position = at
	add_child(node)
	return node


func _lowest_mesh_y(root: Node3D) -> float:
	var lowest: float = INF
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		lowest = minf(lowest, (mesh_node.global_transform * mesh_node.get_aabb()).position.y)
	return lowest


func test_each_monster_scene_loads_with_its_stats_and_model() -> bool:
	var at: float = 0.0
	for path: String in MONSTERS:
		var monster: Enemy = _spawn_monster(path, Vector3(at, SPAWN_Y, 0.0))
		at += 6.0
		assert_not_null(monster, "%s is an Enemy" % path)
		if monster == null:
			continue
		assert_eq(monster.stats.display_name, MONSTERS[path], "%s stats" % path)
		assert_gt((monster.get_node("Visual") as Node3D).find_children("*", "MeshInstance3D", true, false).size(), 0, "%s has a model" % path)
	return true


func test_monsters_stand_with_feet_on_the_ground() -> bool:
	var at: float = 0.0
	var spawned: Array[Enemy] = []
	for path: String in MONSTERS:
		spawned.append(_spawn_monster(path, Vector3(at, SPAWN_Y + DROP_HEIGHT, 0.0)))
		at += 6.0
	await physics_frames(SETTLE_FRAMES)
	for monster: Enemy in spawned:
		assert_near(_lowest_mesh_y(monster.get_node("Visual") as Node3D), 0.0, FEET_TOLERANCE, "%s feet at ground level" % monster.stats.display_name)
	return true


func test_monsters_take_hits_and_flash() -> bool:
	for path: String in MONSTERS:
		var monster: Enemy = _spawn_monster(path, Vector3(0.0, SPAWN_Y, 0.0))
		monster.take_hit(5, Vector3.RIGHT, 1.0, 0.0)
		assert_eq(monster.health, monster.stats.max_health - 5, "%s takes damage" % path)
		var meshes: Array[Node] = (monster.get_node("Visual") as Node3D).find_children("*", "MeshInstance3D", true, false)
		assert_not_null((meshes[0] as MeshInstance3D).material_overlay, "%s has the hit-flash overlay" % path)
		monster.queue_free()
	return true


## The hero's attack box (mask 4), placed where a combo hit lands from melee distance, must touch every hurtbox.
func test_hero_hitbox_reaches_every_monster_hurtbox() -> bool:
	var at: float = 0.0
	for path: String in MONSTERS:
		var monster: Enemy = _spawn_monster(path, Vector3(at, SPAWN_Y, 0.0))
		var probe: Area3D = Area3D.new()
		probe.collision_layer = 0
		probe.collision_mask = 4
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = HERO_HITBOX
		shape.shape = box
		probe.add_child(shape)
		# hero stands STOP_DISTANCE_X to the left; its box centre is 0.3 + reach / 2 = 0.9 m ahead of it (hero.gd _start_attack)
		probe.position = Vector3(at - Enemy.STOP_DISTANCE_X + HERO_HITBOX_OFFSET_X, SPAWN_Y, 0.0)
		add_child(probe)
		await physics_frames(3)
		assert_true(probe.get_overlapping_areas().has(monster.get_node("Hurtbox")), "%s hurtbox is hit from melee range" % path)
		at += 6.0
	return true

