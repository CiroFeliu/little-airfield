extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const Phase := PlaneMotion.Phase
const Errand := PlaneMotion.Errand
const FRAME := 1.0 / 15.0
const LONGEST := PlaneMotion.LONGEST_TAXI + FRAME


class Field:
	extends RefCounted
	var traffic := AirfieldTraffic.new()
	var crew := GroundCrew.new(traffic)
	var view := AirfieldView.new()
	var _previous: AirfieldModel = null

	func read(worktrees: Array[WorktreeModel], others: Array[ProjectModel] = []) -> void:
		var projects: Array[ProjectModel] = [F.project("alpha", worktrees)]
		projects.append_array(others)
		var model := F.airfield(projects)
		view = StandMapper.map(model, _previous)
		_previous = model
		_show()

	func read_again() -> void:
		_show()

	func _show() -> void:
		var layout := AirfieldLayout.build(view)
		traffic.follow(view, layout)
		crew.follow(view, layout)
		crew.advance(0.0, view)

	func wait(seconds: float) -> void:
		var left := seconds
		while left > 0.0:
			traffic.advance(FRAME)
			crew.advance(FRAME, view)
			left -= FRAME

	func plane(key: String) -> PlaneMotion:
		return traffic.planes.get(key)

	func place(key: String) -> Vector2:
		return traffic.place_of(traffic.stand_of(key))

	func until(key: String, phase: PlaneMotion.Phase) -> bool:
		for frame in 1200:
			if plane(key) == null:
				return phase == Phase.GONE
			if plane(key).phase == phase:
				return true
			wait(FRAME)
		return false


func _busy(path: String, head: String = "", to_push: int = WorktreeModel.NO_UPSTREAM) -> WorktreeModel:
	var item := F.busy(path)
	item.head = head
	item.commits_to_push = to_push
	return item


func _building(path: String) -> WorktreeModel:
	var item := F.busy(path)
	item.build_running = 1
	return item


func _waiting(path: String, place: int) -> WorktreeModel:
	var item := F.busy(path)
	item.build_waiting = place
	return item


func _merged(path: String) -> WorktreeModel:
	var item := F.worktree(path)
	item.merged = true
	return item


func _pushed_field() -> Field:
	var field := Field.new()
	field.read([F.busy_main("/a"), _busy("/a-1", "one", 0), F.busy("/a-2")])
	field.read([F.busy_main("/a"), _busy("/a-1", "two", 0), F.busy("/a-2")])
	return field


func test_the_first_reading_places_everything() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), _building("/a-1"), _waiting("/a-2", 1), F.busy("/a-3")])
	for key in ["/a", "/a-1", "/a-2", "/a-3"]:
		assert_eq(field.plane(key).phase, Phase.RESTING, key)
		assert_eq(field.plane(key).position, field.place(key), key)
		assert_false(field.crew.crews[key][0].is_walking(), key)


func test_a_build_taxis_out_and_back_within_the_longest_time() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	var stand := field.place("/a-1")
	field.read([F.busy_main("/a"), _building("/a-1")])
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)
	assert_eq(field.plane("/a-1").position, stand)
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").position, stand)


func test_the_crew_goes_with_a_plane_that_goes_to_build() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), _building("/a-1")])
	field.wait(3.0)
	var mechanic: MechanicMotion = field.crew.crews["/a-1"][0]
	assert_eq(mechanic.place, field.plane("/a-1").position + GroundCrew.FIRST_FOOT)


func test_the_queue_moves_up_by_taxiing() -> void:
	var field := Field.new()
	field.read([_waiting("/a-1", 1), _waiting("/a-2", 2)])
	var second := field.plane("/a-2").position
	field.read([_building("/a-1"), _waiting("/a-2", 1)])
	assert_eq(field.plane("/a-2").position, second)
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)
	field.wait(LONGEST)
	assert_eq(field.plane("/a-2").position, field.place("/a-2"))


func test_a_target_that_changes_on_the_way_does_not_jump() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1"), F.busy("/a-2")])
	field.read([F.busy_main("/a"), _waiting("/a-1", 1), F.busy("/a-2")])
	field.wait(3.0)
	var half_way := field.plane("/a-1").position
	field.read([F.busy_main("/a"), _building("/a-1"), F.busy("/a-2")])
	assert_true(field.plane("/a-1").position.distance_to(half_way) < 1.0, "it jumped")
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))


func test_a_worktree_that_wakes_up_comes_out_of_the_door() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.worktree("/a-1")])
	assert_eq(field.plane("/a-1"), null)
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	assert_eq(field.plane("/a-1").position, TaxiRoutes.door(field.traffic.routes.layout, 0))
	assert_true(field.crew.crews["/a-1"][0].is_walking(), "its mechanic was placed")
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))
	assert_eq(field.plane("/a-1").opacity, 1.0)


