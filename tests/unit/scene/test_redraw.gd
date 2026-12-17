extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const STEP := 0.001


func _airfield() -> Airfield:
	var waiting := F.busy("/a-1", "feature/waits", AgentModel.State.BLOCKED)
	var resting := F.busy("/a-2", "feature/rests", AgentModel.State.IDLE)
	var quiet := F.worktree("/b-1")
	quiet.uncommitted_changes = 2
	var model := F.airfield([
		F.project("alpha", [F.main_worktree("/a"), waiting, resting] as Array[WorktreeModel]),
		F.project("bravo", [F.main_worktree("/b"), quiet] as Array[WorktreeModel]),
	] as Array[ProjectModel])
	var airfield := Airfield.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(airfield)
	airfield.show_view(StandMapper.map(model))
	airfield._process(STEP)
	return airfield


func _redraws(airfield: Airfield) -> Dictionary:
	var counts := {}
	for node in airfield.thing_nodes():
		counts[node] = node.redraws
	return counts


func _plane(airfield: Airfield, key: String) -> ThingNode:
	for node in airfield.thing_nodes():
		if node.key == key and node.sprite_name.begins_with("plane"):
			return node
	return null


func _opaque_point(node: ThingNode) -> Vector2:
	var hit := node.hit()
	var rect: Rect2 = hit["rect"]
	for y in int(rect.size.y):
		for x in int(rect.size.x):
			var point := rect.position + Vector2(x, y) + Vector2(0.5, 0.5)
			if hit["opaque"].call(point):
				return point
	return rect.get_center()


func test_a_still_airfield_draws_nothing_again() -> void:
	var airfield := _airfield()
	var before := _redraws(airfield)
	airfield._process(STEP)
	airfield._process(STEP)
	assert_eq(_redraws(airfield), before)
	assert_eq(airfield.ground_paints(), 1)
	airfield.free()


func test_the_ground_is_painted_again_when_the_airfield_moves_in_the_window() -> void:
	var airfield := _airfield()
	airfield.position += Vector2(10, 0)
	airfield._process(STEP)
	assert_eq(airfield.ground_paints(), 2)
	airfield.free()


func test_a_new_round_with_the_same_airfield_redraws_nothing() -> void:
	var airfield := _airfield()
	var before := _redraws(airfield)
	var view := airfield.view
	airfield.show_view(view)
	airfield._process(STEP)
	assert_eq(_redraws(airfield), before)
	assert_eq(airfield.ground_paints(), 1)
	airfield.free()


func _point_at(airfield: Airfield, node: ThingNode) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = airfield.to_global(_opaque_point(node))
	airfield._unhandled_input(motion)
	airfield._process(STEP)


func _tag_lines(airfield: Airfield) -> Array:
	return airfield.labels().map(func(label: Dictionary) -> Array: return label["lines"])


func test_resting_the_pointer_on_a_plane_names_its_branch() -> void:
	var airfield := _airfield()
	_point_at(airfield, _plane(airfield, "/a-1"))
	assert_eq(_tag_lines(airfield), [["feature/waits"]])
	airfield.free()


func test_resting_the_pointer_on_a_mechanic_names_its_branch() -> void:
	var airfield := _airfield()
	for node in airfield.thing_nodes():
		if node.key == "/a-2" and node.sprite_name.begins_with("mechanic"):
			_point_at(airfield, node)
	assert_eq(_tag_lines(airfield), [["feature/rests"]])
	airfield.free()


func test_the_tag_stays_while_a_mechanic_moves_under_the_pointer() -> void:
	var airfield := _airfield()
	for node in airfield.thing_nodes():
		if node.sprite_name != "mechanic_waiting":
			continue
		var top_left := node.sprite.top_left(node.at)
		for index in node.sprite.frame_size.x * node.sprite.frame_size.y:
			var point := top_left + Vector2(index % node.sprite.frame_size.x + 0.5, index / node.sprite.frame_size.x + 0.5)
			var first := node.sprite.opaque_at(top_left, point, 0, node.mirrored)
			if first != node.sprite.opaque_at(top_left, point, 1, node.mirrored):
				assert_true(node.rests_under(point))
	airfield.free()


func test_the_tag_goes_when_the_pointer_leaves() -> void:
	var airfield := _airfield()
	_point_at(airfield, _plane(airfield, "/a-1"))
	airfield.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	airfield._process(STEP)
	assert_eq(_tag_lines(airfield), [])
	airfield.free()


func test_the_tower_and_the_notice_use_tags() -> void:
	var airfield := _airfield()
	var model := F.airfield([] as Array[ProjectModel])
	model.problem = "Taxilane not found"
	airfield.show_view(StandMapper.map(model))
	airfield.show_notice("Could not open")
	airfield._process(STEP)
	assert_eq(_tag_lines(airfield), [["Taxilane not found"], ["Could not open"]])
	airfield.free()


func test_a_click_on_a_plane_opens_its_worktree() -> void:
	var airfield := _airfield()
	var clicked: Array[String] = []
	airfield.worktree_clicked.connect(func(path: String) -> void: clicked.append(path))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = airfield.to_global(_opaque_point(_plane(airfield, "/a-2")))
	airfield._unhandled_input(click)
	assert_eq(clicked, ["/a-2"] as Array[String])
	airfield.free()


func test_things_are_drawn_in_depth_order() -> void:
	var airfield := _airfield()
	var last := -INF
	for child in airfield.get_child(2).get_children():
		var node := child as ThingNode
		assert_true(node.depth >= last, "%s after depth %s" % [node.sprite_name, last])
		last = node.depth
	airfield.free()


func test_before_the_first_round_the_tower_and_the_scenery_are_there() -> void:
	var airfield := Airfield.new()
	var sprites := airfield.thing_nodes().map(func(node: ThingNode) -> String: return node.sprite_name)
	assert_true(sprites.has("tower"), "no tower")
	assert_true(sprites.has("windsock"), "no windsock")
	airfield.free()


func test_a_round_moves_everything_at_once() -> void:
	var airfield := _airfield()
	var model := F.airfield([F.project("alpha", [F.main_worktree("/a"), F.busy("/a-1"), F.busy("/a-2"), F.busy("/a-3"), F.busy("/a-4"), F.busy("/a-5")] as Array[WorktreeModel])] as Array[ProjectModel])
	airfield.show_view(StandMapper.map(model))
	assert_true(_plane(airfield, "/a-5") != null, "the new plane waits for the next frame")
	var last := -INF
	for child in airfield.get_child(2).get_children():
		var node := child as ThingNode
		assert_true(node.depth >= last, "%s out of order" % node.sprite_name)
		last = node.depth
	var paints := airfield.ground_paints()
	airfield.position += Vector2(4, 0)
	airfield.scale = Vector2(2, 2)
	airfield._notification(Node2D.NOTIFICATION_TRANSFORM_CHANGED)
	assert_true(airfield.ground_paints() > paints, "the ground waits for the next frame")
	airfield.free()
