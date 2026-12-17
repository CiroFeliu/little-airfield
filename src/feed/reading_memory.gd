class_name ReadingMemory
extends RefCounted

var _clock: Callable
var _problem := ""
var _listed: Array[ProjectModel] = []
var _good := {}
var _latest := {}


func _init(clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())) -> void:
	_clock = clock


func remember(fresh: AirfieldModel) -> AirfieldModel:
	remember_list(fresh)
	if fresh.problem.is_empty():
		for project in fresh.projects:
			remember_status(project)
	return model()


func remember_list(listing: AirfieldModel) -> void:
	_problem = listing.problem
	if not _problem.is_empty():
		return
	_listed = []
	var listed := {}
	for project in listing.projects:
		_listed.append(FeedRound.blank(project))
		listed[project.id] = true
	for memory in [_good, _latest]:
		for id in memory.keys():
			if not listed.has(id):
				memory.erase(id)


func remember_status(fresh: ProjectModel) -> void:
	if fresh.problem.is_empty():
		fresh.read_at = _clock.call()
		_good[fresh.id] = fresh
		_latest[fresh.id] = fresh
		return
	var last: ProjectModel = _good.get(fresh.id)
	if last == null:
		_latest[fresh.id] = fresh
		return
	var stale := FeedRound.blank(last)
	stale.read_at = last.read_at
	stale.worktrees = last.worktrees
	stale.problem = fresh.problem
	_latest[fresh.id] = stale


func listed() -> Array[ProjectModel]:
	return _listed


func has_reading(id: String) -> bool:
	return _latest.has(id)


func is_active(id: String) -> bool:
	var project: ProjectModel = _latest.get(id)
	if project == null:
		return false
	if not project.problem.is_empty():
		return project.problem != CommandResult.TIMED_OUT
	for worktree in project.worktrees:
		if not worktree.agents.is_empty() or worktree.build_running > 0 or worktree.build_waiting != WorktreeModel.NOT_WAITING:
			return true
		if worktree.folder_missing or not worktree.problem.is_empty():
			return true
	return false


func model() -> AirfieldModel:
	var known := AirfieldModel.new()
	known.problem = _problem
	for project in _listed:
		known.projects.append(_latest.get(project.id, project))
	return known