func test_a_worktree_that_goes_quiet_rolls_into_the_hangar() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), F.worktree("/a-1")])
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)
	assert_eq(field.crew.leaving.size(), 1)
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1"), null)
	assert_eq(field.crew.leaving.size(), 0)


func test_left_mid_work_taxis_to_the_parking_row() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	var parked := F.worktree("/a-1")
	parked.uncommitted_changes = 2
	field.read([F.busy_main("/a"), parked])
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))


func test_a_new_hangar_places_the_planes_of_the_ones_that_move() -> void:
	var bravo := func() -> ProjectModel: return F.project("bravo", [F.busy_main("/b"), F.busy("/b-1")] as Array[WorktreeModel])
	var field := Field.new()
	field.read([F.main_worktree("/a")], [bravo.call()])
	var before := field.plane("/b-1").position
	field.read([F.busy_main("/a")], [bravo.call()])
	assert_true(field.place("/b-1") != before, "the hangar did not move")
	assert_eq(field.plane("/b-1").phase, Phase.RESTING)
	assert_eq(field.plane("/b-1").position, field.place("/b-1"))
	assert_false(field.crew.crews["/b-1"][0].is_walking())
	assert_eq(field.plane("/a").phase, Phase.TAXIING)


func test_a_merge_taxis_first_and_then_takes_off_once() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), _merged("/a-1")])
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)
	assert_true(field.until("/a-1", Phase.TAKING_OFF))
	assert_true(field.plane("/a-1").position.distance_to(field.traffic.routes.take_off_start()) < 30.0)
	field.read_again()
	assert_true(field.until("/a-1", Phase.GONE))
	field.read_again()
	assert_eq(field.plane("/a-1"), null, "it took off twice")


func test_a_take_off_goes_on_when_its_worktree_is_gone_from_the_reading() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), _merged("/a-1")])
	field.wait(2.0)
	field.read([F.busy_main("/a"), _merged("/a-1")])
	assert_eq(field.view.all_stands().size(), 1)
	assert_true(field.until("/a-1", Phase.TAKING_OFF))


func test_a_stored_worktree_that_merges_comes_out_to_take_off() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.worktree("/a-1")])
	field.read([F.busy_main("/a"), _merged("/a-1")])
	assert_eq(field.plane("/a-1").position, TaxiRoutes.door(field.traffic.routes.layout, 0))
	assert_true(field.until("/a-1", Phase.TAKING_OFF))


func test_an_agent_back_in_a_merged_worktree_calls_off_the_take_off() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), _merged("/a-1")])
	field.wait(2.0)
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.wait(LONGEST)
	assert_eq(field.plane("/a-1").phase, Phase.RESTING)
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))


func test_a_push_flies_one_circuit_and_comes_back() -> void:
	var field := _pushed_field()
	var stand := field.place("/a-1")
	assert_eq(field.plane("/a-1").errand, Errand.CIRCUIT)
	for phase: PlaneMotion.Phase in [Phase.TAKING_OFF, Phase.PASSING, Phase.LANDING, Phase.TAXIING, Phase.RESTING]:
		assert_true(field.until("/a-1", phase), "never reached phase %d" % phase)
	assert_eq(field.plane("/a-1").position, stand)
	field.read_again()
	assert_eq(field.plane("/a-1").phase, Phase.RESTING, "it flew the same push twice")


func test_the_crew_waits_at_the_stand_during_the_whole_circuit() -> void:
	var field := _pushed_field()
	var mechanic: MechanicMotion = field.crew.crews["/a-1"][0]
	var place := field.place("/a-1") + GroundCrew.FIRST_FOOT
	while field.plane("/a-1").phase != Phase.RESTING:
		field.wait(FRAME)
		if mechanic.place != place or mechanic.is_walking():
			fail("the mechanic left to %s" % mechanic.place)
			return


func test_a_second_push_during_the_circuit_is_ignored() -> void:
	var field := _pushed_field()
	field.until("/a-1", Phase.PASSING)
	field.read([F.busy_main("/a"), _busy("/a-1", "three", 0), F.busy("/a-2")])
	assert_eq(field.plane("/a-1").phase, Phase.PASSING)
	field.until("/a-1", Phase.RESTING)
	field.read_again()
	assert_eq(field.plane("/a-1").phase, Phase.RESTING)


