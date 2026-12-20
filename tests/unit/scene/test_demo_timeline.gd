extends Suite

const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look
const DEMO_LIMIT_SECONDS := 60.0
const FRAME := 1.0 / 15.0


func _seen_within_a_minute() -> Dictionary:
	var timeline := DemoTimeline.load_default()
	var seen := {}
	var previous: AirfieldModel = null
	var traffic := AirfieldTraffic.new()
	var clock := 0.0
	var index := 0
	while clock < DEMO_LIMIT_SECONDS:
		var model := timeline.model_at(index)
		var view := StandMapper.map(model, previous)
		for hangar in view.hangars:
			if hangar.closed:
				seen["closed hangar"] = true
			if hangar.stale:
				seen["stale hangar"] = true
			if hangar.stored > 0 and not hangar.closed:
				seen["stored tails"] = true
		for shed in view.sheds:
			if shed.parked > 0:
				seen["shed with toolbox"] = true
		for stand in view.all_stands():
			seen[PlaneState.keys()[stand.plane]] = true
			if stand.warning:
				seen["cone"] = true
			for look in stand.mechanics:
				seen[Look.keys()[look]] = true
		if view.runway.size() >= 1 and view.holding.size() >= 2:
			seen["runway with two holding"] = true
		traffic.follow(view, AirfieldLayout.build(view))
		for frame in int(timeline.seconds_at(index) / FRAME):
			traffic.advance(FRAME)
			for motion: PlaneMotion in traffic.planes.values():
				_note(motion, seen)
		previous = model
		clock += timeline.seconds_at(index)
		index += 1
	return seen


func _note(motion: PlaneMotion, seen: Dictionary) -> void:
	seen["%s %s" % [PlaneMotion.Errand.keys()[motion.errand], PlaneMotion.Phase.keys()[motion.phase]]] = true
	if motion.phase == PlaneMotion.Phase.TAXIING:
		if motion.trip.from_door:
			seen["out of the hangar"] = true
		if motion.trip.to_door:
			seen["into the hangar"] = true


func test_demo_shows_every_kind_of_taxi_and_flight_within_a_minute() -> void:
	var seen := _seen_within_a_minute()
	for sight in ["NONE TAXIING", "out of the hangar", "into the hangar", "DEPARTURE TAXIING", "DEPARTURE TAKING_OFF", "CIRCUIT TAXIING", "CIRCUIT TAKING_OFF", "CIRCUIT PASSING", "CIRCUIT LANDING"]:
		assert_true(seen.has(sight), "missing " + sight)


func test_timeline_has_rounds() -> void:
	assert_true(DemoTimeline.load_default().rounds.size() >= 2)


func test_demo_shows_every_state_within_a_minute() -> void:
	var seen := _seen_within_a_minute()
	for state in ["WORKING", "WAITING", "RESTING", "PANELS_OPEN", "TAKING_OFF", "stored tails", "shed with toolbox", "cone", "closed hangar", "stale hangar", "runway with two holding"]:
		assert_true(seen.has(state), "missing " + state)


func test_demo_never_reports_taxilane_missing() -> void:
	assert_eq(DemoTimeline.load_default().model_at(0).problem, "")
