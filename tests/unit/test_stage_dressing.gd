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
	var scene_sign: Label3D = scene_dressing.get_node("Gate/Sign") as Label3D
	assert_not_null((scene_dressing as StageDressing).stage, "Dressing is wired to the Stage")
	assert_false(scene_sign.visible, "scene sign hidden at the start")
	(main.get_node("Stage") as StageManager).stage_ended.emit()
	assert_true(scene_sign.visible, "scene sign shown when the real Stage ends")
	return true


func test_lanterns_light_the_street_without_lights() -> bool:
	var lanterns: MultiMeshInstance3D = dressing.get_node_or_null("Lanterns") as MultiMeshInstance3D
	assert_not_null(lanterns, "Lanterns multimesh")
	var count: int = lanterns.multimesh.instance_count
	assert_true(count >= StageDressing.MIN_LANTERNS, "at least %d lanterns, got %d" % [StageDressing.MIN_LANTERNS, count])
	assert_eq(lanterns.get_children().size(), 0, "one draw call, no per-lantern nodes")
	assert_eq(dressing.lantern_positions.size(), count, "one position per instance")
	for position: Vector3 in dressing.lantern_positions:
		assert_lt(position.z, -Hero.LANE_HALF_DEPTH, "lantern at x=%s is behind the lane" % position.x)
		assert_gt(absf(position.x - StageManager.END_X), StageDressing.GATE_HALF_SPAN, "lantern at x=%s is clear of the gate" % position.x)
	return true


func test_torii_gate_stands_at_the_stage_end_behind_the_lane() -> bool:
	var gate: Node3D = dressing.get_node_or_null("Gate") as Node3D
	assert_not_null(gate, "Gate")
	assert_eq(gate.position.x, StageManager.END_X, "gate centred on the end x")
	assert_lt(gate.position.z, -Hero.LANE_HALF_DEPTH, "gate is behind the lane edge")
	for part: String in ["PillarL", "PillarR", "Kasagi", "Nuki"]:
		assert_not_null(gate.get_node_or_null(part), "gate has %s" % part)
	return true


func test_gate_sign_hangs_clear_of_the_hud_banner() -> bool:
	# The END banner sits near the top of the screen; at the gate's depth ~60 px/m, so the sign must hang >= 1.5 m under the nuki.
	assert_true(StageDressing.NUKI_Y - StageDressing.SIGN_Y >= StageDressing.SIGN_MIN_DROP, "sign hangs at least SIGN_MIN_DROP under the nuki")
	return true


func test_gate_sign_stays_hidden_until_the_stage_ends() -> bool:
	var stage: StageManager = StageManager.new()
	var scenery: StageDressing = StageDressing.new()
	scenery.stage = stage
	add_child(scenery)
	var sign_label: Label3D = scenery.get_node("Gate/Sign") as Label3D
	assert_eq(sign_label.text, StageDressing.SIGN_TEXT, "sign text")
	assert_false(sign_label.visible, "hidden while the stage is running")
	stage.stage_ended.emit()
	assert_true(sign_label.visible, "shown once the stage has ended")
	stage.free()
	return true
