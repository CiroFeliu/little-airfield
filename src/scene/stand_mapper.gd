class_name StandMapper
extends RefCounted


static func map(model: AirfieldModel, previous: AirfieldModel = null) -> AirfieldView:
	var view := AirfieldView.new()
	view.tower_sign = model.problem
	var unmerged_before := _unmerged_paths(previous)
	var waiting: Array[Dictionary] = []
	for project_index in model.projects.size():
		var project := model.projects[project_index]
		var hangar := AirfieldView.HangarView.new()
		hangar.name = project.name
		hangar.closed = project.problem != ""
		hangar.reason = project.problem
		for worktree in project.worktrees:
			var stand := _stand(worktree, unmerged_before)
			hangar.stands.append(stand)
			if stand.plane == AirfieldView.PlaneState.ON_RUNWAY:
				view.runway.append(stand)
			elif stand.plane == AirfieldView.PlaneState.HOLDING:
				waiting.append({"stand": stand, "place": worktree.build_waiting, "project": project_index, "path": worktree.path})
		view.hangars.append(hangar)
	waiting.sort_custom(_before_in_line)
	for index in waiting.size():
		var stand: AirfieldView.StandView = waiting[index]["stand"]
		stand.holding_position = index
		view.holding.append(stand)
	return view


static func look_of(state: AgentModel.State) -> AirfieldView.Look:
	match state:
		AgentModel.State.WORKING:
			return AirfieldView.Look.WORKING
		AgentModel.State.BLOCKED:
			return AirfieldView.Look.WAITING
	return AirfieldView.Look.RESTING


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
	if worktree.merged and not worktree.is_main:
		return AirfieldView.PlaneState.TAKING_OFF if unmerged_before.has(worktree.path) else AirfieldView.PlaneState.DEPARTED
	if worktree.build_running > 0:
		return AirfieldView.PlaneState.ON_RUNWAY
	if worktree.build_waiting != WorktreeModel.NOT_WAITING:
		return AirfieldView.PlaneState.HOLDING
	if worktree.agents.is_empty() and worktree.uncommitted_changes > 0:
		return AirfieldView.PlaneState.PANELS_OPEN
	return AirfieldView.PlaneState.PARKED


static func _unmerged_paths(previous: AirfieldModel) -> Dictionary:
	var paths := {}
	if previous == null:
		return paths
	for project in previous.projects:
		for worktree in project.worktrees:
			if not worktree.merged:
				paths[worktree.path] = true
	return paths


static func _before_in_line(a: Dictionary, b: Dictionary) -> bool:
	if a["place"] != b["place"]:
		return a["place"] < b["place"]
	if a["project"] != b["project"]:
		return a["project"] < b["project"]
	return a["path"] < b["path"]
