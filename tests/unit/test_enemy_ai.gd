extends TestCase
## Enemy (scripts/enemy.gd): setup, approach and facing. Needs the hero in group 'hero'.

const ENEMY_SCENE: String = "res://scenes/enemy.tscn"
const HERO_SCENE: String = "res://scenes/hero_asahi.tscn"
const LAND_FRAMES: int = 90
const FPS: float = 60.0
const PRE_ACTIVE_MARGIN_FRAMES: int = 6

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
	hero.x_min = hero.position.x  # pinned: the enemy's own swings would knock the hero back
	hero.x_max = hero.position.x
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


func test_hit_damages_staggers_and_knocks_back() -> bool:
	var damaged: Array[int] = []
	enemy.damaged.connect(func(_e: Enemy) -> void: damaged.append(1))
	enemy.take_hit(10, Vector3.RIGHT, 3.0, 0.0)
	assert_eq(enemy.health, enemy.stats.max_health - 10, "health")
	assert_eq(enemy.state, Enemy.State.HURT, "state HURT")
	assert_eq(enemy.velocity.x, 3.0, "knockback x")
	assert_eq(damaged.size(), 1, "damaged emitted")
	await physics_frames(int(enemy.stats.stun_time * 60.0) + 8)
	assert_eq(enemy.state, Enemy.State.APPROACH, "stun ends, approach resumes")
	return true


func test_launch_sets_vertical_velocity() -> bool:
	enemy.take_hit(1, Vector3.LEFT, 1.0, 5.0)
	assert_eq(enemy.velocity.y, 5.0, "launch y")
	return true


func test_ko_emits_once_ignores_hits_and_frees() -> bool:
	var defeats: Array[int] = []
	enemy.defeated.connect(func(_e: Enemy) -> void: defeats.append(1))
	enemy.take_hit(enemy.stats.max_health + 50, Vector3.RIGHT, 2.0, 0.0)
	assert_eq(enemy.health, 0, "health clamps at 0")
	assert_eq(enemy.state, Enemy.State.DEAD, "state DEAD")
	enemy.take_hit(10, Vector3.RIGHT, 2.0, 0.0)
	assert_eq(defeats.size(), 1, "defeated emitted once")
	assert_eq(enemy.health, 0, "health unchanged by hit on corpse")
	assert_false(enemy.is_in_group(&"enemies"), "corpse leaves group enemies")
	await physics_frames(int(Enemy.KO_TIME * 60.0) + 20)
	assert_false(is_instance_valid(enemy), "freed after KO")
	return true


## Hero beside the enemy at melee distance, so the enemy starts its swing at once.
func _start_swing_next_to_hero() -> void:
	enemy.position = Vector3(1.3, 1.0, 0.0)
	await wait_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 60)


func test_attack_damages_hero_after_windup_not_before() -> bool:
	await _start_swing_next_to_hero()
	assert_eq(enemy.state, Enemy.State.WINDUP, "swing starts in range")
	await physics_frames(int(enemy.stats.windup * FPS) - PRE_ACTIVE_MARGIN_FRAMES)
	assert_eq(hero.health, Hero.MAX_HEALTH, "no damage during windup")
	await wait_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	assert_eq(hero.health, Hero.MAX_HEALTH - enemy.stats.damage, "damage once the swing is active")
	return true


func test_swing_misses_when_hero_steps_away() -> bool:
	await _start_swing_next_to_hero()
	hero.position.x -= 4.0
	assert_true(await wait_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 120), "swing completes")
	assert_eq(hero.health, Hero.MAX_HEALTH, "hero out of reach is unharmed")
	return true


func test_hit_during_windup_cancels_swing() -> bool:
	await _start_swing_next_to_hero()
	enemy.take_hit(1, Vector3.RIGHT, 0.0, 0.0)
	assert_eq(enemy.state, Enemy.State.HURT, "interrupted")
	assert_false(enemy.is_in_group(&"attacking"), "attack slot freed")
	await physics_frames(int((enemy.stats.windup + enemy.stats.active) * 60.0) + 10)
	assert_eq(hero.health, Hero.MAX_HEALTH, "cancelled swing never lands")
	return true


