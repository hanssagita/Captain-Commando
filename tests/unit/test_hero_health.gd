extends TestCase
## Hero health: take_hit, HURT stagger, i-frames, death (scripts/hero.gd).

const MAIN_SCENE: String = "res://scenes/main.tscn"
const LAND_FRAMES: int = 90
const FRAME: float = 1.0 / 60.0

var main: Node3D
var hero: Hero
var touch: TouchControls


func before_each() -> void:
	main = spawn(MAIN_SCENE) as Node3D
	hero = main.get_node("Hero") as Hero
	touch = main.get_node("TouchLayer/TouchControls") as TouchControls
	await wait_until(func() -> bool: return hero.is_on_floor(), LAND_FRAMES)


func after_each() -> void:
	touch.move_vector = Vector2.ZERO
	touch.attack_pressed = false


func test_hit_reduces_health_and_staggers() -> bool:
	var seen: Array[int] = []
	hero.health_changed.connect(func(current: int, _max: int) -> void: seen.append(current))
	hero.take_hit(10, Vector3.LEFT, 2.0, 0.0)
	assert_eq(hero.health, Hero.MAX_HEALTH - 10, "health after hit")
	assert_eq(hero.state, Hero.State.HURT, "state HURT")
	assert_eq(seen, [Hero.MAX_HEALTH - 10], "health_changed emitted once")
	assert_eq(hero.velocity.x, -2.0, "knockback applied")
	return true


func test_iframes_ignore_second_hit_then_expire() -> bool:
	hero.take_hit(10, Vector3.LEFT, 0.0, 0.0)
	hero.take_hit(10, Vector3.LEFT, 0.0, 0.0)
	assert_eq(hero.health, Hero.MAX_HEALTH - 10, "second hit ignored during i-frames")
	await physics_frames(int(Hero.IFRAME_TIME / FRAME) + 6)
	hero.take_hit(10, Vector3.LEFT, 0.0, 0.0)
	assert_eq(hero.health, Hero.MAX_HEALTH - 20, "hit lands after i-frames")
	assert_eq(hero.state, Hero.State.HURT, "hurt again")
	await physics_frames(int(Hero.HURT_TIME / FRAME) + 6)
	assert_eq(hero.state, Hero.State.FREE, "stagger ends")
	return true


func test_hit_cancels_attack_and_combo() -> bool:
	touch.attack_pressed = true
	await wait_until(func() -> bool: return hero.state == Hero.State.ATTACK, 10)
	touch.attack_pressed = false
	hero.take_hit(5, Vector3.LEFT, 0.0, 0.0)
	assert_eq(hero.state, Hero.State.HURT, "attack interrupted")
	assert_eq(hero.combo_index, -1, "combo reset")
	return true


func test_death_emits_once_and_blocks_input() -> bool:
	var deaths: Array[int] = []
	var changes: Array[int] = []
	hero.died.connect(func() -> void: deaths.append(1))
	hero.health_changed.connect(func(current: int, _max: int) -> void: changes.append(current))
	hero.take_hit(Hero.MAX_HEALTH + 50, Vector3.LEFT, 0.0, 0.0)
	assert_eq(hero.health, 0, "health clamps at 0")
	assert_eq(hero.state, Hero.State.DEAD, "state DEAD")
	await physics_frames(int(Hero.IFRAME_TIME / FRAME) + 6)
	hero.take_hit(10, Vector3.LEFT, 0.0, 0.0)
	assert_eq(deaths.size(), 1, "died emitted once")
	assert_eq(changes, [0], "no health_changed after death")
	var x_before: float = hero.position.x
	touch.move_vector = Vector2(1, 0)
	await physics_frames(30)
	assert_near(hero.position.x, x_before, 0.05, "dead hero ignores input")
	return true


func test_hurtbox_layer_and_debug_state() -> bool:
	var hurtbox: Area3D = hero.get_node("Hurtbox") as Area3D
	assert_eq(hurtbox.collision_layer, 8, "hero hurtbox on layer 8")
	assert_eq(hurtbox.collision_mask, 0, "hurtbox sees nothing")
	var state: Dictionary = hero.get_debug_state()
	assert_eq(state["health"], Hero.MAX_HEALTH, "debug health")
	assert_true(hero.is_in_group(&"hero"), "hero in group 'hero'")
	hero.take_hit(7, Vector3.LEFT, 0.0, 0.0)
	assert_eq(hero.get_debug_state()["health"], Hero.MAX_HEALTH - 7, "debug health tracks damage")
	return true
