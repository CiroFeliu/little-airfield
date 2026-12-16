extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look


func test_one_hangar_per_project_in_order_with_main_first() -> void:
	var a := F.project("alpha", [F.main_worktree("/a"), F.worktree("/a-1"), F.worktree("/a-2")] as Array[WorktreeModel])
	var b := F.project("bravo", [F.main_worktree("/b")] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([a, b] as Array[ProjectModel]))
	assert_eq(view.hangars.size(), 2)
	assert_eq(view.hangars[0].name, "alpha")
	assert_eq(view.hangars[1].name, "bravo")
	assert_eq(view.hangars[0].stands.size(), 3)
	assert_true(view.hangars[0].stands[0].is_main)
	assert_eq(view.hangars[1].stands.size(), 1)


func test_detached_worktree_is_labelled_detached() -> void:
	var view := StandMapper.map(F.single(F.worktree("/a-1", "")))
	assert_eq(view.all_stands()[0].label, "detached")


func test_three_agents_get_three_looks() -> void:
	var item := F.worktree("/a-1")
	item.agents = [F.agent(AgentModel.State.WORKING), F.agent(AgentModel.State.BLOCKED), F.agent(AgentModel.State.IDLE)] as Array[AgentModel]
	var stand := StandMapper.map(F.single(item)).all_stands()[0]
	assert_eq(stand.mechanics, [Look.WORKING, Look.WAITING, Look.RESTING] as Array[Look])


func test_done_unknown_and_null_states_rest() -> void:
	assert_eq(StandMapper.look_of(AgentModel.State.DONE), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.State.IDLE), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.state_from(null)), Look.RESTING)
	assert_eq(StandMapper.look_of(AgentModel.state_from("thinking")), Look.RESTING)


func test_state_change_shows_in_next_round() -> void:
	var before := F.worktree("/a-1")
	before.agents = [F.agent(AgentModel.State.WORKING)] as Array[AgentModel]
	var after := F.worktree("/a-1")
	after.agents = [F.agent(AgentModel.State.BLOCKED)] as Array[AgentModel]
	var view := StandMapper.map(F.single(after), F.single(before))
	assert_eq(view.all_stands()[0].mechanics, [Look.WAITING] as Array[Look])


func test_changes_without_agents_open_the_panels() -> void:
	var item := F.worktree("/a-1")
	item.uncommitted_changes = 5
	assert_eq(StandMapper.map(F.single(item)).all_stands()[0].plane, PlaneState.PANELS_OPEN)


func test_changes_with_an_agent_keep_the_plane_parked() -> void:
	var item := F.worktree("/a-1")
	item.uncommitted_changes = 5
	item.agents = [F.agent(AgentModel.State.WORKING)] as Array[AgentModel]
	assert_eq(StandMapper.map(F.single(item)).all_stands()[0].plane, PlaneState.PARKED)


func test_no_agents_and_no_changes_is_parked() -> void:
	assert_eq(StandMapper.map(F.single(F.worktree("/a-1"))).all_stands()[0].plane, PlaneState.PARKED)


func test_builds_go_to_runway_and_holding_line_in_queue_order() -> void:
	var x := F.worktree("/x")
	x.build_running = 1
	var y := F.worktree("/y")
	y.build_waiting = 2
	var z := F.worktree("/z")
	z.build_waiting = 1
	var other := F.project("bravo", [z] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([F.project("alpha", [x, y] as Array[WorktreeModel]), other] as Array[ProjectModel]))
	assert_eq(view.runway.size(), 1)
	assert_eq(view.runway[0].key, "/x")
	assert_eq(view.holding.size(), 2)
	assert_eq(view.holding[0].key, "/z")
	assert_eq(view.holding[0].holding_position, 0)
	assert_eq(view.holding[1].key, "/y")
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
	var item := F.worktree("/a-1")
	item.build_running = 1
	item.agents = [F.agent(AgentModel.State.WORKING)] as Array[AgentModel]
	var stand := StandMapper.map(F.single(item)).all_stands()[0]
	assert_eq(stand.plane, PlaneState.ON_RUNWAY)
	assert_eq(stand.mechanics, [Look.WORKING] as Array[Look])


func test_merge_seen_while_running_takes_off() -> void:
	var before := F.worktree("/a-1")
	var after := F.worktree("/a-1")
	after.merged = true
	assert_eq(StandMapper.map(F.single(after), F.single(before)).all_stands()[0].plane, PlaneState.TAKING_OFF)


func test_merged_on_first_round_is_departed() -> void:
	var item := F.worktree("/a-1")
	item.merged = true
	assert_eq(StandMapper.map(F.single(item)).all_stands()[0].plane, PlaneState.DEPARTED)


func test_merged_in_both_rounds_is_departed() -> void:
	var before := F.worktree("/a-1")
	before.merged = true
	var after := F.worktree("/a-1")
	after.merged = true
	assert_eq(StandMapper.map(F.single(after), F.single(before)).all_stands()[0].plane, PlaneState.DEPARTED)


func test_main_checkout_never_takes_off() -> void:
	var before := F.main_worktree("/a")
	var after := F.main_worktree("/a")
	after.merged = true
	assert_eq(StandMapper.map(F.single(after), F.single(before)).all_stands()[0].plane, PlaneState.PARKED)


func test_feed_problem_goes_on_the_tower() -> void:
	var model := AirfieldModel.new()
	model.problem = AirfieldModel.TAXILANE_NOT_FOUND
	var view := StandMapper.map(model)
	assert_eq(view.tower_sign, "Taxilane not found")
	assert_true(view.hangars.is_empty())


func test_failed_project_has_a_closed_hangar_and_others_do_not() -> void:
	var failing := F.project("alpha", [] as Array[WorktreeModel])
	failing.problem = "status exited with 1"
	var fine := F.project("bravo", [F.main_worktree("/b")] as Array[WorktreeModel])
	var view := StandMapper.map(F.airfield([failing, fine] as Array[ProjectModel]))
	assert_true(view.hangars[0].closed)
	assert_eq(view.hangars[0].reason, "status exited with 1")
	assert_false(view.hangars[1].closed)


func test_missing_folder_or_unreadable_status_shows_a_cone() -> void:
	var missing := F.worktree("/a-1")
	missing.folder_missing = true
	var unreadable := F.worktree("/a-2")
	unreadable.problem = "not a git repository"
	var view := StandMapper.map(F.airfield([F.project("alpha", [missing, unreadable, F.worktree("/a-3")] as Array[WorktreeModel])] as Array[ProjectModel]))
	var stands := view.all_stands()
	assert_true(stands[0].warning)
	assert_true(stands[1].warning)
	assert_false(stands[2].warning)
