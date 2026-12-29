class_name Hud
extends CanvasLayer
## Heads-up display, built in code (no textures). Hero HP is top-left.
## Every Control ignores the mouse so the touch joystick and buttons underneath keep working.

const HUD_LAYER: int = 0  # TouchLayer is layer 1, so the touch buttons always draw on top
const MARGIN: int = 24
const BAR_SIZE: Vector2 = Vector2(280, 28)
const BAR_STEP: float = 0.0001
const HERO_COLOR: Color = Color(0.25, 0.8, 0.35)
const TRACK_COLOR: Color = Color(0.05, 0.05, 0.08, 0.85)

@export var hero: Hero

var hero_bar: ProgressBar


func _ready() -> void:
	layer = HUD_LAYER
	add_to_group(&"debug_state")
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	var row: HBoxContainer = HBoxContainer.new()
	hero_bar = _make_bar(HERO_COLOR)
	row.add_child(hero_bar)
	margin.add_child(row)
	add_child(margin)
	for control: Control in margin.find_children("*", "Control", true, false) + [margin]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero != null:
		hero.health_changed.connect(_on_hero_health_changed)
		_on_hero_health_changed(hero.health, Hero.MAX_HEALTH)


func get_debug_state() -> Dictionary:
	return {"hero_bar": hero_bar.value}


func _make_bar(color: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = BAR_STEP
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	bar.add_theme_stylebox_override("fill", _flat_box(color))
	bar.add_theme_stylebox_override("background", _flat_box(TRACK_COLOR))
	return bar


func _flat_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	return box


func _on_hero_health_changed(current: int, maximum: int) -> void:
	hero_bar.value = float(current) / maxf(1.0, float(maximum))
