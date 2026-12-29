extends Node
## Autoload "DebugBridge": exposes game state to automated playtests and AI agents.
##
## Any node in the group `debug_state` that has `get_debug_state() -> Dictionary` is
## reported under its node name. In debug web builds the snapshot is published to the page:
##   window.__oni_state           nested object  {frame, fps, time_scale, ready, Hero: {...}}
##   window.render_game_to_text() flat JSON     {"Hero.x": 1.2, "Enemy_1.health": 60, ...}
## (the second form is what the web-game-playtest skill's expectState reads).
## Release builds and non-web platforms skip publishing entirely, so this costs nothing there.

const GROUP: StringName = &"debug_state"
const PUBLISH_EVERY_FRAMES: int = 6
const FLOAT_DECIMALS: float = 0.001

var _publish: bool = false
var _frame: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_publish = OS.has_feature("web") and OS.is_debug_build()
	if _publish:
		JavaScriptBridge.eval(init_script(), true)


## JS run once at boot: the state global (plus its legacy alias) and the flat reader.
static func init_script() -> String:
	return """
			window.__oni_state = {ready: false};
			window.__cc_state = window.__oni_state;
			window.render_game_to_text = function () {
				const flat = {};
				const walk = (prefix, value) => {
					if (value !== null && typeof value === 'object' && !Array.isArray(value)) {
						for (const [k, v] of Object.entries(value)) walk(prefix ? prefix + '.' + k : k, v);
					} else { flat[prefix] = value; }
				};
				walk('', window.__oni_state);
				return JSON.stringify(flat);
			};
		"""


## JS that publishes one snapshot (`json` is the snapshot as JSON text).
static func publish_script(json: String) -> String:
	return "window.__oni_state = %s; window.__cc_state = window.__oni_state;" % json


func _process(_delta: float) -> void:
	_frame += 1
	if _publish and _frame % PUBLISH_EVERY_FRAMES == 0:
		JavaScriptBridge.eval(publish_script(JSON.stringify(snapshot())), true)


## Current state of every provider, plus engine counters. Also used by headless tests.
func snapshot() -> Dictionary:
	var state: Dictionary = {
		"ready": true,
		"frame": _frame,
		"fps": Engine.get_frames_per_second(),
		"time_scale": Engine.time_scale,
	}
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node.has_method("get_debug_state"):
			state[String(node.name)] = _rounded(node.call("get_debug_state"))
	return state


func _rounded(values: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in values:
		var value: Variant = values[key]
		out[key] = snappedf(value, FLOAT_DECIMALS) if value is float else value
	return out
