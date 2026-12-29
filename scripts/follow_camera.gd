class_name FollowCamera
extends Camera3D
## Side-view brawler camera: follows the target on X (and optionally Z).

@export var target: Node3D
@export var offset: Vector3 = Vector3(0.0, 2.6, 7.5)
@export var follow_speed: float = 6.0
@export var follow_depth: bool = false
@export var focus_height: float = 1.2
## Screen-lock limits for the focus X; min_x == max_x pins the camera.
@export var min_x: float = -INF
@export var max_x: float = INF


func _ready() -> void:
	top_level = true
	if target != null:
		var focus: Vector3 = _focus_point()
		global_position = focus + offset
		look_at(focus)


func _process(delta: float) -> void:
	if target == null:
		return
	var focus: Vector3 = _focus_point()
	global_position = global_position.lerp(focus + offset, clampf(follow_speed * delta, 0.0, 1.0))
	look_at(focus)


func _focus_point() -> Vector3:
	var depth: float = target.global_position.z if follow_depth else 0.0
	var x: float = clampf(target.global_position.x, min_x, max_x)
	return Vector3(x, focus_height, depth)