func test_a_merge_during_the_circuit_flies_away() -> void:
	var field := _pushed_field()
	field.until("/a-1", Phase.PASSING)
	field.read([F.busy_main("/a"), _merged("/a-1"), F.busy("/a-2")])
	while field.plane("/a-1") != null:
		assert_true(field.plane("/a-1").phase != Phase.LANDING, "it landed")
		field.wait(FRAME)


func test_a_merge_while_landing_takes_off_again() -> void:
	var field := _pushed_field()
	field.until("/a-1", Phase.LANDING)
	field.read([F.busy_main("/a"), _merged("/a-1"), F.busy("/a-2")])
	assert_true(field.until("/a-1", Phase.TAKING_OFF))
	assert_true(field.until("/a-1", Phase.GONE))


func test_a_build_asked_for_during_the_circuit_waits_for_the_landing() -> void:
	var field := _pushed_field()
	field.until("/a-1", Phase.PASSING)
	field.read([F.busy_main("/a"), _building("/a-1"), F.busy("/a-2")])
	assert_eq(field.plane("/a-1").phase, Phase.PASSING)
	assert_true(field.until("/a-1", Phase.RESTING))
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))
	field.wait(GroundCrew.A_WALK_AWAY)
	assert_eq(field.crew.crews["/a-1"][0].position(), field.place("/a-1") + GroundCrew.FIRST_FOOT)


func test_a_push_whose_agent_left_flies_and_rolls_into_the_hangar() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), _busy("/a-1", "one", 0)])
	var stored := F.worktree("/a-1")
	stored.head = "two"
	stored.commits_to_push = 0
	field.read([F.busy_main("/a"), stored])
	assert_eq(field.plane("/a-1").errand, Errand.CIRCUIT)
	assert_true(field.until("/a-1", Phase.LANDING))
	assert_true(field.until("/a-1", Phase.GONE))


func test_a_plane_building_does_not_fly() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), _building("/a-1")])
	var pushed := _building("/a-1")
	pushed.head = "two"
	pushed.commits_to_push = 0
	field.read([F.busy_main("/a"), pushed])
	assert_eq(field.plane("/a-1").phase, Phase.RESTING)


func test_one_more_agent_walks_in_and_one_less_walks_out() -> void:
	var one := F.busy("/a-1")
	var two := F.busy("/a-1")
	two.agents.append(F.agent(AgentModel.State.BLOCKED))
	var field := Field.new()
	field.read([F.busy_main("/a"), one])
	field.read([F.busy_main("/a"), two])
	var crew: Array = field.crew.crews["/a-1"]
	assert_false(crew[0].is_walking())
	assert_true(crew[1].is_walking())
	field.wait(MechanicMotion.LONGEST_WALK + FRAME)
	assert_false(field.crew.crews["/a-1"][1].is_walking())
	field.read([F.busy_main("/a"), F.busy("/a-1", "feature/x", AgentModel.State.BLOCKED)])
	assert_eq(field.crew.crews["/a-1"].size(), 1)
	assert_eq(field.crew.leaving[0].look, AirfieldView.Look.WORKING, "the wrong one left")


func test_staying_prefers_those_with_the_same_look() -> void:
	assert_eq(GroundCrew.staying([0, 1, 2], [1, 2]), [false, true, true] as Array[bool])
	assert_eq(GroundCrew.staying([0, 1, 2], [0, 1]), [true, true, false] as Array[bool])
	assert_eq(GroundCrew.staying([0, 1], []), [false, false] as Array[bool])
	assert_eq(GroundCrew.staying([0, 1], [2]), [false, true] as Array[bool])


func test_a_project_that_becomes_a_shed_takes_its_planes_away() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.main_worktree("/a"), F.worktree("/a-1")])
	assert_true(field.traffic.planes.is_empty())
	assert_true(field.crew.leaving.is_empty())


func _longest_step(field: Field, key: String, seconds: float) -> float:
	var mechanic: MechanicMotion = field.crew.crews[key][0]
	var before := mechanic.position()
	var longest := 0.0
	for frame in int(seconds / FRAME):
		field.wait(FRAME)
		longest = maxf(longest, mechanic.position().distance_to(before))
		before = mechanic.position()
	return longest


func test_a_mechanic_that_starts_with_a_build_walks_there_without_a_jump() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.worktree("/a-1")])
	field.read([F.busy_main("/a"), _building("/a-1")])
	assert_true(_longest_step(field, "/a-1", 30.0) < 12.0, "it jumped")
	assert_eq(field.crew.crews["/a-1"][0].position(), field.place("/a-1") + GroundCrew.FIRST_FOOT)


