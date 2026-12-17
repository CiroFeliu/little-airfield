class_name CommandResult
extends RefCounted

const TIMED_OUT := "timed out"

var started: bool = true
var timed_out: bool = false
var stopped: bool = false
var exit_code: int = 0
var stdout: String = ""
var stderr: String = ""


func succeeded() -> bool:
	return started and not timed_out and not stopped and exit_code == 0


func failure_reason() -> String:
	if not started:
		return "could not start"
	if stopped:
		return "stopped"
	if timed_out:
		return TIMED_OUT
	var line := first_line(stderr)
	if line.is_empty():
		return "exit code %d" % exit_code
	return line


static func first_line(text: String) -> String:
	for line in text.split("\n", false):
		var trimmed := line.strip_edges()
		if not trimmed.is_empty():
			return trimmed
	return ""


static func success(output: String) -> CommandResult:
	var result := CommandResult.new()
	result.stdout = output
	return result


static func failure(code: int, error_output: String) -> CommandResult:
	var result := CommandResult.new()
	result.exit_code = code
	result.stderr = error_output
	return result


static func not_started() -> CommandResult:
	var result := CommandResult.new()
	result.started = false
	return result


static func timeout() -> CommandResult:
	var result := CommandResult.new()
	result.timed_out = true
	return result
