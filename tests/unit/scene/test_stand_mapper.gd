extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look


func _first_stand(item: WorktreeModel) -> AirfieldView.StandView:
	return StandMapper.map(F.single(item)).all_stands()[0]


func test_busy_projects_get_hangars_in_order_with_main_in_the_doorway() -> void:
	var a := F.project("alpha", [F.busy_main("/a"), F.busy("/a-1"), F.busy("/a-2")] as Array[WorktreeModel])
	var b := F.project("bravo", [F.busy_main("/b")] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([a, b] as Array[ProjectModel]))
	assert_eq(view.hangars.map(func(h): return h.name), ["alpha", "bravo"])
	assert_eq(view.hangars[0].stands.size(), 3)
	assert_true(view.hangars[0].stands[0].is_main)
	assert_true(view.sheds.is_empty())


func test_only_active_worktrees_get_a_stand() -> void:
	var worktrees: Array[WorktreeModel] = []
	for index in 80:
		worktrees.append(F.busy("/w%d" % index) if index < 5 else F.worktree("/w%d" % index))
	var view := StandMapper.map(F.airfield([F.project("alpha", worktrees)] as Array[ProjectModel]))
	assert_eq(view.hangars[0].stands.size(), 5)
	assert_eq(view.hangars[0].stored, 75)


func test_builds_problems_and_take_offs_make_a_worktree_active() -> void:
	var building := F.worktree("/a-1")
	building.build_running = 1
	var waiting := F.worktree("/a-2")
	waiting.build_waiting = 1
	var missing := F.worktree("/a-3")
	missing.folder_missing = true
	var view := StandMapper.map(F.airfield([F.project("alpha", [building, waiting, missing] as Array[WorktreeModel])] as Array[ProjectModel]))
	assert_eq(view.hangars[0].stands.size(), 3)


func test_detached_worktree_is_labelled_detached() -> void:
	assert_eq(_first_stand(F.busy("/a-1", "")).label, "detached")


func test_three_agents_get_three_looks() -> void:
	var item := F.worktree("/a-1")
	item.agents = [F.agent(AgentModel.State.WORKING), F.agent(AgentModel.State.BLOCKED), F.agent(AgentModel.State.IDLE)] as Array[AgentModel]
	assert_eq(_first_stand(item).mechanics, [Look.WORKING, Look.WAITING, Look.RESTING] as Array[Look])


func test_done_unknown_and_null_states_rest() -> void:
	assert_eq(StandMapper.look_of(AgentModel.State.DONE), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.State.IDLE), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.state_from(null)), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.state_from("thinking")), Look.RESTING)


func test_state_change_shows_in_next_round() -> void:
	var before := F.busy("/a-1")
	var after := F.busy("/a-1", "feature/x", AgentModel.State.BLOCKED)
	var view := StandMapper.map(F.single(after), F.single(before))
	assert_eq(view.all_stands()[0].mechanics, [Look.WAITING] as Array[Look])


func test_changes_without_agents_park_in_a_busy_project() -> void:
	var parked := F.worktree("/a-1")
	parked.uncommitted_changes = 5
	var view := StandMapper.map(F.airfield([F.project("alpha", [F.busy_main("/a"), parked] as Array[WorktreeModel])] as Array[ProjectModel]))
	assert_eq(view.hangars[0].stands.size(), 1)
	assert_eq(view.hangars[0].parked.size(), 1)
	assert_eq(view.hangars[0].parked[0].plane, PlaneState.PANELS_OPEN)
	assert_true(view.hangars[0].parked[0].mechanics.is_empty())


func test_changes_with_an_agent_keep_the_plane_at_its_stand() -> void:
	var item := F.busy("/a-1")
	item.uncommitted_changes = 5
	assert_eq(_first_stand(item).plane, PlaneState.PARKED)


func test_idle_worktrees_are_stored() -> void:
	var view := StandMapper.map(F.airfield([F.project("alpha", [F.busy_main("/a"), F.worktree("/a-1"), F.worktree("/a-2")] as Array[WorktreeModel])] as Array[ProjectModel]))
	assert_eq(view.hangars[0].stored, 2)
	assert_eq(view.all_stands().size(), 1)