func test_a_mechanic_never_jumps_when_the_build_ends_while_it_walks() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.worktree("/a-1")])
	field.read([F.busy_main("/a"), _building("/a-1")])
	field.wait(4.0)
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	assert_true(_longest_step(field, "/a-1", 30.0) < 12.0, "it jumped")
	assert_eq(field.crew.crews["/a-1"][0].position(), field.place("/a-1") + GroundCrew.FIRST_FOOT)


func test_planes_left_mid_work_stay_put_when_their_shed_becomes_a_hangar() -> void:
	var parked := func() -> WorktreeModel:
		var item := F.worktree("/a-2")
		item.uncommitted_changes = 3
		return item
	var field := Field.new()
	field.read([F.main_worktree("/a"), F.worktree("/a-1"), parked.call()])
	field.read([F.main_worktree("/a"), F.busy("/a-1"), parked.call()])
	assert_eq(field.plane("/a-2").phase, Phase.RESTING)
	assert_eq(field.plane("/a-2").position, field.place("/a-2"))
	assert_eq(field.plane("/a-1").phase, Phase.TAXIING)


func test_the_same_push_flies_again_when_the_timeline_comes_round() -> void:
	var field := _pushed_field()
	field.until("/a-1", Phase.RESTING)
	field.read([F.busy_main("/a"), _busy("/a-1", "one", 2), F.busy("/a-2")])
	field.read([F.busy_main("/a"), _busy("/a-1", "two", 0), F.busy("/a-2")])
	assert_eq(field.plane("/a-1").errand, Errand.CIRCUIT)


func test_a_plane_holding_keeps_its_place_when_the_airfield_changes_width() -> void:
	var bravo := func(is_busy: bool) -> ProjectModel:
		return F.project("bravo", [F.busy_main("/b") if is_busy else F.main_worktree("/b")] as Array[WorktreeModel])
	var field := Field.new()
	field.read([_waiting("/a-1", 1)], [bravo.call(true)])
	var before := field.plane("/a-1").position
	for is_busy: bool in [false, true]:
		field.read([_waiting("/a-1", 1)], [bravo.call(is_busy)])
		assert_eq(field.plane("/a-1").phase, Phase.RESTING)
		assert_eq(field.plane("/a-1").position, field.place("/a-1"))
		assert_eq(field.crew.crews["/a-1"][0].position(), field.place("/a-1") + GroundCrew.FIRST_FOOT)
	assert_eq(field.plane("/a-1").position, before)


func test_a_worktree_back_to_work_during_its_take_off_gets_a_new_plane() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), _merged("/a-1")])
	field.until("/a-1", Phase.TAKING_OFF)
	field.read([F.busy_main("/a"), _building("/a-1")])
	field.wait(PlaneMotion.TAKE_OFF_SECONDS + LONGEST)
	assert_true(field.plane("/a-1") != null, "there is no plane")
	assert_eq(field.plane("/a-1").position, field.place("/a-1"))


func test_a_second_mechanic_that_arrives_as_the_build_ends_never_jumps() -> void:
	var two := F.busy("/a-1")
	two.agents.append(F.agent(AgentModel.State.BLOCKED))
	var field := Field.new()
	field.read([F.busy_main("/a"), _building("/a-1")])
	field.read([F.busy_main("/a"), two])
	var mechanic: MechanicMotion = field.crew.crews["/a-1"][1]
	var before := mechanic.position()
	for frame in int(30.0 / FRAME):
		field.wait(FRAME)
		assert_true(mechanic.position().distance_to(before) < 12.0, "from %s to %s" % [before, mechanic.position()])
		before = mechanic.position()


func test_the_mechanic_of_the_main_checkout_never_jumps_when_it_builds() -> void:
	var main := F.busy_main("/a")
	main.build_running = 1
	var field := Field.new()
	field.read([F.busy_main("/a")])
	field.read([main])
	assert_true(_longest_step(field, "/a", 30.0) < 12.0, "it jumped")
	assert_eq(field.crew.crews["/a"][0].position(), field.place("/a") + GroundCrew.FIRST_FOOT)


func test_a_mechanic_that_walked_in_once_never_fades_again() -> void:
	var main := F.busy_main("/a")
	main.build_running = 1
	var field := Field.new()
	field.read([F.main_worktree("/a"), F.busy("/a-1")])
	field.read([F.busy_main("/a"), F.busy("/a-1")])
	field.wait(LONGEST)
	field.read([main, F.busy("/a-1")])
	for frame in 60:
		field.wait(FRAME)
		assert_eq(field.crew.crews["/a"][0].opacity(), 1.0)


