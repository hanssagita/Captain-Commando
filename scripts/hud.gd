class_name Hud
extends CanvasLayer
## Heads-up display, built in code (no textures). Hero HP is top-left, the last enemy hit top-right.
## Every Control ignores the mouse so the touch joystick and buttons underneath keep working.

const HUD_LAYER: int = 0  # TouchLayer is layer 1, so the touch buttons always draw on top
const MARGIN: int = 24
const ENEMY_BAR_HIDE_TIME: float = 2.0
const FONT_SIZE: int = 28
const OUTLINE_SIZE: int = 6
const BAR_SIZE: Vector2 = Vector2(280, 28)
const BAR_STEP: float = 0.0001
const HERO_COLOR: Color = Color(0.25, 0.8, 0.35)
const ENEMY_COLOR: Color = Color(0.9, 0.25, 0.2)
const TRACK_COLOR: Color = Color(0.05, 0.05, 0.08, 0.85)

@export var hero: Hero
@export var stage: StageManager

var hero_bar: ProgressBar
var enemy_bar: ProgressBar
var enemy_name: Label
var enemy_panel: VBoxContainer

var _enemy_timer: float = 0.0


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
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_make_enemy_panel())
	margin.add_child(row)
	add_child(margin)
	for control: Control in margin.find_children("*", "Control", true, false) + [margin]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero != null:
		hero.health_changed.connect(_on_hero_health_changed)
		_on_hero_health_changed(hero.health, Hero.MAX_HEALTH)
	if stage != null:
		stage.enemy_spawned.connect(track)


func _process(delta: float) -> void:
	if enemy_panel.visible:
		_enemy_timer -= delta
		enemy_panel.visible = _enemy_timer > 0.0


## Show this enemy's bar whenever it takes damage (safe to call twice).
func track(enemy: Enemy) -> void:
	if not enemy.damaged.is_connected(_on_enemy_damaged):
		enemy.damaged.connect(_on_enemy_damaged)


func get_debug_state() -> Dictionary:
	return {"hero_bar": hero_bar.value, "enemy_bar": enemy_bar.value, "enemy_visible": enemy_panel.visible}


func _make_enemy_panel() -> VBoxContainer:
	enemy_panel = VBoxContainer.new()
	enemy_panel.visible = false
	enemy_name = Label.new()
	enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_name.add_theme_font_size_override("font_size", FONT_SIZE)
	enemy_name.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	enemy_name.add_theme_color_override("font_outline_color", Color.BLACK)
	enemy_bar = _make_bar(ENEMY_COLOR)
	enemy_panel.add_child(enemy_name)
	enemy_panel.add_child(enemy_bar)
	return enemy_panel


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


func _on_enemy_damaged(enemy: Enemy) -> void:
	enemy_name.text = enemy.stats.display_name
	enemy_bar.value = float(enemy.health) / maxf(1.0, float(enemy.stats.max_health))
	enemy_panel.visible = true
	_enemy_timer = ENEMY_BAR_HIDE_TIME
