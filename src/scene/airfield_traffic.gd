class_name AirfieldTraffic
extends RefCounted

const PlaneState := AirfieldView.PlaneState
const Phase := PlaneMotion.Phase
const Errand := PlaneMotion.Errand

var planes := {}
var routes: TaxiRoutes
var _view := AirfieldView.new()
var _stands := {}
var _hangars := {}
var _flown := {}
var _pushed := {}
var _departed := {}
var _still := {}


func follow(view: AirfieldView, layout: AirfieldLayout) -> void:
	var before := routes
	var hangars_before := _hangars
	_view = view
	_hangars = {}
	for index in view.hangars.size():
		_hangars[view.hangars[index].project] = index
	routes = TaxiRoutes.new(layout, _vacated(before, hangars_before, layout))
	_stands = {}
	_pushed = {}
	for stand in view.all_stands():
		_stands[stand.key] = stand
		if stand.pushed_head != "":
			_pushed[stand.key] = true
	for hangar in view.hangars:
		for stand in hangar.pushed:
			_pushed[stand.key] = true
	_still = {}
	if before != null:
		for motion: PlaneMotion in planes.values():
			_still[motion.key] = motion.phase == Phase.RESTING and _stands.has(motion.key) and motion.duty == _duty(_stands[motion.key])
			_carry(motion, before, hangars_before)
	for hangar in view.hangars:
		for stand in hangar.stands + hangar.parked:
			_direct(stand, hangar.project)
		for stand in hangar.pushed:
			_fly_stored(stand, hangar.project)
	for motion: PlaneMotion in planes.values():
		if not _stands.has(motion.key):
			_send_home(motion)
	_forget()


func advance(delta: float) -> void:
	for motion: PlaneMotion in planes.values():
		if motion.advance(delta, routes):
			_next(motion)
		elif motion.phase == Phase.RESTING and _stands.has(motion.key):
			motion.face(resting_heading(_stands[motion.key]), delta)
	_drop_gone()


func place_of(stand: AirfieldView.StandView) -> Vector2:
	return routes.place_of(stand, _view)


func stand_place_of(stand: AirfieldView.StandView) -> Vector2:
	return routes.stand_place_of(stand)


func stand_of(key: String) -> AirfieldView.StandView:
	return _stands.get(key)


func keeps_its_place(key: String) -> bool:
	return _still.get(key, false)


func hangar_of(project: String) -> int:
	return _hangars.get(project, -1)


static func resting_heading(stand: AirfieldView.StandView) -> String:
	match stand.plane:
		PlaneState.HOLDING:
			return "east"
		PlaneState.ON_RUNWAY:
			return "west"
	return "south"


static func shift(at: Vector2, before: AirfieldLayout, hangar_before: int, after: AirfieldLayout, hangar_after: int, is_still: bool) -> Vector2:
	if at.y >= before.entry().position.y:
		return Vector2(after.runway.end - before.runway.end)
	if at.y >= before.taxiway.position.y:
		var down := after.taxiway.position.y - before.taxiway.position.y
		var along := float(after.taxiway.end.x - before.taxiway.end.x)
		return Vector2(along if is_still else minf(0.0, after.entry().get_center().x - at.x), down)
	if hangar_before < 0 or hangar_after < 0:
		return Vector2.ZERO
	var by := Vector2(after.hangars[hangar_after].position - before.hangars[hangar_before].position)
	return Vector2(maxf(by.x, minf(TaxiRoutes.SIDE_LANE - at.x, 0.0)), minf(by.y, TaxiRoutes.taxi_line(after) - at.y))


func _vacated(before: TaxiRoutes, hangars_before: Dictionary, layout: AirfieldLayout) -> Dictionary:
	var vacated := {}
	if before == null:
		return vacated
	for project in _hangars:
		if not hangars_before.has(project):
			continue
		var was: int = hangars_before[project]
		var by: Vector2i = layout.hangars[_hangars[project]].position - before.layout.hangars[was].position
		var moved := func(corner: Vector2i) -> Vector2i: return corner + by
		vacated[_hangars[project]] = {"stands": before.layout.hangar_stands[was].map(moved), "parking": before.layout.hangar_parking[was].map(moved)}
	return vacated


