extends Suite

const F := preload("res://tests/scene_fixtures.gd")


func _layout(projects_count: int) -> AirfieldLayout:
	var projects: Array[ProjectModel] = []
	for index in projects_count:
		var worktrees: Array[WorktreeModel] = [F.main_worktree("/p%d" % index)]
		for extra in index % 5 + 1:
			worktrees.append(F.busy("/p%d-%d" % [index, extra]))
		projects.append(F.project("p%d" % index, worktrees))
	projects.append(F.project("quiet", [F.main_worktree("/quiet")] as Array[WorktreeModel]))
	return AirfieldLayout.build(StandMapper.map(F.airfield(projects)))


func test_every_building_stands_on_the_concrete() -> void:
	for count in [0, 1, 3, 12]:
		var layout := _layout(count)
		var buildings: Array[Rect2i] = [layout.tower]
		buildings.append_array(layout.hangars)
		buildings.append_array(layout.sheds)
		for building in buildings:
			assert_true(layout.apron.encloses(building), "%s is off the apron with %d projects" % [building, count])


func test_the_ground_falls_on_the_tile_grid() -> void:
	for count in [0, 1, 3, 12]:
		var layout := _layout(count)
		for area: Rect2i in [layout.apron, layout.taxiway, layout.runway, layout.entry()]:
			for edge: int in [area.position.x, area.position.y, area.end.x, area.end.y]:
				assert_eq(edge % AirfieldLayout.TILE, 0, "%s with %d projects" % [area, count])


func test_a_line_joins_every_hangar_door_to_the_taxiway() -> void:
	for count in [0, 1, 3, 12]:
		var layout := _layout(count)
		var taxi := layout.taxiway.position.y + layout.taxiway.size.y / 2.0
		var lines := GroundMarkings.lead_lines(layout)
		for hangar in layout.hangars:
			var door := Vector2(hangar.position.x + hangar.size.x / 2.0, hangar.end.y)
			var joined := lines.any(func(line: PackedVector2Array) -> bool: return line[0] == door and is_equal_approx(line[-1].y, taxi))
			assert_true(joined, "the hangar at %s has no line with %d projects" % [hangar.position, count])


func test_every_line_stays_on_paved_ground() -> void:
	for count in [0, 1, 3, 12]:
		var layout := _layout(count)
		for line in GroundMarkings.lead_lines(layout):
			for point in line:
				var paved := Rect2(layout.apron).grow(0.5).has_point(point) or Rect2(layout.taxiway).grow(0.5).has_point(point) or Rect2(layout.entry()).grow(0.5).has_point(point)
				assert_true(paved, "%s is on the grass with %d projects" % [point, count])
