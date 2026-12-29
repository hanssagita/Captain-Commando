extends TestCase
## StageDressing: greybox Lantern Street. Pure scenery: no physics, no lights, few shared materials.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const MAX_MATERIALS: int = 12
const VIEW_HALF_WIDTH_AT_BACKDROP: float = 14.0  # 21:9 landscape phone, 13.2 m, plus margin

var dressing: StageDressing


func before_each() -> void:
	dressing = StageDressing.new()
	add_child(dressing)


func _materials() -> Array[Material]:
	var found: Array[Material] = []
	for node: Node in dressing.find_children("*", "MeshInstance3D", true, false):
		var material: Material = (node as MeshInstance3D).material_override
		if material != null and not found.has(material):
			found.append(material)
	return found


func test_street_and_backdrop_exist_and_cover_the_stage() -> bool:
	var street: MeshInstance3D = dressing.get_node("Street") as MeshInstance3D
	var backdrop: MeshInstance3D = dressing.get_node("Backdrop") as MeshInstance3D
	assert_not_null(street, "Street")
	assert_not_null(backdrop, "Backdrop")
	var reach: float = StageManager.END_X + StageManager.HERO_END_PAD
	assert_gt(street.position.x + (street.mesh as BoxMesh).size.x * 0.5, reach, "street reaches past the end wall")
	assert_lt(backdrop.position.z, -Hero.LANE_HALF_DEPTH, "backdrop sits behind the lane")
	return true


func test_shopfronts_line_the_street_with_roof_and_noren() -> bool:
	var shops: Array[Node] = dressing.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Shop"))
	assert_eq(shops.size(), StageDressing.SHOP_COUNT, "one node per shopfront")
	for shop: Node in shops:
		assert_not_null(shop.get_node_or_null("Wall"), "%s has a wall" % shop.name)
		assert_not_null(shop.get_node_or_null("Roof"), "%s has a roof" % shop.name)
		assert_not_null(shop.get_node_or_null("Noren"), "%s has a noren curtain" % shop.name)
	return true


func test_street_has_no_seam_and_sits_flush_with_the_ground() -> bool:
	var street: MeshInstance3D = dressing.get_node("Street") as MeshInstance3D
	var size: Vector3 = (street.mesh as BoxMesh).size
	var backdrop: MeshInstance3D = dressing.get_node("Backdrop") as MeshInstance3D
	assert_true(street.position.z - size.z * 0.5 <= backdrop.position.z, "street runs under the backdrop (no bare ground)")
	assert_true(street.position.z + size.z * 0.5 >= Hero.LANE_HALF_DEPTH, "street covers the whole lane")
	assert_true(street.position.x - size.x * 0.5 <= StageManager.START_LEFT_LIMIT - VIEW_HALF_WIDTH_AT_BACKDROP, "street extends past the widest view from the left wall")
	assert_lt(size.y, 0.02, "slab thin enough that feet do not visibly sink")
	assert_eq(street.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "big slab casts no shadow")
	assert_eq(backdrop.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "backdrop casts no shadow")
	return true


func test_shop_fronts_stay_behind_the_lane() -> bool:
	var front: float = StageDressing.SHOP_Z + StageDressing.SHOP_SIZE.z * 0.5 + StageDressing.NOREN_SIZE.z
	assert_lt(front, -Hero.LANE_HALF_DEPTH, "noren front is behind the lane edge")
	return true


func test_scenery_is_cheap_and_inert() -> bool:
	assert_eq(dressing.find_children("*", "Light3D", true, false).size(), 0, "no lights (Compatibility renderer, ADR 001)")
	assert_eq(dressing.find_children("*", "CollisionObject3D", true, false).size(), 0, "no physics bodies")
	assert_true(_materials().size() <= MAX_MATERIALS, "%d shared materials" % _materials().size())
	return true


func test_main_scene_uses_the_dressing_and_a_dusk_sky() -> bool:
	var main: Node3D = spawn(MAIN_SCENE) as Node3D
	assert_true(main.get_node_or_null("Dressing") is StageDressing, "main has the Dressing node")
	var environment: Environment = (main.get_node("WorldEnv") as WorldEnvironment).environment
	assert_eq(environment.ambient_light_source, Environment.AMBIENT_SOURCE_COLOR, "dusk ambient colour")
	var scene_dressing: Node = main.get_node("Dressing")
	assert_eq(scene_dressing.find_children("*", "Light3D", true, false).size(), 0, "the scene's dressing has no lights")
	assert_eq(scene_dressing.find_children("*", "CollisionObject3D", true, false).size(), 0, "the scene's dressing has no physics")
	return true
