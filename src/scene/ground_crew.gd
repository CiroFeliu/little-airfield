class_name GroundCrew
extends RefCounted

const PlaneState := AirfieldView.PlaneState
const FIRST_FOOT := Vector2(-16, 36)
const FIRST_FOOT_OF_MAIN := Vector2(32, 12)
const NEXT_FOOT := Vector2(16, 0)
const A_WALK_AWAY := 24.0

var crews := {}
var leaving: Array[MechanicMotion] = []
var _traffic: AirfieldTraffic
var _layout: AirfieldLayout
var _hangars := {}


func _init(traffic: AirfieldTraffic) -> void:
	_traffic = traffic


func follow(view: AirfieldView, layout: AirfieldLayout) -> void:
	_carry(view, layout)
	var present := {}
	for hangar in view.hangars:
		for stand in hangar.stands:
			present[stand.key] = true
			_man(stand, hangar.project)
	for key in crews.keys():
		if not present.has(key):
			for mechanic: MechanicMotion in crews[key]:
				_send_off(mechanic)
			crews.erase(key)


func advance(delta: float, view: AirfieldView) -> void:
	for mechanic in leaving:
		mechanic.trip.advance(delta)
	leaving = leaving.filter(func(mechanic: MechanicMotion) -> bool: return not mechanic.trip.is_over())
	for stand in view.all_stands():
		var crew: Array = crews.get(stand.key, [])
		for index in crew.size():
			var mechanic: MechanicMotion = crew[index]
			_keep_up(mechanic, stand, index)
			if mechanic.is_walking():
				mechanic.trip.advance(delta)
				if mechanic.trip.is_over():
					mechanic.trip = null
					mechanic.from_door = false


func _keep_up(mechanic: MechanicMotion, stand: AirfieldView.StandView, index: int) -> void:
	var motion: PlaneMotion = _traffic.planes.get(stand.key)
	var was_left_behind := mechanic.left_behind
	mechanic.left_behind = motion != null and motion.is_on_an_errand()
	var is_taxiing := motion != null and motion.phase == PlaneMotion.Phase.TAXIING and not mechanic.left_behind
	var destination := _destination(stand, index)
	if mechanic.is_walking():
		mechanic.riding = false
		mechanic.place = destination
		if mechanic.trip.points[-1].distance_to(destination) > 1.0:
			_walk(mechanic, mechanic.position(), destination)
		return
	var beside := foot(stand, motion.position, index) if is_taxiing else destination
	mechanic.riding = is_taxiing and (mechanic.riding or (mechanic.place.distance_to(beside) < A_WALK_AWAY and mechanic.place.distance_to(destination) > 1.0))
	var from := mechanic.place
	mechanic.place = beside if mechanic.riding else destination
	var changes_place := is_taxiing or was_left_behind != mechanic.left_behind
	if not mechanic.riding and changes_place and from.distance_to(destination) > A_WALK_AWAY:
		_walk(mechanic, from, destination)


func _destination(stand: AirfieldView.StandView, index: int) -> Vector2:
	var motion: PlaneMotion = _traffic.planes.get(stand.key)
	if motion != null and motion.is_on_an_errand():
		return stand_foot(stand, _traffic.stand_place_of(stand), index)
	return foot(stand, _traffic.place_of(stand), index)


func _walk(mechanic: MechanicMotion, from: Vector2, to: Vector2) -> void:
	mechanic.walk(_traffic.routes.between(from, to, _traffic.hangar_of(mechanic.project)))


static func stand_foot(stand: AirfieldView.StandView, plane: Vector2, index: int) -> Vector2:
	return plane + (FIRST_FOOT_OF_MAIN if stand.is_main else FIRST_FOOT) + NEXT_FOOT * index


static func foot(stand: AirfieldView.StandView, plane: Vector2, index: int) -> Vector2:
	var at_door := stand.is_main and stand.plane != PlaneState.ON_RUNWAY and stand.plane != PlaneState.HOLDING
	return plane + (FIRST_FOOT_OF_MAIN if at_door else FIRST_FOOT) + NEXT_FOOT * index


static func staying(before: Array, now: Array) -> Array[bool]:
	var stays: Array[bool] = []
	var next := 0
	for index in before.size():
		var spare := before.size() - index > now.size() - next
		var stay: bool = next < now.size() and (not spare or before[index] == now[next])
		stays.append(stay)
		if stay:
			next += 1
	return stays


func _man(stand: AirfieldView.StandView, project: String) -> void:
	var is_new := not crews.has(stand.key)
	var crew: Array = crews.get(stand.key, [])
	if stand.mechanics.size() < crew.size():
		var looks := crew.map(func(mechanic: MechanicMotion) -> AirfieldView.Look: return mechanic.look)
		var stays := staying(looks, stand.mechanics)
		var kept := []
		for index in crew.size():
			if stays[index]:
				kept.append(crew[index])
			else:
				_send_off(crew[index])
		crew = kept
	while crew.size() < stand.mechanics.size():
		crew.append(_hire(stand, project, crew.size(), is_new and stand.first_seen))
	for index in crew.size():
		crew[index].look = stand.mechanics[index]
	crews[stand.key] = crew


func _hire(stand: AirfieldView.StandView, project: String, index: int, placed: bool) -> MechanicMotion:
	var mechanic := MechanicMotion.new()
	mechanic.key = stand.key
	mechanic.project = project
	mechanic.place = _destination(stand, index)
	if not placed:
		mechanic.from_door = true
		_walk(mechanic, _door(project), mechanic.place)
	return mechanic


func _send_off(mechanic: MechanicMotion) -> void:
	if _traffic.hangar_of(mechanic.project) < 0:
		return
	var from := mechanic.position()
	mechanic.leaving = true
	_walk(mechanic, from, _door(mechanic.project))
	leaving.append(mechanic)


func _door(project: String) -> Vector2:
	return TaxiRoutes.door(_layout, _traffic.hangar_of(project))


func _carry(view: AirfieldView, layout: AirfieldLayout) -> void:
	var before := _layout
	var hangars_before := _hangars
	_layout = layout
	_hangars = {}
	for index in view.hangars.size():
		_hangars[view.hangars[index].project] = index
	if before == null:
		return
	leaving = leaving.filter(func(mechanic: MechanicMotion) -> bool: return _hangars.has(mechanic.project))
	var walkers: Array = leaving.duplicate()
	for crew: Array in crews.values():
		walkers.append_array(crew)
	for mechanic: MechanicMotion in walkers:
		if not _hangars.has(mechanic.project):
			continue
		var by := AirfieldTraffic.shift(mechanic.position(), before, hangars_before.get(mechanic.project, -1), layout, _hangars[mechanic.project], not mechanic.is_walking() and _traffic.keeps_its_place(mechanic.key))
		mechanic.place += by
		if mechanic.trip != null:
			mechanic.trip.move(by)