func test_a_mechanic_walks_to_the_holding_line_without_crossing_the_runway() -> void:
	var waiting_for_two := _waiting("/a-1", 2)
	waiting_for_two.agents.append(F.agent(AgentModel.State.BLOCKED))
	var field := Field.new()
	field.read([F.busy_main("/a"), _waiting("/a-2", 1), _waiting("/a-1", 2)])
	field.read([F.busy_main("/a"), _waiting("/a-2", 1), waiting_for_two])
	var mechanic: MechanicMotion = field.crew.crews["/a-1"][1]
	assert_true(mechanic.is_walking())
	for point in mechanic.trip.points:
		assert_true(point.y < field.traffic.routes.layout.runway.position.y, "it goes by %s" % point)


func test_a_plane_leaving_the_last_stand_goes_down_to_its_line_first() -> void:
	var field := Field.new()
	field.read([F.busy_main("/a"), F.busy("/a-1"), F.busy("/a-2"), F.busy("/a-3")])
	field.read([F.busy_main("/a"), F.busy("/a-1"), F.busy("/a-2"), F.worktree("/a-3")])
	var from := field.plane("/a-3").position
	var neighbour := field.plane("/a-2").position
	while field.plane("/a-3").position.x > neighbour.x:
		field.wait(FRAME)
		var at := field.plane("/a-3").position
		if at.x < from.x - TaxiRoutes.TURN:
			assert_true(at.y > from.y + 20.0, "it goes by %s" % at)


func test_the_crew_walks_back_when_a_build_ends_with_a_push() -> void:
	var building := _building("/a-1")
	building.head = "one"
	building.commits_to_push = 1
	var field := Field.new()
	field.read([F.busy_main("/a"), building])
	field.read([F.busy_main("/a"), _busy("/a-1", "two", 0)])
	assert_eq(field.plane("/a-1").errand, Errand.CIRCUIT)
	assert_eq(field.crew.crews["/a-1"][0].position(), field.plane("/a-1").position + GroundCrew.FIRST_FOOT)
	assert_true(_longest_step(field, "/a-1", 20.0) < 12.0, "it jumped later")
	assert_eq(field.crew.crews["/a-1"][0].position(), field.place("/a-1") + GroundCrew.FIRST_FOOT)


func test_a_plane_on_its_way_to_fly_stays_on_the_pavement_when_its_hangar_goes() -> void:
	var bravo := func(is_busy: bool) -> ProjectModel:
		var worktree := _busy("/b-1", "two", 0) if is_busy else F.worktree("/b-1")
		return F.project("bravo", [F.main_worktree("/b"), worktree] as Array[WorktreeModel])
	var earlier := F.project("bravo", [F.main_worktree("/b"), _busy("/b-1", "one", 0)] as Array[WorktreeModel])
	var field := Field.new()
	field.read([F.busy_main("/a")], [earlier])
	field.read([F.busy_main("/a")], [bravo.call(true)])
	while field.plane("/b-1").position.y < field.traffic.routes.layout.taxiway.position.y + 24.0:
		field.wait(FRAME)
	field.read([F.busy_main("/a")], [bravo.call(false)])
	assert_eq(field.traffic.hangar_of("bravo"), -1)
	var before := field.plane("/b-1").position
	assert_true(before.x <= field.traffic.routes.layout.taxiway.end.x, "it is on the grass at %s" % before)
	while field.plane("/b-1").phase == Phase.TAXIING:
		field.wait(FRAME)
		assert_true(field.plane("/b-1").position.distance_to(before) < 30.0, "it jumped from %s" % before)
		before = field.plane("/b-1").position
	assert_eq(field.plane("/b-1").phase, Phase.TAKING_OFF)


func test_a_plane_on_a_shared_lane_stays_on_the_map_when_the_hangars_move() -> void:
	var view := AirfieldView.new()
	for index in 8:
		view.hangars.append(AirfieldView.HangarView.new())
	var many := AirfieldLayout.build(view)
	var last := view.hangars.size() - 1
	view.hangars.resize(1)
	var one := AirfieldLayout.build(view)
	var on_the_lane := Vector2(TaxiRoutes.SIDE_LANE, 120.0)
	var left := on_the_lane + AirfieldTraffic.shift(on_the_lane, many, last, one, 0, false)
	assert_true(left.x >= TaxiRoutes.SIDE_LANE, "it goes to %s" % left)
	var low := Vector2(TaxiRoutes.SIDE_LANE, many.taxiway.position.y - 10.0)
	var down := low + AirfieldTraffic.shift(low, many, 0, many, last, false)
	assert_true(down.y <= TaxiRoutes.taxi_line(many), "it goes to %s" % down)
