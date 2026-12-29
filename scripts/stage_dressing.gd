class_name StageDressing
extends Node3D
## Greybox scenery for Lantern Street: cobbles, a backdrop wall and shopfronts. Pure decoration:
## no physics bodies and no lights (Compatibility/web renderer, ADR 001); materials are shared.

const STREET_START_X: float = -30.0  # past the widest view from the left wall (21:9 phones, ~13 m half-width at the backdrop)
const STREET_END_X: float = 68.0
const STREET_DEPTH: float = 12.0  # reaches the backdrop: no bare ground seam behind the shops
const STREET_CENTRE_Z: float = -1.5
const STREET_THICKNESS: float = 0.01  # not 0: coplanar with the ground top would z-fight
const BACKDROP_Z: float = -6.0
const BACKDROP_HEIGHT: float = 6.0
const BACKDROP_THICKNESS: float = 0.4
const SHOP_FIRST_X: float = -15.0
const SHOP_SPACING: float = 9.0
const SHOP_COUNT: int = 9
const SHOP_Z: float = -5.0
const SHOP_SIZE: Vector3 = Vector3(6.0, 3.2, 1.6)
const ROOF_SIZE: Vector3 = Vector3(7.0, 1.2, 2.4)
const NOREN_SIZE: Vector3 = Vector3(2.2, 1.0, 0.06)
const ROOF_COLOR: Color = Color(0.13, 0.14, 0.18)
const NOREN_COLOR: Color = Color(0.45, 0.20, 0.18)
const WALL_COLORS: Array[Color] = [Color(0.36, 0.27, 0.20), Color(0.25, 0.28, 0.38), Color(0.40, 0.36, 0.30)]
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
	for index: int in SHOP_COUNT:
		_add_shopfront(index)


func _add_shopfront(index: int) -> void:
	var shop: Node3D = Node3D.new()
	shop.name = "Shop%d" % (index + 1)
	shop.position = Vector3(SHOP_FIRST_X + index * SHOP_SPACING, 0.0, SHOP_Z)
	add_child(shop)
	var wall_color: Color = WALL_COLORS[index % WALL_COLORS.size()]
	_add_box("Wall", SHOP_SIZE, Vector3(0.0, SHOP_SIZE.y * 0.5, 0.0), wall_color, shop)
	var roof: MeshInstance3D = _add_mesh("Roof", PrismMesh.new(), Vector3(0.0, SHOP_SIZE.y + ROOF_SIZE.y * 0.5, 0.0), ROOF_COLOR, shop)
	(roof.mesh as PrismMesh).size = ROOF_SIZE
	var noren_pos: Vector3 = Vector3(0.0, SHOP_SIZE.y * 0.5 - 0.3, SHOP_SIZE.z * 0.5 + NOREN_SIZE.z * 0.5)
	_add_box("Noren", NOREN_SIZE, noren_pos, NOREN_COLOR, shop)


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