func _direct(stand: AirfieldView.StandView, project: String) -> void:
	var motion: PlaneMotion = planes.get(stand.key)
	if stand.plane != PlaneState.TAKING_OFF:
		_departed.erase(stand.key)
	if motion == null:
		if stand.plane == PlaneState.TAKING_OFF and _departed.has(stand.key):
			return
		motion = _bring(stand, project)
		if motion == null:
			return
	motion.label = stand.label
	if stand.plane == PlaneState.TAKING_OFF:
		_depart(motion)
		return
	var flies := _is_new_push(stand) and stand.plane in [PlaneState.PARKED, PlaneState.PANELS_OPEN]
	if stand.pushed_head != "":
		_flown[stand.key] = stand.pushed_head
	if motion.errand == Errand.DEPARTURE and motion.phase == Phase.TAXIING:
		motion.errand = Errand.NONE
	if motion.errand != Errand.NONE:
		return
	if flies:
		_fly(motion)
		return
	_settle(motion, stand)


func _bring(stand: AirfieldView.StandView, project: String) -> PlaneMotion:
	var motion := PlaneMotion.new()
	motion.key = stand.key
	motion.project = project
	planes[stand.key] = motion
	var stayed_parked := stand.was_parked and stand.plane == PlaneState.PANELS_OPEN
	if (stand.first_seen or stayed_parked) and stand.plane != PlaneState.TAKING_OFF:
		motion.rest(place_of(stand), resting_heading(stand))
		motion.duty = _duty(stand)
		return motion
	motion.rest(TaxiRoutes.door(routes.layout, _hangars[project]), "south")
	motion.opacity = 0.0
	return motion


func _settle(motion: PlaneMotion, stand: AirfieldView.StandView) -> void:
	var target := place_of(stand)
	var duty := _duty(stand)
	if motion.phase == Phase.RESTING and motion.duty == duty and motion.place != motion.position:
		motion.rest(target, resting_heading(stand))
	elif not motion.place.is_equal_approx(target) or (motion.phase == Phase.RESTING and not motion.position.is_equal_approx(target)):
		_taxi(motion, target)
	motion.place = target
	motion.duty = duty


func _taxi(motion: PlaneMotion, target: Vector2) -> void:
	var hangar := hangar_of(motion.project)
	if hangar < 0:
		motion.begin(Phase.GONE)
		return
	var door := TaxiRoutes.door(routes.layout, hangar)
	var from_door := motion.position.is_equal_approx(door) or (motion.trip != null and motion.trip.from_door and motion.opacity < 1.0)
	motion.taxi(routes.between(motion.position, target, hangar))
	motion.trip.from_door = from_door
	motion.trip.to_door = target.is_equal_approx(door)
	motion.place = target


func _depart(motion: PlaneMotion) -> void:
	if motion.errand == Errand.DEPARTURE:
		return
	var was := motion.errand
	motion.errand = Errand.DEPARTURE
	if was == Errand.CIRCUIT and motion.is_flying():
		return
	if was == Errand.CIRCUIT and motion.place.is_equal_approx(routes.take_off_start()):
		return
	_taxi(motion, routes.take_off_start())


func _fly(motion: PlaneMotion) -> void:
	motion.errand = Errand.CIRCUIT
	_taxi(motion, routes.take_off_start())


func _is_new_push(stand: AirfieldView.StandView) -> bool:
	return stand.pushed_head != "" and _flown.get(stand.key, "") != stand.pushed_head


func _fly_stored(stand: AirfieldView.StandView, project: String) -> void:
	var is_new := _is_new_push(stand)
	_flown[stand.key] = stand.pushed_head
	if not is_new:
		return
	var motion: PlaneMotion = planes.get(stand.key)
	if motion == null:
		stand.first_seen = false
		motion = _bring(stand, project)
		motion.label = stand.label
	if motion.errand == Errand.NONE:
		_fly(motion)