func test_quiet_projects_become_sheds_with_their_parked_count() -> void:
	var parked := F.worktree("/b-1")
	parked.uncommitted_changes = 2
	var quiet := F.project("bravo", [F.main_worktree("/b"), parked, F.worktree("/b-2")] as Array[WorktreeModel])
	var busy := F.project("alpha", [F.busy_main("/a")] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([busy, quiet] as Array[ProjectModel]))
	assert_eq(view.hangars.size(), 1)
	assert_eq(view.sheds.size(), 1)
	assert_eq(view.sheds[0].name, "bravo")
	assert_eq(view.sheds[0].parked, 1)


func test_thirty_projects_three_busy() -> void:
	var projects: Array[ProjectModel] = []
	for index in 30:
		var main := F.busy_main("/p%d" % index) if index % 10 == 0 else F.main_worktree("/p%d" % index)
		projects.append(F.project("p%d" % index, [main] as Array[WorktreeModel]))
	var view := StandMapper.map(F.airfield(projects))
	assert_eq(view.hangars.size(), 3)
	assert_eq(view.sheds.size(), 27)


func test_builds_go_to_runway_and_holding_line_in_queue_order() -> void:
	var x := F.worktree("/x")
	x.build_running = 1
	var y := F.worktree("/y")
	y.build_waiting = 2
	var z := F.worktree("/z")
	z.build_waiting = 1
	var view := StandMapper.map(F.airfield([F.project("alpha", [x, y] as Array[WorktreeModel]), F.project("bravo", [z] as Array[WorktreeModel])] as Array[ProjectModel]))
	assert_eq(view.runway.map(func(s): return s.key), ["/x"])
	assert_eq(view.holding.map(func(s): return s.key), ["/z", "/y"])
	assert_eq(view.holding[1].holding_position, 1)


func test_equal_places_are_ordered_by_project_then_path() -> void:
	var b := F.worktree("/b")
	b.build_waiting = 1
	var a := F.worktree("/a")
	a.build_waiting = 1
	var c := F.worktree("/c")
	c.build_waiting = 1
	var view := StandMapper.map(F.airfield([F.project("alpha", [b, a] as Array[WorktreeModel]), F.project("bravo", [c] as Array[WorktreeModel])] as Array[ProjectModel]))
	assert_eq(view.holding.map(func(s): return s.key), ["/a", "/b", "/c"])


func test_mechanics_stay_at_the_stand_while_building() -> void:
	var item := F.busy("/a-1")
	item.build_running = 1
	var stand := _first_stand(item)
	assert_eq(stand.plane, PlaneState.ON_RUNWAY)
	assert_eq(stand.mechanics, [Look.WORKING] as Array[Look])


func test_merge_seen_while_running_takes_off() -> void:
	var before := F.worktree("/a-1")
	var after := F.worktree("/a-1")
	after.merged = true
	var view := StandMapper.map(F.single(after), F.single(before))
	assert_eq(view.all_stands()[0].plane, PlaneState.TAKING_OFF)


func test_merged_on_first_round_is_not_drawn() -> void:
	var item := F.worktree("/a-1")
	item.merged = true
	var view := StandMapper.map(F.single(item))
	assert_true(view.all_stands().is_empty())
	assert_eq(view.sheds.size(), 1)
	assert_eq(view.sheds[0].parked, 0)


func test_merged_in_both_rounds_is_not_drawn() -> void:
	var before := F.worktree("/a-1")
	before.merged = true
	var after := F.worktree("/a-1")
	after.merged = true
	assert_true(StandMapper.map(F.single(after), F.single(before)).all_stands().is_empty())


func test_main_checkout_never_takes_off() -> void:
	var before := F.busy_main("/a")
	var after := F.busy_main("/a")
	after.merged = true
	assert_eq(StandMapper.map(F.single(after), F.single(before)).all_stands()[0].plane, PlaneState.PARKED)


func test_feed_problem_goes_on_the_tower() -> void:
	var model := AirfieldModel.new()
	model.problem = AirfieldModel.TAXILANE_NOT_FOUND
	var view := StandMapper.map(model)
	assert_eq(view.tower_sign, "Taxilane not found")
	assert_true(view.hangars.is_empty())
	assert_true(view.sheds.is_empty())


