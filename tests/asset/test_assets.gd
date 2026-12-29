extends TestCase
## Godot side of the asset gate: every spec in res://assets/specs/*.json must import,
## instantiate, have the right size and expose the required animation clips.
## The Blender side (blender/validate_asset.py) checks triangles, origin and budgets.

const SPEC_DIR: String = "res://assets/specs"
## Blender and Godot measure the same mesh; allow for import rounding.
const HEIGHT_SLACK_M: float = 0.05


func test_every_spec_imports_and_matches() -> bool:
	var specs: Array[Dictionary] = _load_specs()
	assert_gt(specs.size(), 0, "at least one asset spec")
	for spec: Dictionary in specs:
		await _check_spec(spec)
	return true


func _load_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for file: String in DirAccess.get_files_at(SPEC_DIR):
		if not file.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPEC_DIR.path_join(file)))
		if parsed is Dictionary:
			specs.append(parsed)
		else:
			fail("%s is not a JSON object" % file)
	return specs


func _check_spec(spec: Dictionary) -> void:
	var id: String = spec.get("id", "?")
	var packed: PackedScene = load("res://" + String(spec["glb"])) as PackedScene
	assert_not_null(packed, "%s GLB imports as PackedScene" % id)
	if packed == null:
		return
	var model: Node3D = packed.instantiate() as Node3D
	add_child(model)
	await physics_frames(1)
	var bounds: AABB = _mesh_bounds(model)
	var height: Array = spec["height_m"]
	assert_true(bounds.size.y >= float(height[0]) - HEIGHT_SLACK_M and bounds.size.y <= float(height[1]) + HEIGHT_SLACK_M,
		"%s height %.3f within %s" % [id, bounds.size.y, height])
	var clips: PackedStringArray = _animation_names(model)
	for required: String in spec.get("required_animations", []):
		assert_true(clips.has(required), "%s has animation '%s' (found %s)" % [id, required, clips])
	model.queue_free()
	if spec.has("godot_scene"):
		var wrapper: PackedScene = load("res://" + String(spec["godot_scene"])) as PackedScene
		assert_not_null(wrapper, "%s wrapper scene loads" % id)
		if wrapper != null:
			var instance: Node = wrapper.instantiate()
			assert_not_null(instance, "%s wrapper scene instantiates" % id)
			instance.free()


func _mesh_bounds(root: Node3D) -> AABB:
	var merged: AABB = AABB()
	var first: bool = true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		var box: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		merged = box if first else merged.merge(box)
		first = false
	return merged


func _animation_names(root: Node) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for node: Node in root.find_children("*", "AnimationPlayer", true, false):
		names.append_array((node as AnimationPlayer).get_animation_list())
	return names
