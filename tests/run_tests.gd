extends SceneTree
## Headless test runner with a real exit code.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- \
##         [--suite unit|asset|all|selftest] [--filter text] [--report C:/abs/report.json]
##
## Discovers res://tests/<suite>/test_*.gd (each extends TestCase), runs every `test_*`
## method on a fresh instance inside the tree, and exits 1 if any test failed, crashed,
## logged an error or timed out; 0 only when at least one test ran and all passed.
## --fixed-fps 60 makes every frame exactly 1/60 s, so physics tests are deterministic and
## run faster than real time.

const SUITES: Dictionary = {
	"unit": ["res://tests/unit"],
	"asset": ["res://tests/asset"],
	"all": ["res://tests/unit", "res://tests/asset"],
	"selftest": ["res://tests/framework/selftest"],
}
const TEST_TIMEOUT_SEC: float = 30.0
const ErrorCapture: GDScript = preload("res://tests/framework/error_capture.gd")
## Engine messages that are not test failures (see godot-gdscript-headless-testing).
const IGNORED_ERRORS: PackedStringArray = ["resources still in use at exit"]

var _capture: Logger
var _results: Array[Dictionary] = []
var _current: String = ""
var _finished: bool = false


func _initialize() -> void:
	_capture = ErrorCapture.new()
	_capture.set_ignore_patterns(IGNORED_ERRORS)
	OS.add_logger(_capture)
	var args: Dictionary = _parse_args(OS.get_cmdline_user_args())
	await process_frame
	var files: Array[String] = _discover(String(args.get("suite", "all")))
	if files.is_empty():
		_record("<discovery>", false, ["no test files found for suite '%s'" % args.get("suite", "all")], 0)
	for path: String in files:
		await _run_file(path, String(args.get("filter", "")))
	_finish(String(args.get("report", "")))


func _parse_args(raw: PackedStringArray) -> Dictionary:
	var parsed: Dictionary = {}
	var i: int = 0
	while i < raw.size():
		if raw[i].begins_with("--") and i + 1 < raw.size():
			parsed[raw[i].trim_prefix("--")] = raw[i + 1]
			i += 2
		else:
			i += 1
	return parsed


func _discover(suite: String) -> Array[String]:
	var files: Array[String] = []
	for dir: String in SUITES.get(suite, []):
		for file: String in DirAccess.get_files_at(dir):
			if file.begins_with("test_") and file.ends_with(".gd"):
				files.append(dir.path_join(file))
	files.sort()
	return files


func _run_file(path: String, filter: String) -> void:
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		_record(path, false, ["script failed to load (parse error?)"] + _capture.take(), 0)
		return
	for method: Dictionary in script.get_script_method_list():
		var name: String = method["name"]
		var test_id: String = "%s::%s" % [path.get_file().get_basename(), name]
		if not name.begins_with("test_") or (not filter.is_empty() and not test_id.contains(filter)):
			continue
		await _run_test(script, name, test_id)


func _run_test(script: GDScript, method: String, test_id: String) -> void:
	_current = test_id
	_capture.take()
	var case: TestCase = script.new() as TestCase
	if case == null:
		_record(test_id, false, ["test file does not extend TestCase"], 0)
		return
	root.add_child(case)
	var watchdog: SceneTreeTimer = create_timer(TEST_TIMEOUT_SEC, true, false, true)
	watchdog.timeout.connect(_on_timeout.bind(test_id))
	await case.before_each()
	var returned: Variant = await case.call(method)
	await case.after_each()
	Engine.time_scale = 1.0
	watchdog.timeout.disconnect(_on_timeout)
	var problems: Array[String] = case.failures.duplicate()
	if returned != true:
		problems.append("test did not reach `return true` (runtime error or missing return)")
	problems.append_array(_capture.take())
	_record(test_id, problems.is_empty(), problems, case.assertions)
	case.queue_free()
	await process_frame


func _record(test_id: String, ok: bool, problems: Array, assertions: int) -> void:
	_results.append({"test": test_id, "ok": ok, "problems": problems, "assertions": assertions})
	print("[%s] %s (%d assertions)" % ["PASS" if ok else "FAIL", test_id, assertions])
	for problem: Variant in problems:
		print("       - %s" % problem)


func _on_timeout(test_id: String) -> void:
	if _finished:
		return
	_record(test_id, false, ["timed out after %.0f s (an await never resumed?)" % TEST_TIMEOUT_SEC], 0)
	_finish("")


func _finish(report_path: String) -> void:
	if _finished:
		return
	_finished = true
	var passed: int = _results.filter(func(r: Dictionary) -> bool: return r["ok"]).size()
	var failed: int = _results.size() - passed
	var assertions: int = 0
	for r: Dictionary in _results:
		assertions += int(r["assertions"])
	print("Results: %d passed, %d failed, %d assertions" % [passed, failed, assertions])
	if not report_path.is_empty():
		var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"schema": "oni-godot-tests/1", "passed": passed,
				"failed": failed, "assertions": assertions, "results": _results}, "  "))
			file.close()
	OS.remove_logger(_capture)
	quit(1 if failed > 0 or passed == 0 else 0)
