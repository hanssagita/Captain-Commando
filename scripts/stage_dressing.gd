class_name StageDressing
extends Node3D
## Greybox scenery for Lantern Street: cobbles, a backdrop wall, shopfronts, paper lanterns and the
## torii gate at the stage end. Pure decoration: no physics bodies and no lights (Compatibility/web
## renderer, ADR 001); lanterns are emissive unshaded spheres; materials are shared.

const SIGN_TEXT: String = "STILL IN DEVELOPMENT"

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
const LANTERN_FIRST_X: float = -18.0
const LANTERN_SPACING: float = 6.0
const LANTERN_COUNT: int = 15
const MIN_LANTERNS: int = 8
const LANTERN_Z: float = -3.8
const LANTERN_RADIUS: float = 0.28
const LANTERN_HEIGHT: float = 2.6
const POLE_HEIGHT: float = 2.3
const POLE_RADIUS: float = 0.05
const LANTERN_COLOR: Color = Color(1.0, 0.62, 0.25)
const GATE_Z: float = -3.9
const GATE_HALF_SPAN: float = 3.5
const GATE_HEIGHT: float = 5.0
const PILLAR_SIZE: Vector3 = Vector3(0.45, GATE_HEIGHT, 0.3)
const KASAGI_SIZE: Vector3 = Vector3(8.6, 0.4, 0.5)
const NUKI_SIZE: Vector3 = Vector3(7.0, 0.3, 0.25)
const NUKI_Y: float = 4.2
const GATE_COLOR: Color = Color(0.72, 0.16, 0.12)
const SIGN_Y: float = 2.2  # low: the END banner at the top of the screen must not overlap it
const SIGN_MIN_DROP: float = 1.5
const SIGN_PIXEL_SIZE: float = 0.012
const SIGN_FONT_SIZE: int = 36  # ~5.6 m wide: fits between the pillars (6.55 m)
const SIGN_COLOR: Color = Color(1.0, 0.9, 0.6)
const WALL_COLORS: Array[Color] = [Color(0.36, 0.27, 0.20), Color(0.25, 0.28, 0.38), Color(0.40, 0.36, 0.30)]
const STREET_COLOR: Color = Color(0.26, 0.23, 0.22)
const BACKDROP_COLOR: Color = Color(0.16, 0.17, 0.24)

const _NO_SHADOW: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Optional: the Stage whose `stage_ended` reveals the gate sign.
@export var stage: StageManager

var _materials: Dictionary = {}
var _gate_sign: Label3D
## Lantern positions as built (the headless dummy renderer does not store MultiMesh transforms).
var lantern_positions: Array[Vector3] = []


func _ready() -> void:
	var length: float = STREET_END_X - STREET_START_X
	var centre_x: float = (STREET_START_X + STREET_END_X) * 0.5
	var street_size: Vector3 = Vector3(length, STREET_THICKNESS, STREET_DEPTH)
	_add_box("Street", street_size, Vector3(centre_x, STREET_THICKNESS * 0.5, STREET_CENTRE_Z), STREET_COLOR).cast_shadow = _NO_SHADOW
	var wall: Vector3 = Vector3(length, BACKDROP_HEIGHT, BACKDROP_THICKNESS)
	_add_box("Backdrop", wall, Vector3(centre_x, BACKDROP_HEIGHT * 0.5, BACKDROP_Z), BACKDROP_COLOR).cast_shadow = _NO_SHADOW
	for index: int in SHOP_COUNT:
		_add_shopfront(index)
	_add_lanterns()
	_add_gate()
	if stage != null:
		stage.stage_ended.connect(_on_stage_ended)


func _on_stage_ended() -> void:
	_gate_sign.visible = true


func _add_lanterns() -> void:
	var xs: Array[float] = []
	for index: int in LANTERN_COUNT:
		var x: float = LANTERN_FIRST_X + index * LANTERN_SPACING
		if absf(x - StageManager.END_X) > GATE_HALF_SPAN + 1.0:  # keep the gate clear
			xs.append(x)
	var globes: SphereMesh = SphereMesh.new()
	globes.radius = LANTERN_RADIUS
	globes.height = LANTERN_RADIUS * 2.0
	globes.radial_segments = 8
	globes.rings = 4
	var poles: CylinderMesh = CylinderMesh.new()
	poles.top_radius = POLE_RADIUS
	poles.bottom_radius = POLE_RADIUS
	poles.height = POLE_HEIGHT
	poles.radial_segments = 6
	for x: float in xs:
		lantern_positions.append(Vector3(x, LANTERN_HEIGHT, LANTERN_Z))
	_add_multimesh("LanternPoles", poles, xs, POLE_HEIGHT * 0.5, _material(ROOF_COLOR))
	var glow: StandardMaterial3D = _material(LANTERN_COLOR)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_multimesh("Lanterns", globes, xs, LANTERN_HEIGHT, glow)


func _add_multimesh(label: String, mesh: Mesh, xs: Array[float], y: float, material: Material) -> void:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = xs.size()
	for index: int in xs.size():
		multi.set_instance_transform(index, Transform3D(Basis(), Vector3(xs[index], y, LANTERN_Z)))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = _NO_SHADOW
	add_child(instance)


func _add_gate() -> void:
	var gate: Node3D = Node3D.new()
	gate.name = "Gate"
	gate.position = Vector3(StageManager.END_X, 0.0, GATE_Z)
	add_child(gate)
	_add_box("PillarL", PILLAR_SIZE, Vector3(-GATE_HALF_SPAN, GATE_HEIGHT * 0.5, 0.0), GATE_COLOR, gate)
	_add_box("PillarR", PILLAR_SIZE, Vector3(GATE_HALF_SPAN, GATE_HEIGHT * 0.5, 0.0), GATE_COLOR, gate)
	_add_box("Kasagi", KASAGI_SIZE, Vector3(0.0, GATE_HEIGHT + KASAGI_SIZE.y * 0.5, 0.0), ROOF_COLOR, gate)
	_add_box("Nuki", NUKI_SIZE, Vector3(0.0, NUKI_Y, 0.0), GATE_COLOR, gate)
	_gate_sign = Label3D.new()
	_gate_sign.name = "Sign"
	_gate_sign.text = SIGN_TEXT
	_gate_sign.pixel_size = SIGN_PIXEL_SIZE
	_gate_sign.font_size = SIGN_FONT_SIZE
	_gate_sign.modulate = SIGN_COLOR
	_gate_sign.shaded = false
	_gate_sign.position = Vector3(0.0, SIGN_Y, PILLAR_SIZE.z * 0.5 + 0.05)
	_gate_sign.visible = false
	gate.add_child(_gate_sign)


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
