class_name FeedRound
extends RefCounted

const PROJECT_LIST: Array[String] = ["project", "list", "--json"]
const STATUS: Array[String] = ["status", "--json"]
const NO_REPOSITORY := "no repository"


static func run_round(runner: CommandRunner, taxilane: String) -> AirfieldModel:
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
	for project in airfield.projects:
		_read_status(runner, taxilane, project)
	return airfield


static func _read_status(runner: CommandRunner, taxilane: String, project: ProjectModel) -> void:
	if project.repository.is_empty():
		project.problem = NO_REPOSITORY
		return
	var status := runner.run(_command(taxilane, STATUS), project.repository)
	if not status.succeeded():
		project.problem = status.failure_reason()
		return
	TaxilaneParser.parse_status(status.stdout, project)


static func _command(taxilane: String, arguments: Array[String]) -> PackedStringArray:
	var command := PackedStringArray([taxilane])
	command.append_array(PackedStringArray(arguments))
	return command
