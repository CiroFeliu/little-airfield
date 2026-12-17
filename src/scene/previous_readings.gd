class_name PreviousReadings
extends RefCounted

var _current := {}
var _previous := {}


func before(model: AirfieldModel) -> AirfieldModel:
	var current := {}
	var previous := {}
	var earlier := AirfieldModel.new()
	for project in model.projects:
		var shown: ProjectModel = _current.get(project.id)
		var prior: ProjectModel = _previous.get(project.id) if shown == project else shown
		current[project.id] = project
		if prior != null:
			previous[project.id] = prior
			earlier.projects.append(prior)
	_current = current
	_previous = previous
	return null if earlier.projects.is_empty() else earlier
