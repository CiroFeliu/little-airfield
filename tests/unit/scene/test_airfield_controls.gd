extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const WINDOW := Vector2(1280, 720)


func _controls() -> AirfieldControls:
	var model := F.airfield([
		F.project("alpha", [F.main_worktree("/a"), F.busy("/a-1", "feature/one"), F.busy("/a-2", "feature/two")] as Array[WorktreeModel]),
	] as Array[ProjectModel])
	var airfield := Airfield.new()
	var controls := AirfieldControls.new(airfield)
	airfield.add_child(controls)
	(Engine.get_main_loop() as SceneTree).root.add_child(airfield)
	airfield.show_view(StandMapper.map(model))
	airfield._process(0.001)
	controls.place(WINDOW)
	return controls


func _airfield(controls: AirfieldControls) -> Airfield:
	return controls.get_parent()


func _plane_point(airfield: Airfield, key: String) -> Vector2:
	for node in airfield.thing_nodes():
		if node.key != key or not node.sprite_name.begins_with("plane"):
			continue
		var hit := node.hit()
		var rect: Rect2 = hit["rect"]
		for y in int(rect.size.y):
			for x in int(rect.size.x):
				var point := rect.position + Vector2(x, y) + Vector2(0.5, 0.5)
				if hit["opaque"].call(point):
					return airfield.to_global(point)
	return Vector2.ZERO


func _transparent_point(airfield: Airfield, key: String) -> Vector2:
	for node in airfield.thing_nodes():
		if node.key != key or not node.sprite_name.begins_with("plane"):
			continue
		var hit := node.hit()
		var rect: Rect2 = hit["rect"]
		for y in int(rect.size.y):
			for x in int(rect.size.x):
				var point := rect.position + Vector2(x, y) + Vector2(0.5, 0.5)
				if not hit["opaque"].call(point) and Airfield.pick(airfield._hits(), point) == "":
					return airfield.to_global(point)
	return Vector2.ZERO


func _button(index: MouseButton, pressed: bool, at: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.position = at
	return event


func _move(from: Vector2, to: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.relative = to - from
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


func _key(keycode: Key, command: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.command_or_control_autoremap = command
	return event


func _clicked(airfield: Airfield) -> Array[String]:
	var clicked: Array[String] = []
	airfield.worktree_clicked.connect(func(path: String) -> void: clicked.append(path))
	return clicked


func _done(controls: AirfieldControls) -> void:
	_airfield(controls).free()


func test_a_click_opens_on_release() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var clicked := _clicked(airfield)
	var at := _plane_point(airfield, "/a-1")
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, at))
	assert_eq(clicked.size(), 0)
	controls._handle(_button(MOUSE_BUTTON_LEFT, false, at))
	assert_eq(clicked, ["/a-1"] as Array[String])
	_done(controls)


func test_a_drag_opens_nothing() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var clicked := _clicked(airfield)
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	var at := _plane_point(airfield, "/a-1")
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, at))
	controls._handle(_move(at, at + Vector2(20, 0)))
	controls._handle(_move(at + Vector2(20, 0), at))
	controls._handle(_button(MOUSE_BUTTON_LEFT, false, at))
	assert_eq(clicked.size(), 0)
	_done(controls)


func test_dragging_pans_a_zoomed_airfield() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	var before := airfield.position
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, WINDOW / 2.0))
	controls._handle(_move(WINDOW / 2.0, WINDOW / 2.0 + Vector2(-30, 0)))
	assert_eq(airfield.position, before + Vector2(-30, 0))
	_done(controls)


func test_the_wheel_zooms_one_whole_step() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var at := _plane_point(airfield, "/a-2")
	var fitted := airfield.scale.x
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, at))
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FREE)
	assert_eq(airfield.scale.x, floorf(fitted) + 1.0)
	_done(controls)


func test_a_click_after_zooming_lands_on_the_opaque_pixel() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var clicked := _clicked(airfield)
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	controls._handle(_key(KEY_RIGHT, false))
	var empty := _transparent_point(airfield, "/a-1")
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, empty))
	controls._handle(_button(MOUSE_BUTTON_LEFT, false, empty))
	assert_eq(clicked.size(), 0)
	var at := _plane_point(airfield, "/a-1")
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, at))
	controls._handle(_button(MOUSE_BUTTON_LEFT, false, at))
	assert_eq(clicked, ["/a-1"] as Array[String])
	_done(controls)


