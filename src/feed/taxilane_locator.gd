class_name TaxilaneLocator
extends RefCounted

const ENV_VARIABLE := "LITTLE_AIRFIELD_TAXILANE"
const COMMAND := "taxilane"
const FALLBACK_DIRS: Array[String] = ["/opt/homebrew/bin", "/usr/local/bin", "~/.local/bin"]


static func find() -> String:
	var here := DirAccess.open(".")
	return locate(
		OS.get_environment(ENV_VARIABLE),
		OS.get_environment("PATH"),
		OS.get_environment("HOME"),
		FileAccess.file_exists,
		here.get_current_dir() if here != null else ""
	)


static func locate(override: String, path_variable: String, home: String, exists: Callable, working_dir: String) -> String:
	if not override.is_empty():
		return _absolute(override, working_dir) if override.contains("/") else override
	for dir in path_variable.split(":", false):
		var candidate := _absolute(dir.path_join(COMMAND), working_dir)
		if not candidate.is_empty() and exists.call(candidate):
			return candidate
	for dir in FALLBACK_DIRS:
		if dir.begins_with("~"):
			if home.is_empty():
				continue
			dir = home + dir.substr(1)
		var candidate := dir.path_join(COMMAND)
		if exists.call(candidate):
			return candidate
	return ""


static func _absolute(path: String, working_dir: String) -> String:
	if path.is_absolute_path():
		return path
	if working_dir.is_empty():
		return ""
	return working_dir.path_join(path).simplify_path()
