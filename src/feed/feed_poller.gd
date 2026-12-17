class_name FeedPoller
extends RefCounted

const PAUSE_SECONDS := 10.0
const SLEEP_SLICE_MSEC := 50

var _runner: CommandRunner
var _locate: Callable
var _on_round: Callable
var _pause_msec: int
var _thread: Thread
var _mutex := Mutex.new()
var _stopping: bool = false
var _generation: int = 0


func _init(runner: CommandRunner, locate: Callable, on_round: Callable, pause_seconds: float = PAUSE_SECONDS) -> void:
	_runner = runner
	_locate = locate
	_on_round = on_round
	_pause_msec = int(pause_seconds * 1000.0)


func start() -> void:
	if _thread != null:
		return
	_mutex.lock()
	_stopping = false
	_generation += 1
	var generation := _generation
	_mutex.unlock()
	_runner.clear_stop()
	_thread = Thread.new()
	_thread.start(_loop.bind(generation))


func stop() -> void:
	if _thread == null:
		return
	_mutex.lock()
	_stopping = true
	_generation += 1
	_mutex.unlock()
	_runner.request_stop()
	_thread.wait_to_finish()
	_thread = null


func is_running() -> bool:
	return _thread != null


func deliver(model: AirfieldModel, generation: int) -> void:
	if generation == _current_generation() and _on_round.is_valid():
		_on_round.call(model)


func _loop(generation: int) -> void:
	while not _is_stopping():
		var model := FeedRound.run_round(_runner, _locate.call())
		if _is_stopping():
			return
		deliver.call_deferred(model, generation)
		_pause()


func _pause() -> void:
	var waited := 0
	while waited < _pause_msec and not _is_stopping():
		var slice := mini(SLEEP_SLICE_MSEC, _pause_msec - waited)
		OS.delay_msec(slice)
		waited += slice


func _is_stopping() -> bool:
	_mutex.lock()
	var value := _stopping
	_mutex.unlock()
	return value


func _current_generation() -> int:
	_mutex.lock()
	var value := _generation
	_mutex.unlock()
	return value