func _send_home(motion: PlaneMotion) -> void:
	if motion.errand != Errand.NONE:
		return
	var hangar := hangar_of(motion.project)
	if hangar < 0:
		motion.begin(Phase.GONE)
		return
	var door := TaxiRoutes.door(routes.layout, hangar)
	if motion.position.is_equal_approx(door):
		motion.begin(Phase.GONE)
	elif not motion.place.is_equal_approx(door):
		_taxi(motion, door)


func _next(motion: PlaneMotion) -> void:
	match motion.phase:
		Phase.TAXIING:
			_arrive(motion)
		Phase.TAKING_OFF:
			motion.begin(Phase.PASSING if motion.errand == Errand.CIRCUIT else Phase.GONE)
		Phase.PASSING:
			motion.begin(Phase.LANDING if motion.errand == Errand.CIRCUIT and hangar_of(motion.project) >= 0 else Phase.GONE)
		Phase.LANDING:
			_come_back(motion)
	if motion.phase == Phase.GONE and motion.errand == Errand.DEPARTURE:
		_departed[motion.key] = true
		_replace(motion)


func _replace(gone: PlaneMotion) -> void:
	var stand: AirfieldView.StandView = _stands.get(gone.key)
	if stand == null or stand.plane == PlaneState.TAKING_OFF:
		return
	planes.erase(gone.key)
	_direct(stand, gone.project)


func _arrive(motion: PlaneMotion) -> void:
	if motion.errand != Errand.NONE:
		motion.begin(Phase.TAKING_OFF)
	elif motion.trip.to_door or not _stands.has(motion.key):
		motion.begin(Phase.GONE)
	else:
		var facing := motion.heading
		motion.rest(motion.place, facing)


func _come_back(motion: PlaneMotion) -> void:
	if motion.errand == Errand.DEPARTURE:
		_taxi(motion, routes.take_off_start())
		return
	motion.errand = Errand.NONE
	motion.returning = true
	motion.opacity = 1.0
	if not _stands.has(motion.key):
		_send_home(motion)
		return
	var stand: AirfieldView.StandView = _stands[motion.key]
	motion.duty = _duty(stand)
	_taxi(motion, place_of(stand))


func _carry(motion: PlaneMotion, before: TaxiRoutes, hangars_before: Dictionary) -> void:
	if motion.is_flying():
		return
	var was: int = hangars_before.get(motion.project, -1)
	var by := shift(motion.position, before.layout, was, routes.layout, hangar_of(motion.project), keeps_its_place(motion.key))
	if motion.phase == Phase.RESTING:
		motion.position += by
		return
	if hangar_of(motion.project) < 0 and motion.errand != Errand.NONE:
		_go_on_without_hangar(motion, before, by)
		return
	var moved := before.layout.hangars != routes.layout.hangars or before.layout.taxiway != routes.layout.taxiway
	if not moved or hangar_of(motion.project) < 0:
		return
	var target := motion.place + shift(motion.place, before.layout, was, routes.layout, hangar_of(motion.project), true)
	if motion.errand != Errand.NONE:
		target = routes.take_off_start()
	motion.position += by
	_taxi(motion, target)


func _go_on_without_hangar(motion: PlaneMotion, before: TaxiRoutes, by: Vector2) -> void:
	if motion.position.y < before.layout.taxiway.position.y:
		motion.begin(Phase.GONE)
		return
	motion.position += by
	motion.taxi(routes.out_of_the_taxiway(motion.position))
	motion.place = routes.take_off_start()


func _duty(stand: AirfieldView.StandView) -> Array:
	return [stand.plane, stand.holding_position, _view.runway.find(stand)]


func _drop_gone() -> void:
	for key in planes.keys():
		if planes[key].phase == Phase.GONE:
			planes.erase(key)


func _forget() -> void:
	_drop_gone()
	for key in _flown.keys():
		if not _pushed.has(key):
			_flown.erase(key)
	for key in _departed.keys():
		if not _stands.has(key):
			_departed.erase(key)
