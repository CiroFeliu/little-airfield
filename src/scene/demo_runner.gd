class_name DemoRunner
extends CommandRunner

const ROOT := "res://fixtures/demo"
const MISSING_REASON := "fatal: not a git repository"

var folder: String = ""


func run(arguments: PackedStringArray, working_dir: String, _timeout_msec: int = 0) -> CommandResult:
	if arguments.size() > 1 and arguments[1] == "project":
		return _read(ROOT.path_join("projects.json"))
	return _read(ROOT.path_join(folder).path_join(working_dir.get_file() + ".json"))


func _read(path: String) -> CommandResult:
	if not FileAccess.file_exists(path):
		return CommandResult.failure(1, MISSING_REASON)
	return CommandResult.success(FileAccess.get_file_as_string(path))
