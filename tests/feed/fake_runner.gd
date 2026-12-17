extends CommandRunner

const FIXTURES := "res://fixtures/feed/"

var responses: Dictionary = {}
var delay_msec: int = 0
var stop_requests: int = 0
var _calls: Array[Dictionary] = []
var _active: int = 0
var _max_active: int = 0
var _mutex := Mutex.new()


func respond(working_dir: String, result: CommandResult) -> void:
	responses[working_dir] = result


func respond_fixture(working_dir: String, fixture: String) -> void:
	respond(working_dir, CommandResult.success(read_fixture(fixture)))


static func read_fixture(fixture: String) -> String:
	return FileAccess.get_file_as_string(FIXTURES + fixture)


func run(arguments: PackedStringArray, working_dir: String, timeout_msec: int = 0) -> CommandResult:
	var call := {"arguments": arguments, "working_dir": working_dir, "timeout_msec": timeout_msec, "start": Time.get_ticks_msec(), "end": -1}
	_mutex.lock()
	_active += 1
	_max_active = maxi(_max_active, _active)
	_calls.append(call)
	_mutex.unlock()
	if delay_msec > 0:
		OS.delay_msec(delay_msec)
	var result: CommandResult = responses.get(working_dir, CommandResult.failure(1, "no response"))
	_mutex.lock()
	_active -= 1
	call["end"] = Time.get_ticks_msec()
	_mutex.unlock()
	return result


func request_stop() -> void:
	stop_requests += 1


func calls() -> Array[Dictionary]:
	_mutex.lock()
	var copy: Array[Dictionary] = []
	for call in _calls:
		copy.append(call.duplicate())
	_mutex.unlock()
	return copy


func max_active() -> int:
	_mutex.lock()
	var value := _max_active
	_mutex.unlock()
	return value
