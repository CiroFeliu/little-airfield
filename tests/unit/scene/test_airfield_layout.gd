extends Suite

const F := preload("res://tests/scene_fixtures.gd")


func _two_projects() -> AirfieldView:
	var a := F.project("alpha", [F.busy_main("/a"), F.busy("/a-1"), F.busy("/a-2")] as Array[WorktreeModel])
	var b := F.project("bravo", [F.busy_main("/b")] as Array[WorktreeModel])
	return StandMapper.map(F.airfield([a, b] as Array[ProjectModel]))


func test_scale_is_three_when_it_fits() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(1280, 720)), 3.0)


func test_scale_drops_to_two_when_three_is_too_wide() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(500, 200), Vector2i(1280, 720)), 2.5)


func test_scale_never_goes_below_one() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(5000, 3000), Vector2i(1280, 720)), 1.0)


func test_scale_doubles_its_ceiling_on_a_retina_screen() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(2560, 1440), 2.0), 6.0)
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(1280, 720), 2.0), 3.0)


func test_hangars_are_placed_left_to_right_in_project_order() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	assert_eq(layout.hangars.size(), 2)
	assert_true(layout.hangars[0].end.x <= layout.hangars[1].position.x)
	assert_true(layout.tower.end.x <= layout.hangars[0].position.x)


func test_main_plane_sits_in_the_middle_of_the_doorway() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	var door: Vector2i = layout.planes["/a"]
	assert_true(layout.hangars[0].has_point(door))
	assert_eq(door.x + AirfieldLayout.PLANE_SIZE.x / 2, layout.hangars[0].position.x + AirfieldLayout.HANGAR_SIZE.x / 2)


func test_stands_are_in_front_of_their_hangar() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	var stand: Vector2i = layout.stands["/a-1"]
	assert_true(stand.y >= layout.hangars[0].end.y)
	assert_true(layout.stands["/a-2"].x > stand.x)


func test_nothing_overlaps_the_taxiway() -> void:
	var parked := F.worktree("/a-3")
	parked.uncommitted_changes = 1
	var view := StandMapper.map(F.airfield([F.project("alpha", [F.busy_main("/a"), F.busy("/a-1"), parked] as Array[WorktreeModel])] as Array[ProjectModel]))
	var layout := AirfieldLayout.build(view)
	for key in layout.planes:
		assert_true(layout.planes[key].y + AirfieldLayout.PLANE_SIZE.y <= layout.taxiway.position.y, key)
	assert_true(layout.taxiway.end.y <= layout.runway.position.y)
	assert_eq(layout.size.y, layout.runway.end.y + AirfieldLayout.MARGIN)


func test_parked_planes_stand_close_together_below_the_stands() -> void:
	var worktrees: Array[WorktreeModel] = [F.busy_main("/a"), F.busy("/a-1")]
	for index in 3:
		var parked := F.worktree("/p%d" % index)
		parked.uncommitted_changes = 1
		worktrees.append(parked)
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield([F.project("alpha", worktrees)] as Array[ProjectModel])))
	assert_eq(layout.planes["/p1"].x - layout.planes["/p0"].x, AirfieldLayout.PARKING_PITCH.x)
	assert_true(layout.planes["/p0"].y >= layout.stands["/a-1"].y + AirfieldLayout.STAND_SIZE.y)
	assert_false(layout.stands.has("/p0"))


func test_first_in_line_is_closest_to_where_the_take_off_starts() -> void:
	var x := F.worktree("/x")
	x.build_waiting = 1
	var y := F.worktree("/y")
	y.build_waiting = 2
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield([F.project("alpha", [x, y] as Array[WorktreeModel])] as Array[ProjectModel])))
	assert_true(layout.holding[0].x > layout.holding[1].x)


func test_many_stands_wrap_into_rows() -> void:
	var worktrees: Array[WorktreeModel] = []
	for index in 6:
		worktrees.append(F.busy("/w%d" % index))
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield([F.project("alpha", worktrees)] as Array[ProjectModel])))
	assert_eq(layout.stands["/w4"].x, layout.stands["/w0"].x)
	assert_true(layout.stands["/w4"].y > layout.stands["/w0"].y)


func test_sheds_sit_behind_the_hangars_and_wrap() -> void:
	var projects: Array[ProjectModel] = [F.project("busy", [F.busy_main("/busy")] as Array[WorktreeModel])]
	for index in 27:
		projects.append(F.project("q%d" % index, [F.main_worktree("/q%d" % index)] as Array[WorktreeModel]))
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield(projects)))
	assert_eq(layout.sheds.size(), 27)
	assert_true(layout.sheds[26].end.y <= layout.hangars[0].position.y)
	assert_true(layout.sheds[26].position.y > layout.sheds[0].position.y)
	for shed in layout.sheds:
		assert_true(shed.end.x <= layout.size.x)


func test_thirty_projects_and_eighty_worktrees_fit_a_small_window() -> void:
	var projects: Array[ProjectModel] = []
	var count := 0
	for index in 30:
		var worktrees: Array[WorktreeModel] = [F.main_worktree("/p%d" % index)]
		for extra in (6 if index < 10 else 2):
			var item := F.worktree("/p%d-%d" % [index, extra])
			if count % 9 == 0:
				item.agents = [F.agent(AgentModel.State.WORKING)] as Array[AgentModel]
			elif count % 3 == 0:
				item.uncommitted_changes = 2
			worktrees.append(item)
			count += 1
		projects.append(F.project("p%d" % index, worktrees))
	assert_eq(count, 100)
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield(projects)))
	assert_true(layout.size.x <= 1280 and layout.size.y <= 720, "size %s" % layout.size)


func test_every_stored_tail_is_drawn_after_its_hangar() -> void:
	var size: Vector2i = IsoSprite.TABLE["hangar_open"][2]
	var hangar := Iso.depth(Vector2(size) / 2.0)
	for slot in Airfield.TAIL_SLOTS:
		assert_true(Iso.depth(Vector2(slot, size.y - 10)) > hangar, "the tail at %d ties with its hangar" % slot)
