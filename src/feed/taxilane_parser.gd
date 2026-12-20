class_name TaxilaneParser
extends RefCounted

const UNREADABLE_OUTPUT := "unreadable output"


static func parse_project_list(text: String) -> AirfieldModel:
	var airfield := AirfieldModel.new()
	var document: Variant = _parse_object(text)
	if document == null:
		airfield.problem = UNREADABLE_OUTPUT
		return airfield
	for entry in _array(document, "projects"):
		if entry is Dictionary:
			airfield.projects.append(_project(entry))
	return airfield


static func parse_status(text: String, project: ProjectModel) -> ProjectModel:
	var document: Variant = _parse_object(text)
	if document == null:
		project.problem = UNREADABLE_OUTPUT
		return project
	if not document.has("worktrees"):
		project.problem = UNREADABLE_OUTPUT
		return project
	for entry in _array(document, "worktrees"):
		if entry is Dictionary:
			project.worktrees.append(_worktree(entry))
	return project


static func _parse_object(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	var data: Variant = json.data
	return data if data is Dictionary else null


static func _project(entry: Dictionary) -> ProjectModel:
	var project := ProjectModel.new()
	project.id = _string(entry, "id")
	project.name = _string(entry, "name")
	project.repository = _string(entry, "repository")
	return project


static func _worktree(entry: Dictionary) -> WorktreeModel:
	var worktree := WorktreeModel.new()
	worktree.path = _string(entry, "path")
	worktree.branch = _string(entry, "branch")
	worktree.is_main = _bool(entry, "main")
	worktree.folder_missing = _bool(entry, "folderMissing")
	worktree.problem = CommandResult.first_line(_string(entry, "statusProblem"))
	var status := _dictionary(entry, "status")
	worktree.uncommitted_changes = _int(status, "uncommittedChanges", WorktreeModel.UNKNOWN_CHANGES)
	worktree.merged = _bool(status, "merged")
	worktree.head = _string(entry, "head")
	worktree.commits_to_push = _int(_dictionary(status, "upstream"), "ahead", WorktreeModel.NO_UPSTREAM)
	var build := _dictionary(entry, "build")
	worktree.build_running = maxi(_int(build, "running", 0), 0)
	worktree.build_waiting = _int(build, "waiting", WorktreeModel.NOT_WAITING)
	for agent_entry in _array(entry, "agents"):
		if agent_entry is Dictionary:
			worktree.agents.append(_agent(agent_entry))
	return worktree


static func _agent(entry: Dictionary) -> AgentModel:
	var agent := AgentModel.new()
	agent.name = _string(entry, "name")
	agent.state = AgentModel.state_from(entry.get("state"))
	return agent


static func _string(source: Dictionary, key: String) -> String:
	var value: Variant = source.get(key)
	return value if value is String else ""


static func _bool(source: Dictionary, key: String) -> bool:
	var value: Variant = source.get(key)
	return value if value is bool else false


static func _int(source: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = source.get(key)
	if value is int:
		return value
	if value is float and is_finite(value) and value == floorf(value):
		return int(value)
	return fallback


static func _dictionary(source: Dictionary, key: String) -> Dictionary:
	var value: Variant = source.get(key)
	return value if value is Dictionary else {}


static func _array(source: Dictionary, key: String) -> Array:
	var value: Variant = source.get(key)
	return value if value is Array else []
