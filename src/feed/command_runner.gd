class_name CommandRunner
extends RefCounted


func run(_arguments: PackedStringArray, _working_dir: String) -> CommandResult:
	return CommandResult.not_started()


func request_stop() -> void:
	pass


func clear_stop() -> void:
	pass
