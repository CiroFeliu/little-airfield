class_name FeedPoller
extends RefCounted

const SLEEP_SLICE_MSEC := 50

var _runner: CommandRunner
var _locate: Callable
var _on_round: Callable
var _plan: ReadingPlan
var _thread: Thread
var _mutex := Mutex.new()
var _stopping: bool = false
var _generation: int = 0
var _window := ReadingPlan.WindowState.FRONT
var _memory := ReadingMemory.new()
var _taxilane := ""
var _list_checked_at := -1
var _list_failed := false
var _checked_at := {}


func _init(runner: CommandRunner, locate: Callable, on_round: Callable, plan: ReadingPlan = ReadingPlan.new()) -> void:
	_runner = runner
	_locate = locate
	_on_round = on_round
	_plan = plan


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


func set_window(window: ReadingPlan.WindowState) -> void:
	_mutex.lock()
	_window = window
	_mutex.unlock()


func deliver(model: AirfieldModel, generation: int) -> void:
	if generation == _current_generation() and _on_round.is_valid():
		_on_round.call(model)


func _loop(generation: int) -> void:
	while not _is_stopping():
		var step := _plan.next({"checked_at": _list_checked_at, "failed": _list_failed}, _project_states(), _current_window(), Time.get_ticks_msec())
		match step["command"]:
			ReadingPlan.LIST:
				_read_list()
			ReadingPlan.STATUS:
				_read_status(step["id"])
			_:
				OS.delay_msec(SLEEP_SLICE_MSEC)
				continue
		if _is_stopping():
			return
		if _every_project_read():
			deliver.call_deferred(_memory.model(), generation)


func _read_list() -> void:
	_taxilane = _locate.call()
	var listing := FeedRound.read_list(_runner, _taxilane)
	_list_checked_at = Time.get_ticks_msec()
	_list_failed = not listing.problem.is_empty()
	_memory.remember_list(listing)
	if _list_failed:
		return
	var listed := {}
	for project in listing.projects:
		listed[project.id] = true
	for id in _checked_at.keys():
		if not listed.has(id):
			_checked_at.erase(id)


func _read_status(id: String) -> void:
	for project in _memory.listed():
		if project.id == id:
			var fresh := FeedRound.blank(project)
			FeedRound.read_status(_runner, _taxilane, fresh)
			_checked_at[id] = Time.get_ticks_msec()
			if not _is_stopping():
				_memory.remember_status(fresh)
			return


func _project_states() -> Array[Dictionary]:
	var states: Array[Dictionary] = []
	for project in _memory.listed():
		states.append({"id": project.id, "checked_at": _checked_at.get(project.id, -1), "active": _memory.is_active(project.id)})
	return states


func _every_project_read() -> bool:
	if _list_failed:
		return true
	for project in _memory.listed():
		if not _memory.has_reading(project.id):
			return false
	return true


func _current_window() -> ReadingPlan.WindowState:
	_mutex.lock()
	var value := _window
	_mutex.unlock()
	return value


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
