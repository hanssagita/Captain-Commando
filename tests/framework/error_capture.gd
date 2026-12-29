extends Logger
## Captures every error Godot logs (SCRIPT ERROR, push_error, engine ERROR) so the runner
## can fail the test that produced it. Godot's exit code never reflects these on its own.
## Logger callbacks can arrive from any thread, so access is guarded by a mutex.

var _mutex: Mutex = Mutex.new()
var _errors: Array[String] = []
var _ignore_patterns: PackedStringArray = PackedStringArray()


func set_ignore_patterns(patterns: PackedStringArray) -> void:
	_ignore_patterns = patterns


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var text: String = "%s:%d %s(): %s" % [file, line, function, rationale if not rationale.is_empty() else code]
	for pattern: String in _ignore_patterns:
		if text.contains(pattern):
			return
	_mutex.lock()
	_errors.append(text)
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


## Returns and clears the errors captured since the last call.
func take() -> Array[String]:
	_mutex.lock()
	var taken: Array[String] = _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return taken