func test_without_focus_the_wheel_and_gestures_do_nothing() -> void:
	var controls := _controls()
	controls.focused = false
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 2.0
	pinch.position = WINDOW / 2.0
	controls._handle(pinch)
	controls._handle(_button(MOUSE_BUTTON_WHEEL_UP, true, WINDOW / 2.0))
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FIT)
	_done(controls)


func test_a_pinch_zooms_one_step_at_a_time() -> void:
	var controls := _controls()
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = WINDOW / 2.0
	pinch.factor = 1.1
	controls._handle(pinch)
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FIT)
	controls._handle(pinch)
	controls._handle(pinch)
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FREE)
	var scale := controls.camera.scale
	pinch.factor = 0.7
	controls._handle(pinch)
	assert_true(controls.camera.scale < scale or controls.camera.mode == AirfieldCamera.Mode.FIT)
	_done(controls)


func test_two_fingers_pan_only_when_zoomed() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var scroll := InputEventPanGesture.new()
	scroll.delta = Vector2(10, 0)
	var fitted := airfield.position
	controls._handle(scroll)
	assert_eq(airfield.position, fitted)
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	var before := airfield.position
	controls._handle(scroll)
	assert_eq(airfield.position, before + Vector2(-10, 0))
	_done(controls)


func test_command_keys_zoom_and_go_back_to_fit() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	var fitted := airfield.scale
	controls._handle(_key(KEY_EQUAL))
	assert_true(airfield.scale.x > fitted.x)
	controls._handle(_key(KEY_0))
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FIT)
	assert_eq(airfield.scale, fitted)
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_MINUS))
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FIT)
	_done(controls)


func test_a_drag_whose_release_was_lost_stops_panning() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, WINDOW / 2.0))
	var before := airfield.position
	var loose := _move(WINDOW / 2.0, WINDOW / 2.0 + Vector2(-40, 0))
	loose.button_mask = 0
	controls._handle(loose)
	assert_eq(airfield.position, before)
	_done(controls)


func test_losing_focus_ends_a_drag() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, WINDOW / 2.0))
	controls.focused = false
	controls.focused = true
	var before := airfield.position
	controls._handle(_move(WINDOW / 2.0, WINDOW / 2.0 + Vector2(-40, 0)))
	assert_eq(airfield.position, before)
	_done(controls)


func test_command_shift_zero_types_equals_on_some_layouts_and_zooms_in() -> void:
	var controls := _controls()
	var shifted := _key(KEY_0)
	shifted.shift_pressed = true
	controls._handle(shifted)
	assert_eq(controls.camera.mode, AirfieldCamera.Mode.FREE)
	_done(controls)


func test_a_new_hangar_while_zoomed_keeps_the_ground_point_at_the_centre() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	controls._handle(_key(KEY_EQUAL))
	var plane := _plane_point(airfield, "/a-2")
	var centre := WINDOW / 2.0
	var from_centre := plane - centre
	var model := F.airfield([
		F.project("alpha", [F.main_worktree("/a"), F.busy("/a-1", "feature/one"), F.busy("/a-2", "feature/two")] as Array[WorktreeModel]),
		F.project("bravo", [F.main_worktree("/b"), F.busy("/b-1"), F.busy("/b-2"), F.busy("/b-3"), F.busy("/b-4"), F.busy("/b-5")] as Array[WorktreeModel]),
	] as Array[ProjectModel])
	airfield.show_view(StandMapper.map(model))
	airfield._process(0.001)
	controls.place(WINDOW)
	var moved := _plane_point(airfield, "/a-2") - centre
	assert_true(moved.distance_to(from_centre) < controls.camera.scale, "%s became %s" % [from_centre, moved])
	_done(controls)


func test_the_tag_follows_the_pointer_while_dragging() -> void:
	var controls := _controls()
	var airfield := _airfield(controls)
	controls._handle(_key(KEY_EQUAL))
	var from := _plane_point(airfield, "/a-1")
	controls._handle(_move(from, from))
	controls._handle(_button(MOUSE_BUTTON_LEFT, true, from))
	controls._handle(_move(from, from + Vector2(6, 0)))
	var named := _plane_point(airfield, "/a-2")
	controls._handle(_move(from + Vector2(6, 0), named))
	assert_eq(airfield._hovered, named)
	controls._handle(_button(MOUSE_BUTTON_LEFT, false, named))
	controls._handle(_move(named, _plane_point(airfield, "/a-2")))
	airfield._process(0.001)
	assert_eq(airfield.labels().map(func(label: Dictionary) -> Array: return label["lines"]), [["feature/two"]])
	airfield.free()
