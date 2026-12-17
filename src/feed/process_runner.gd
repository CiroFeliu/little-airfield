class_name ProcessRunner
extends CommandRunner

const SHELL := "/bin/sh"
const CHANGE_DIR_SCRIPT := "cd \"$1\" && shift && exec \"$@\""
const POLL_MSEC := 20
const READ_CHUNK := 65536

var timeout_msec: int = 20000
var _stop_requested: bool = false


func run(arguments: PackedStringArray, working_dir: String, timeout_override_msec: int = 0) -> CommandResult:
	if arguments.is_empty() or _stop_requested:
		return CommandResult.not_started()
	var command := arguments[0]
	var command_arguments := arguments.slice(1)
	if not working_dir.is_empty():
		command = SHELL
		command_arguments = PackedStringArray(["-c", CHANGE_DIR_SCRIPT, "sh", working_dir])
		command_arguments.append_array(arguments)
	var process := OS.execute_with_pipe(command, command_arguments, false)
	if process.is_empty():
		return CommandResult.not_started()
	return _wait(process, timeout_override_msec if timeout_override_msec > 0 else timeout_msec)


func request_stop() -> void:
	_stop_requested = true


func clear_stop() -> void:
	_stop_requested = false


func _wait(process: Dictionary, limit_msec: int) -> CommandResult:
	var pid: int = process["pid"]
	var stdout_pipe: FileAccess = process["stdio"]
	var stderr_pipe: FileAccess = process["stderr"]
	var stdout_bytes := PackedByteArray()
	var stderr_bytes := PackedByteArray()
	var started_at := Time.get_ticks_msec()
	var result := CommandResult.new()
	while true:
		_drain(stdout_pipe, stdout_bytes)
		_drain(stderr_pipe, stderr_bytes)
		if not OS.is_process_running(pid):
			result.exit_code = OS.get_process_exit_code(pid)
			break
		if _stop_requested:
			OS.kill(pid)
			result.stopped = true
			break
		if Time.get_ticks_msec() - started_at > limit_msec:
			OS.kill(pid)
			result.timed_out = true
			break
		OS.delay_msec(POLL_MSEC)
	_drain(stdout_pipe, stdout_bytes)
	_drain(stderr_pipe, stderr_bytes)
	stdout_pipe.close()
	stderr_pipe.close()
	result.stdout = stdout_bytes.get_string_from_utf8()
	result.stderr = stderr_bytes.get_string_from_utf8()
	return result


func _drain(pipe: FileAccess, into: PackedByteArray) -> void:
	while true:
		var chunk := pipe.get_buffer(READ_CHUNK)
		if chunk.is_empty():
			return
		into.append_array(chunk)
