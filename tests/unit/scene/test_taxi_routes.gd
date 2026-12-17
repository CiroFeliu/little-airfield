extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const PlaneState := AirfieldView.PlaneState
const EDGE := 0.6


func _view(projects_count: int) -> AirfieldView:
	var projects: Array[ProjectModel] = []
	for index in projects_count:
		var worktrees: Array[WorktreeModel] = [F.busy_main("/p%d" % index)]
		for extra in index % 6 + 1:
			worktrees.append(F.busy("/p%d-%d" % [index, extra]))
		for extra in index % 3 + 1:
			var parked := F.worktree("/p%d-parked-%d" % [index, extra])
			parked.uncommitted_changes = 1
			worktrees.append(parked)
		var building := F.worktree("/p%d-building" % index)
		building.build_running = 1 if index == 0 else 0
		building.build_waiting = WorktreeModel.NOT_WAITING if index == 0 else index
		worktrees.append(building)
		projects.append(F.project("p%d" % index, worktrees))
	return StandMapper.map(F.airfield(projects))


func _is_paved(layout: AirfieldLayout, point: Vector2) -> bool:
	for area: Rect2i in [layout.apron, layout.taxiway, layout.entry(), layout.runway]:
		if Rect2(area).grow(EDGE).has_point(point):
			return true
	return false


func _each_route(projects_count: int, check: Callable) -> void:
	var view := _view(projects_count)
	var layout := AirfieldLayout.build(view)
	var routes := TaxiRoutes.new(layout)
	for hangar in view.hangars.size():
		var places: Array[Vector2] = [TaxiRoutes.door(layout, hangar), routes.take_off_start()]
		for stand in view.hangars[hangar].stands + view.hangars[hangar].parked:
			places.append(routes.place_of(stand, view))
		for from in places:
			for to in places:
				check.call(layout, hangar, from, to, routes.between(from, to, hangar))


func test_every_route_goes_from_one_place_to_the_other() -> void:
	for count in [1, 3, 8]:
		_each_route(count, func(_layout: AirfieldLayout, _hangar: int, from: Vector2, to: Vector2, route: PackedVector2Array) -> void:
			if not route[0].is_equal_approx(from) or route[-1].distance_to(to) > EDGE:
				fail("%s to %s gave %s" % [from, to, route]))


func test_every_route_stays_on_paved_ground() -> void:
	for count in [1, 3, 8]:
		_each_route(count, func(layout: AirfieldLayout, _hangar: int, from: Vector2, to: Vector2, route: PackedVector2Array) -> void:
			for point in route:
				if not _is_paved(layout, point):
					fail("%s to %s leaves the pavement at %s" % [from, to, point])
					return)


func test_no_route_crosses_a_building() -> void:
	for count in [1, 3, 8]:
		_each_route(count, func(layout: AirfieldLayout, _hangar: int, from: Vector2, to: Vector2, route: PackedVector2Array) -> void:
			for building: Rect2i in layout.hangars + layout.sheds + [layout.tower]:
				for index in route.size() - 1:
					var middle := (route[index] + route[index + 1]) / 2.0
					if Rect2(building).grow(-EDGE).has_point(middle):
						fail("%s to %s crosses the building at %s" % [from, to, building])
						return)


func test_a_stand_joins_the_taxiway_on_its_painted_line() -> void:
	var view := _view(1)
	var layout := AirfieldLayout.build(view)
	var routes := TaxiRoutes.new(layout)
	var lines := GroundMarkings.lead_lines(layout)
	var stand := view.hangars[0].stands[1]
	var nose := Vector2(layout.stands[stand.key]) + Vector2(AirfieldLayout.STAND_SIZE.x / 2.0, AirfieldLayout.PLANE_SIZE.y + 4)
	var painted := lines.filter(func(line: PackedVector2Array) -> bool: return line[0] == nose)[0] as PackedVector2Array
	var route := routes.between(routes.place_of(stand, view), routes.take_off_start(), 0)
	for point in painted.slice(1, painted.size() - 1):
		var nearest := INF
		for index in route.size() - 1:
			nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(point, route[index], route[index + 1]).distance_to(point))
		assert_true(nearest < 5.0, "the route is %s away from the paint at %s" % [nearest, point])


func test_two_stands_of_a_row_join_without_a_detour() -> void:
	var projects := [F.project("alpha", [F.main_worktree("/a"), F.busy("/a-1"), F.busy("/a-2"), F.busy("/a-3")] as Array[WorktreeModel])] as Array[ProjectModel]
	var view := StandMapper.map(F.airfield(projects))
	var layout := AirfieldLayout.build(view)
	var routes := TaxiRoutes.new(layout)
	var from := routes.place_of(view.hangars[0].stands[0], view)
	var to := routes.place_of(view.hangars[0].stands[1], view)
	var trip := Trip.new(routes.between(from, to, 0), 40.0, 12.0)
	assert_true(trip.length < from.distance_to(to) + 2.0 * TaxiRoutes.LATERAL, "%s long" % trip.length)


func test_a_plane_half_way_goes_on_along_the_taxiway() -> void:
	var view := _view(3)
	var layout := AirfieldLayout.build(view)
	var routes := TaxiRoutes.new(layout)
	var half_way := Vector2(layout.taxiway.size.x / 2.0, TaxiRoutes.taxi_line(layout))
	for hangar in 3:
		for point in routes.between(half_way, routes.take_off_start(), hangar):
			assert_true(point.x >= half_way.x - EDGE, "hangar %d goes back to %s" % [hangar, point])
