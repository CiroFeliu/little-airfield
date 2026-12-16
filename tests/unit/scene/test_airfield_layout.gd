extends Suite

const F := preload("res://tests/scene_fixtures.gd")


func _two_projects() -> AirfieldView:
	var a := F.project("alpha", [F.main_worktree("/a"), F.worktree("/a-1"), F.worktree("/a-2")] as Array[WorktreeModel])
	var b := F.project("bravo", [F.main_worktree("/b")] as Array[WorktreeModel])
	return StandMapper.map(F.airfield([a, b] as Array[ProjectModel]))


func test_scale_is_three_when_it_fits() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(1280, 720)), 3)


func test_scale_drops_to_two_when_three_is_too_wide() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(500, 200), Vector2i(1280, 720)), 2)


func test_scale_never_goes_below_one() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(5000, 3000), Vector2i(1280, 720)), 1)


func test_scale_doubles_its_ceiling_on_a_retina_screen() -> void:
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(2560, 1440), 2.0), 6)
	assert_eq(AirfieldLayout.scale_for(Vector2i(400, 200), Vector2i(1280, 720), 2.0), 3)


func test_hangars_are_placed_left_to_right_in_project_order() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	assert_eq(layout.hangars.size(), 2)
	assert_true(layout.hangars[0].end.x <= layout.hangars[1].position.x)
	assert_true(layout.tower.end.x <= layout.hangars[0].position.x)


func test_main_plane_sits_in_the_doorway_and_stands_in_front() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	var door: Vector2i = layout.stands["/a"]
	assert_true(layout.hangars[0].has_point(door))
	var hangar_middle := layout.hangars[0].position.x + AirfieldLayout.HANGAR_SIZE.x / 2
	assert_eq(door.x + AirfieldLayout.PLANE_SIZE.x / 2, hangar_middle)
	var stand: Vector2i = layout.stands["/a-1"]
	assert_true(stand.y >= layout.hangars[0].end.y)
	assert_true(layout.stands["/a-2"].x > stand.x)


func test_nothing_overlaps_the_runway() -> void:
	var layout := AirfieldLayout.build(_two_projects())
	for key in layout.stands:
		assert_true(layout.stands[key].y + AirfieldLayout.STAND_SIZE.y <= layout.taxiway.position.y)
	assert_true(layout.taxiway.end.y <= layout.runway.position.y)
	assert_eq(layout.size.y, layout.runway.end.y + AirfieldLayout.MARGIN)


func test_first_in_line_is_closest_to_where_the_take_off_starts() -> void:
	var x := F.worktree("/x")
	x.build_waiting = 1
	var y := F.worktree("/y")
	y.build_waiting = 2
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield([F.project("alpha", [x, y] as Array[WorktreeModel])] as Array[ProjectModel])))
	assert_eq(layout.holding.size(), 2)
	assert_true(layout.holding[0].x < layout.holding[1].x)


func test_many_stands_wrap_into_rows() -> void:
	var worktrees: Array[WorktreeModel] = []
	for index in 6:
		worktrees.append(F.worktree("/w%d" % index))
	var layout := AirfieldLayout.build(StandMapper.map(F.airfield([F.project("alpha", worktrees)] as Array[ProjectModel])))
	assert_eq(layout.stands["/w4"].x, layout.stands["/w0"].x)
	assert_true(layout.stands["/w4"].y > layout.stands["/w0"].y)
