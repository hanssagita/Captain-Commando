extends SceneTree
## Compiles GDScript files and exits 1 on any parse or compile error.
##
##   godot --headless --path . --script res://tests/tools/compile_check.gd -- [res://a.gd ...]
##
## With no file arguments it checks every .gd under res:// except hidden folders (.agents,
## .claude, ...), folders that hold a .gdignore, and SKIP_DIRS. Unlike
## `--check-only`, loading through the engine resolves class_name types and autoloads.

const ErrorCapture: GDScript = preload("res://tests/framework/error_capture.gd")
## Folder names skipped at any depth; tools/ and blender/ are skipped by their .gdignore.
const SKIP_DIRS: PackedStringArray = [".godot", ".git", "addons", "build", "node_modules"]


func _initialize() -> void:
	var capture: Logger = ErrorCapture.new()
	OS.add_logger(capture)
	var files: PackedStringArray = OS.get_cmdline_user_args()
	if files.is_empty():
		files = _all_scripts("res://")
		# Re-loading the running script with CACHE_MODE_IGNORE corrupts it; it compiled already.
		files.erase(String(get_script().resource_path))
	var broken: int = 0
	for path: String in files:
		var script: Script = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		var errors: Array[String] = capture.take()
		if script == null or not script.can_instantiate() or not errors.is_empty():
			broken += 1
			print("[FAIL] %s" % path)
			for error: String in errors:
				print("       - %s" % error)
	print("Compile check: %d files, %d broken" % [files.size(), broken])
	OS.remove_logger(capture)
	quit(1 if broken > 0 or files.is_empty() else 0)


func _all_scripts(dir: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return found
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with(".") and not SKIP_DIRS.has(sub):
			found.append_array(_all_scripts(dir.path_join(sub)))
	return found