func test_failed_project_keeps_a_closed_hangar_and_others_do_not() -> void:
	var failing := F.project("alpha", [] as Array[WorktreeModel])
	failing.problem = "status exited with 1"
	var fine := F.project("bravo", [F.busy_main("/b")] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([failing, fine] as Array[ProjectModel]))
	assert_true(view.hangars[0].closed)
	assert_eq(view.hangars[0].reason, "status exited with 1")
	assert_false(view.hangars[1].closed)


func test_missing_folder_or_unreadable_status_shows_a_cone() -> void:
	var missing := F.worktree("/a-1")
	missing.folder_missing = true
	var unreadable := F.worktree("/a-2")
	unreadable.problem = "not a git repository"
	var view := StandMapper.map(F.airfield([F.project("alpha", [missing, unreadable, F.busy("/a-3")] as Array[WorktreeModel])] as Array[ProjectModel]))
	var stands := view.all_stands()
	assert_true(stands[0].warning)
	assert_true(stands[1].warning)
	assert_false(stands[2].warning)


func test_merged_with_a_working_agent_stays_on_its_stand() -> void:
	var before := F.worktree("/a-1")
	before.agents.append(F.agent(AgentModel.State.WORKING))
	var after := F.worktree("/a-1")
	after.merged = true
	after.agents.append(F.agent(AgentModel.State.WORKING))
	var view := StandMapper.map(F.single(after), F.single(before))
	assert_eq(view.all_stands().size(), 1)
	assert_eq(view.all_stands()[0].plane, PlaneState.PARKED)
	assert_eq(view.all_stands()[0].mechanics.size(), 1)


func test_merged_takes_off_once_its_agents_leave() -> void:
	var before := F.worktree("/a-1")
	before.merged = true
	before.agents.append(F.agent(AgentModel.State.DONE))
	var after := F.worktree("/a-1")
	after.merged = true
	var view := StandMapper.map(F.single(after), F.single(before))
	assert_eq(view.all_stands()[0].plane, PlaneState.TAKING_OFF)


func _stale(project: ProjectModel, reason: String) -> ProjectModel:
	project.problem = reason
	project.read_at = 1700000000
	return project


func test_a_stale_project_stays_an_open_hangar_with_its_reason() -> void:
	var project := _stale(F.project("alpha", [F.busy("/a-1")] as Array[WorktreeModel]), "timed out")
	var view := StandMapper.map(F.airfield([project] as Array[ProjectModel]))
	assert_eq(view.hangars.size(), 1)
	assert_false(view.hangars[0].closed)
	assert_true(view.hangars[0].stale)
	assert_eq(view.hangars[0].stands.size(), 1)
	assert_eq(view.hangars[0].stands[0].mechanics, [Look.WORKING] as Array[Look])
	assert_true(view.hangars[0].reason.begins_with("timed out, last read at "))


func test_a_stale_quiet_project_is_a_hangar_not_a_shed() -> void:
	var project := _stale(F.project("alpha", [F.worktree("/a-1")] as Array[WorktreeModel]), "timed out")
	var view := StandMapper.map(F.airfield([project] as Array[ProjectModel]))
	assert_eq(view.hangars.size(), 1)
	assert_true(view.sheds.is_empty())


func test_a_project_never_read_is_closed() -> void:
	var project := F.project("alpha", [] as Array[WorktreeModel])
	project.problem = "timed out"
	var hangar := StandMapper.map(F.airfield([project] as Array[ProjectModel])).hangars[0]
	assert_true(hangar.closed)
	assert_false(hangar.stale)
	assert_eq(hangar.reason, "timed out")


func test_stale_reason_gives_the_local_time_of_the_reading() -> void:
	assert_eq(StandMapper.stale_reason("timed out", 0, 0), "timed out, last read at 00:00")
	assert_eq(StandMapper.stale_reason("exit code 1", 3600 * 13 + 60 * 7, 60), "exit code 1, last read at 14:07")


func _reading(merged: bool) -> AirfieldModel:
	var item := F.worktree("/a-1")
	item.merged = merged
	return F.airfield([F.project("alpha", [F.main_worktree("/a"), item] as Array[WorktreeModel])] as Array[ProjectModel])


func _failed_reading() -> AirfieldModel:
	var failed := F.project("alpha", [] as Array[WorktreeModel])
	failed.problem = "timed out"
	return F.airfield([failed] as Array[ProjectModel])


