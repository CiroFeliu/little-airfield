class_name WorktreeOpener
extends RefCounted

var _runner: CommandRunner
var _locate: Callable
var _on_failure: Callable
var _thread: Thread
var _busy := false
var _mutex := Mutex.new()


func _init(runner: CommandRunner, locate: Callable, on_failure: Callable) -> void:
	_runner = runner
	_locate = locate
	_on_failure = on_failure


func open(path: String) -> bool:
	_mutex.lock()
	if _busy or path.is_empty():
		_mutex.unlock()
		return false
	_busy = true
	_mutex.unlock()
	if _thread != null:
		_thread.wait_to_finish()
	_thread = Thread.new()
	_thread.start(_run.bind(path))
	return true


func is_busy() -> bool:
	_mutex.lock()
	var busy := _busy
	_mutex.unlock()
	return busy


func stop() -> void:
	_runner.request_stop()
	wait()


func wait() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


func _run(path: String) -> void:
	var taxilane: String = _locate.call()
	var result := CommandResult.not_started()
	if not taxilane.is_empty():
		result = _runner.run(PackedStringArray([taxilane, "open", path, "--json"]), path)
	_mutex.lock()
	_busy = false
	_mutex.unlock()
	if not result.succeeded() and _on_failure.is_valid():
		_on_failure.call_deferred(result.failure_reason())
