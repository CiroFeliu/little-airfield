extends SceneTree

const ROOT := "res://tests"


var _started := false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	var files := _find_tests(ROOT)
	files.sort()
	var total := 0
	var failed: Array[String] = []
	for file in files:
		var script: GDScript = load(file)
		if script == null or not script.can_instantiate():
			failed.append("%s: does not load" % file.get_file())
			continue
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var suite: Suite = script.new()
			suite.begin("%s::%s" % [file.get_file(), method_name])
			suite.call(method_name)
			total += 1
			failed.append_array(suite.failures)
	for failure in failed:
		print("FAIL ", failure)
	print("%d tests, %d failures" % [total, failed.size()])
	quit(1 if failed.size() > 0 or total == 0 else 0)


func _find_tests(path: String) -> Array[String]:
	var found: Array[String] = []
	for dir_name in DirAccess.get_directories_at(path):
		found.append_array(_find_tests(path.path_join(dir_name)))
	for file_name in DirAccess.get_files_at(path):
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			found.append(path.path_join(file_name))
	return found
