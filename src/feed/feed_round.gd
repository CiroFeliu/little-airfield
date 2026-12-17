class_name FeedRound
extends RefCounted

const PROJECT_LIST: Array[String] = ["project", "list", "--json"]
const STATUS: Array[String] = ["status", "--json"]
const NO_REPOSITORY := "no repository"
const STATUS_TIMEOUT_VARIABLE := "LITTLE_AIRFIELD_STATUS_TIMEOUT"
const STATUS_TIMEOUT_SECONDS := 90


static func status_timeout_msec(setting: String) -> int:
	var trimmed := setting.strip_edges()
	if trimmed.is_valid_int() and trimmed.to_int() > 0:
		return trimmed.to_int() * 1000
	return STATUS_TIMEOUT_SECONDS * 1000


static func run_round(runner: CommandRunner, taxilane: String) -> AirfieldModel:
	var airfield := read_list(runner, taxilane)
	if not airfield.problem.is_empty():
		return airfield
	for project in airfield.projects:
		read_status(runner, taxilane, project)
	return airfield


static func read_list(runner: CommandRunner, taxilane: String) -> AirfieldModel:
	if taxilane.is_empty():
		var missing := AirfieldModel.new()
		missing.problem = AirfieldModel.TAXILANE_NOT_FOUND
		return missing
	var listing := runner.run(_command(taxilane, PROJECT_LIST), "")
	if not listing.succeeded():
		var failed := AirfieldModel.new()
		failed.problem = "project list: %s" % listing.failure_reason()
		return failed
	var airfield := TaxilaneParser.parse_project_list(listing.stdout)
	if not airfield.problem.is_empty():
		airfield.problem = "project list: %s" % airfield.problem
	return airfield


static func read_status(runner: CommandRunner, taxilane: String, project: ProjectModel) -> void:
	if project.repository.is_empty():
		project.problem = NO_REPOSITORY
		return
	var timeout := status_timeout_msec(OS.get_environment(STATUS_TIMEOUT_VARIABLE))
	var status := runner.run(_command(taxilane, STATUS), project.repository, timeout)
	if not status.succeeded():
		project.problem = status.failure_reason()
		return
	TaxilaneParser.parse_status(status.stdout, project)


static func blank(project: ProjectModel) -> ProjectModel:
	var copy := ProjectModel.new()
	copy.id = project.id
	copy.name = project.name
	copy.repository = project.repository
	return copy


static func _command(taxilane: String, arguments: Array[String]) -> PackedStringArray:
	var command := PackedStringArray([taxilane])
	command.append_array(PackedStringArray(arguments))
	return command