func _plane_of(view: AirfieldView, key: String) -> int:
	for stand in view.all_stands():
		if stand.key == key:
			return stand.plane
	return -1


func test_a_take_off_across_a_failed_reading_happens_once() -> void:
	var memory := ReadingMemory.new()
	var history := PreviousReadings.new()
	var rounds: Array[AirfieldModel] = [_reading(false), _failed_reading(), _reading(true), _failed_reading(), _reading(true)]
	var take_offs := 0
	for fresh in rounds:
		var model := memory.remember(fresh)
		if _plane_of(StandMapper.map(model, history.before(model)), "/a-1") == PlaneState.TAKING_OFF:
			take_offs += 1
	assert_eq(take_offs, 1)


func test_a_take_off_lasts_while_other_projects_are_read() -> void:
	var memory := ReadingMemory.new()
	var history := PreviousReadings.new()
	var quiet := F.project("bravo", [F.main_worktree("/b")] as Array[WorktreeModel])
	memory.remember_list(F.airfield([F.project("alpha", [] as Array[WorktreeModel]), quiet] as Array[ProjectModel]))
	memory.remember_status(_reading(false).projects[0])
	memory.remember_status(quiet)
	history.before(memory.model())
	memory.remember_status(_reading(true).projects[0])
	var states: Array[int] = []
	for step in 3:
		var model := memory.model()
		states.append(_plane_of(StandMapper.map(model, history.before(model)), "/a-1"))
		memory.remember_status(F.project("bravo", [F.main_worktree("/b")] as Array[WorktreeModel]))
	assert_eq(states, [PlaneState.TAKING_OFF, PlaneState.TAKING_OFF, PlaneState.TAKING_OFF] as Array[int])
	memory.remember_status(_reading(true).projects[0])
	var model := memory.model()
	assert_eq(_plane_of(StandMapper.map(model, history.before(model)), "/a-1"), -1)


func _pushed(now: WorktreeModel, earlier: WorktreeModel) -> bool:
	return StandMapper.was_pushed(now, earlier)


func _at(head: String, to_push: int) -> WorktreeModel:
	var item := F.busy("/a-1")
	item.head = head
	item.commits_to_push = to_push
	return item


func test_a_new_commit_with_nothing_left_to_push_is_a_push() -> void:
	assert_true(_pushed(_at("two", 0), _at("one", 0)))


func test_the_first_push_and_a_late_push_count() -> void:
	assert_true(_pushed(_at("one", 0), _at("one", WorktreeModel.NO_UPSTREAM)))
	assert_true(_pushed(_at("one", 0), _at("one", 2)))


func test_a_commit_alone_or_nothing_new_is_not_a_push() -> void:
	assert_false(_pushed(_at("two", 1), _at("one", 0)))
	assert_false(_pushed(_at("one", 0), _at("one", 0)))
	assert_false(_pushed(_at("two", WorktreeModel.NO_UPSTREAM), _at("one", WorktreeModel.NO_UPSTREAM)))


func test_a_worktree_seen_for_the_first_time_or_unreadable_before_did_not_push() -> void:
	var unreadable := _at("one", WorktreeModel.NO_UPSTREAM)
	unreadable.uncommitted_changes = WorktreeModel.UNKNOWN_CHANGES
	assert_false(_pushed(_at("one", 0), null))
	assert_false(_pushed(_at("one", 0), unreadable))
	assert_eq(StandMapper.map(F.single(_at("one", 0))).all_stands()[0].pushed_head, "")


func test_the_main_checkout_never_counts_as_pushed() -> void:
	var main := _at("two", 0)
	main.is_main = true
	assert_false(_pushed(main, _at("one", 0)))


func test_only_a_project_without_a_good_reading_before_is_seen_for_the_first_time() -> void:
	var failed := F.airfield([F.project("alpha", [] as Array[WorktreeModel])] as Array[ProjectModel])
	failed.projects[0].problem = "exit code 1"
	assert_true(StandMapper.map(F.single(F.busy("/a-1"))).all_stands()[0].first_seen)
	assert_true(StandMapper.map(F.single(F.busy("/a-1")), failed).all_stands()[0].first_seen)
	assert_false(StandMapper.map(F.single(F.busy("/a-1")), F.single(F.worktree("/a-2"))).all_stands()[0].first_seen)