func test_hit_during_active_turns_hitbox_off_and_starts_cooldown() -> bool:
	await _start_swing_next_to_hero()
	await wait_until(func() -> bool: return enemy.state == Enemy.State.ACTIVE, 90)
	enemy.take_hit(1, Vector3.RIGHT, 0.0, 0.0)
	await physics_frames(int(enemy.stats.stun_time * FPS) + 10)
	assert_eq(enemy.state, Enemy.State.APPROACH, "cooldown running, not swinging again yet")
	assert_false(enemy.get_node("Hitbox").monitoring, "hitbox off")
	assert_false(enemy.is_in_group(&"attacking"), "slot freed when hit during the swing")
	return true


func test_windup_leans_back_as_telegraph() -> bool:
	await _start_swing_next_to_hero()
	await physics_frames(8)
	assert_lt((enemy.get_node("Visual") as Node3D).rotation.z, -0.05, "leans back while winding up")
	assert_true(enemy.is_in_group(&"attacking"), "holds an attack slot")
	return true


## Four enemies all start inside swing range (two per side, 1 m apart in Z so bodies do not overlap).
func _surround_hero() -> Array[Enemy]:
	hero.health = 1000
	hero.x_min = hero.position.x
	hero.x_max = hero.position.x
	var ring: Array[Enemy] = [enemy]
	enemy.position = Vector3(1.3, 1.0, 0.5)
	for at: Vector3 in [Vector3(1.3, 1.0, -0.5), Vector3(-1.3, 1.0, 0.5), Vector3(-1.3, 1.0, -0.5)]:
		ring.append(_place(ENEMY_SCENE, at) as Enemy)
	return ring


func test_at_most_two_enemies_attack_at_once() -> bool:
	_surround_hero()
	var most: int = 0
	for _i: int in 300:
		await physics_frames(1)
		most = maxi(most, get_tree().get_nodes_in_group(&"attacking").size())
	assert_eq(most, 2, "exactly two attackers at the peak, never more")
	return true


func test_held_back_enemies_get_a_turn() -> bool:
	var ring: Array[Enemy] = _surround_hero()
	await physics_frames(2)
	var waiting: int = ring.filter(func(e: Enemy) -> bool: return e.state == Enemy.State.APPROACH).size()
	assert_eq(waiting, 2, "two enemies hold back while two take the slots")
	var swung: Dictionary = {}
	for _i: int in 900:
		await physics_frames(1)
		for e: Enemy in ring:
			if e.state == Enemy.State.WINDUP:
				swung[e] = true
	assert_eq(swung.size(), 4, "every enemy eventually gets a slot")
	return true


func test_slot_is_released_on_lethal_hit_and_after_a_full_swing() -> bool:
	await _start_swing_next_to_hero()
	enemy.take_hit(enemy.stats.max_health + 1, Vector3.RIGHT, 0.0, 0.0)
	assert_false(enemy.is_in_group(&"attacking"), "slot freed on KO")
	var other: Enemy = _place(ENEMY_SCENE, Vector3(1.3, 1.0, 0.0)) as Enemy
	await wait_until(func() -> bool: return other.state == Enemy.State.RECOVER, 120)
	await wait_until(func() -> bool: return other.state == Enemy.State.APPROACH, 120)
	assert_false(other.is_in_group(&"attacking"), "slot freed after a full swing")
	return true


func test_launcher_knocks_down_then_enemy_wakes_and_fights() -> bool:
	enemy.position = Vector3(6.0, 1.0, 0.0)
	enemy.take_hit(5, Vector3.RIGHT, 1.0, 5.0)
	assert_eq(enemy.state, Enemy.State.DOWN, "launcher -> DOWN")
	enemy.take_hit(5, Vector3.RIGHT, 1.0, 0.0)
	assert_eq(enemy.health, enemy.stats.max_health - 5, "no juggle: hits ignored while down")
	await wait_until(func() -> bool: return enemy.state == Enemy.State.APPROACH, 180)
	assert_eq(enemy.state, Enemy.State.APPROACH, "gets back up")
	enemy.take_hit(5, Vector3.RIGHT, 0.0, 0.0)
	assert_eq(enemy.health, enemy.stats.max_health - 5, "wake-up invulnerability")
	await physics_frames(int(Enemy.WAKE_INVULN_TIME * FPS) + 6)
	enemy.take_hit(5, Vector3.RIGHT, 0.0, 0.0)
	assert_eq(enemy.health, enemy.stats.max_health - 10, "vulnerable again after the wake-up window")
	return true


