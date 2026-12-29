class_name StageDressing
extends Node3D
## Greybox scenery for Lantern Street: cobbles and a backdrop wall (shopfronts: T15b). Pure decoration:
## no physics bodies and no lights (Compatibility/web renderer, ADR 001); materials are shared.

const STREET_START_X: float = -20.0
const STREET_END_X: float = 68.0
const STREET_DEPTH: float = 12.0  # reaches the backdrop: no bare ground seam behind the shops
const STREET_CENTRE_Z: float = -1.5
const STREET_THICKNESS: float = 0.01  # not 0: coplanar with the ground top would z-fight
const BACKDROP_Z: float = -6.0
const BACKDROP_HEIGHT: float = 6.0
const BACKDROP_THICKNESS: float = 0.4
const STREET_COLOR: Color = Color(0.26, 0.23, 0.22)
const BACKDROP_COLOR: Color = Color(0.16, 0.17, 0.24)

const _NO_SHADOW: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _materials: Dictionary = {}


func _ready() -> void:
	var length: float = STREET_END_X - STREET_START_X
	var centre_x: float = (STREET_START_X + STREET_END_X) * 0.5
	var street_size: Vector3 = Vector3(length, STREET_THICKNESS, STREET_DEPTH)
	_add_box("Street", street_size, Vector3(centre_x, STREET_THICKNESS * 0.5, STREET_CENTRE_Z), STREET_COLOR).cast_shadow = _NO_SHADOW
	var wall: Vector3 = Vector3(length, BACKDROP_HEIGHT, BACKDROP_THICKNESS)
	_add_box("Backdrop", wall, Vector3(centre_x, BACKDROP_HEIGHT * 0.5, BACKDROP_Z), BACKDROP_COLOR).cast_shadow = _NO_SHADOW


func _add_box(label: String, size: Vector3, at: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _add_mesh(label, mesh, at, color, parent)


func _add_mesh(label: String, mesh: Mesh, at: Vector3, color: Color, parent: Node) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		_materials[color] = material
	return _materials[color]
