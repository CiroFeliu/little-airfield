class_name StandMapper
extends RefCounted

const PlaneState := AirfieldView.PlaneState


static func map(model: AirfieldModel, previous: AirfieldModel = null) -> AirfieldView:
	var view := AirfieldView.new()
	view.tower_sign = model.problem
	var unmerged_before := _unmerged_paths(previous)
	var waiting: Array[Dictionary] = []
	for project_index in model.projects.size():
		var project := model.projects[project_index]
		var hangar := AirfieldView.HangarView.new()
		hangar.name = project.name
		hangar.closed = project.problem != "" and project.read_at == 0
		hangar.stale = project.problem != "" and project.read_at > 0
		hangar.reason = stale_reason(project.problem, project.read_at, _time_zone_bias()) if hangar.stale else project.problem
		for worktree in project.worktrees:
			var stand := _stand(worktree, unmerged_before)
			if stand.plane == PlaneState.DEPARTED:
				continue
			if _is_active(stand, worktree):
				hangar.stands.append(stand)
			elif stand.plane == PlaneState.PANELS_OPEN:
				hangar.parked.append(stand)
			else:
				hangar.stored += 1
			if stand.plane == PlaneState.ON_RUNWAY:
				view.runway.append(stand)
			elif stand.plane == PlaneState.HOLDING:
				waiting.append({"stand": stand, "place": worktree.build_waiting, "project": project_index, "path": worktree.path})
		if hangar.closed or hangar.stale or not hangar.stands.is_empty():
			view.hangars.append(hangar)
		else:
			var shed := AirfieldView.ShedView.new()
			shed.name = project.name
			shed.parked = hangar.parked.size()
			view.sheds.append(shed)
	waiting.sort_custom(_before_in_line)
	for index in waiting.size():
		var stand: AirfieldView.StandView = waiting[index]["stand"]
		stand.holding_position = index
		view.holding.append(stand)
	return view


static func stale_reason(problem: String, read_at: int, bias_minutes: int) -> String:
	var local := Time.get_time_dict_from_unix_time(read_at + bias_minutes * 60)
	return "%s, last read at %02d:%02d" % [problem, local["hour"], local["minute"]]


static func _time_zone_bias() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0))


static func look_of(state: AgentModel.State) -> AirfieldView.Look:
	match state:
		AgentModel.State.WORKING:
			return AirfieldView.Look.WORKING
		AgentModel.State.BLOCKED:
			return AirfieldView.Look.WAITING
	return AirfieldView.Look.RESTING


static func _is_active(stand: AirfieldView.StandView, worktree: WorktreeModel) -> bool:
	if not worktree.agents.is_empty() or stand.warning:
		return true
	return stand.plane in [PlaneState.ON_RUNWAY, PlaneState.HOLDING, PlaneState.TAKING_OFF]


static func _stand(worktree: WorktreeModel, unmerged_before: Dictionary) -> AirfieldView.StandView:
	var stand := AirfieldView.StandView.new()
	stand.key = worktree.path
	stand.label = worktree.branch if worktree.branch != "" else "detached"
	stand.is_main = worktree.is_main
	stand.warning = worktree.folder_missing or worktree.problem != ""
	stand.plane = _plane(worktree, unmerged_before)
	for agent in worktree.agents:
		stand.mechanics.append(look_of(agent.state))
	return stand


static func _plane(worktree: WorktreeModel, unmerged_before: Dictionary) -> AirfieldView.PlaneState:
	if worktree.merged and not worktree.is_main and worktree.agents.is_empty():
		return PlaneState.TAKING_OFF if unmerged_before.has(worktree.path) else PlaneState.DEPARTED
	if worktree.build_running > 0:
		return PlaneState.ON_RUNWAY
	if worktree.build_waiting != WorktreeModel.NOT_WAITING:
		return PlaneState.HOLDING
	if worktree.agents.is_empty() and worktree.uncommitted_changes > 0:
		return PlaneState.PANELS_OPEN
	return PlaneState.PARKED


static func _unmerged_paths(previous: AirfieldModel) -> Dictionary:
	var paths := {}
	if previous == null:
		return paths
	for project in previous.projects:
		for worktree in project.worktrees:
			if not worktree.merged or not worktree.agents.is_empty():
				paths[worktree.path] = true
	return paths


static func _before_in_line(a: Dictionary, b: Dictionary) -> bool:
	if a["place"] != b["place"]:
		return a["place"] < b["place"]
	if a["project"] != b["project"]:
		return a["project"] < b["project"]
	return a["path"] < b["path"]