func test_lethal_launcher_kills_instead_of_knocking_down() -> bool:
	enemy.take_hit(enemy.stats.max_health, Vector3.RIGHT, 1.0, 5.0)
	assert_eq(enemy.state, Enemy.State.DEAD, "dead, not DOWN")
	return true


func test_down_timer_counts_only_after_landing() -> bool:
	enemy.position = Vector3(6.0, 1.0, 0.0)
	enemy.take_hit(5, Vector3.RIGHT, 0.0, 5.0)
	await physics_frames(int(Enemy.DOWN_TIME * FPS) + 5)
	assert_eq(enemy.state, Enemy.State.DOWN, "still down: airtime does not count toward DOWN_TIME")
	return true


func test_launcher_cancels_swing_and_frees_slot() -> bool:
	await _start_swing_next_to_hero()
	enemy.take_hit(1, Vector3.RIGHT, 0.0, 5.0)
	assert_false(enemy.is_in_group(&"attacking"), "slot freed")
	assert_false(enemy.get_node("Hitbox").monitoring, "hitbox off")
	return true


func test_falling_out_of_the_world_counts_as_defeated() -> bool:
	var defeats: Array[int] = []
	enemy.defeated.connect(func(_e: Enemy) -> void: defeats.append(1))
	enemy.take_hit(1, Vector3.RIGHT, 0.0, 5.0)
	enemy.position.y = Enemy.FALL_KILL_Y - 1.0
	await physics_frames(3)
	assert_eq(defeats.size(), 1, "defeated once so the stage cannot soft-lock")
	assert_eq(enemy.state, Enemy.State.DEAD, "dead")
	return true


func test_every_monster_stats_resource_is_sane_and_distinct() -> bool:
	var names: Array[String] = []
	for kind: String in ["oni", "oni_blue", "karakasa", "kappa"]:
		var stats: EnemyStats = load("res://scripts/stats/%s.tres" % kind) as EnemyStats
		assert_not_null(stats, "%s loads as EnemyStats" % kind)
		if stats == null:
			continue
		assert_true(stats.max_health > 0 and stats.max_health <= 200, "%s health in range" % kind)
		assert_true(stats.move_speed > 0.0 and stats.move_speed <= 6.0, "%s speed in range" % kind)
		assert_true(stats.windup <= 1.5 and stats.cooldown > 0.3 and stats.stun_time > 0.1, "%s timings in range" % kind)
		assert_true(stats.damage < 30 and stats.knockback > 0.0, "%s damage / knockback" % kind)
		assert_eq(stats.hop, kind == "karakasa", "%s hop flag" % kind)
		assert_eq(stats.lunge_speed > 0.0, kind == "karakasa" or kind == "kappa", "%s lunge flag" % kind)
		assert_gt(stats.windup, 0.1, "%s windup is long enough to read" % kind)
		assert_gt(stats.active, 0.05, "%s active window" % kind)
		assert_gt(stats.recovery, 0.2, "%s recovery (punish window)" % kind)
		assert_gt(stats.damage, 0, "%s damage" % kind)
		assert_gt(stats.reach, 0.5, "%s reach" % kind)
		assert_true(stats.attack_range >= Enemy.STOP_DISTANCE_X, "%s starts swings from at least stop distance" % kind)
		assert_false(names.has(stats.display_name), "%s has a unique name" % kind)
		names.append(stats.display_name)
	assert_eq(names.size(), 4, "four monster types")
	return true


func test_karakasa_hops_while_approaching() -> bool:
	var hopper: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	hopper.stats = load("res://scripts/stats/karakasa.tres") as EnemyStats
	hopper.position = Vector3(10.0, 1.0, -1.5)
	add_child(hopper)
	var top: float = 0.0
	for _i: int in 60:
		await physics_frames(1)
		top = maxf(top, (hopper.get_node("Visual") as Node3D).position.y)
	assert_gt(top, 0.1, "visual bobs upward while hopping")
	return true

