extends Suite

const WINDOW := Vector2(1280, 720)
const AIRFIELD := Vector2i(500, 200)


func _camera(screen_scale: float = 1.0) -> AirfieldCamera:
	var camera := AirfieldCamera.new()
	camera.place(AIRFIELD, WINDOW, screen_scale)
	return camera


func _local(camera: AirfieldCamera, point: Vector2) -> Vector2:
	return (point - camera.position) / camera.scale


func test_it_starts_fitting_the_whole_airfield() -> void:
	var camera := _camera()
	assert_eq(camera.mode, AirfieldCamera.Mode.FIT)
	assert_eq(camera.scale, 2.5)
	assert_eq(camera.position, Vector2(15, 110))


func test_the_first_step_in_goes_to_the_whole_scale_above_the_fit() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(640, 360), 1)
	assert_eq(camera.mode, AirfieldCamera.Mode.FREE)
	assert_eq(camera.scale, 3.0)


func test_zooming_keeps_the_point_under_the_pointer() -> void:
	var camera := AirfieldCamera.new()
	camera.place(Vector2i(1000, 600), WINDOW)
	var pointer := Vector2(400, 300)
	var before := _local(camera, pointer)
	camera.zoom_at(pointer, 1)
	camera.zoom_at(pointer, 1)
	assert_eq(camera.scale, 3.0)
	assert_true(_local(camera, pointer).distance_to(before) < 0.5, "%s moved to %s" % [before, _local(camera, pointer)])


func test_free_scales_are_whole_numbers() -> void:
	var camera := _camera()
	for step in 10:
		camera.zoom_at(Vector2(300, 300), 1)
		assert_eq(camera.scale, floorf(camera.scale))


func test_the_largest_scale_is_eight_times_the_screen_factor() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(300, 300), 20)
	assert_eq(camera.scale, 8.0)
	var retina := _camera(2.0)
	retina.zoom_at(Vector2(300, 300), 40)
	assert_eq(retina.scale, 16.0)


func test_zooming_out_past_the_smallest_free_scale_goes_back_to_fit() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(300, 300), 2)
	camera.zoom_at(Vector2(300, 300), -1)
	assert_eq(camera.mode, AirfieldCamera.Mode.FREE)
	camera.zoom_at(Vector2(300, 300), -1)
	assert_eq(camera.mode, AirfieldCamera.Mode.FIT)
	assert_eq(camera.scale, 2.5)


func test_zooming_out_in_fit_mode_changes_nothing() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(300, 300), -1)
	assert_eq(camera.mode, AirfieldCamera.Mode.FIT)
	assert_eq(camera.scale, 2.5)


func test_back_to_fit() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(300, 300), 3)
	camera.back_to_fit()
	assert_eq(camera.mode, AirfieldCamera.Mode.FIT)
	assert_eq(camera.position, Vector2(15, 110))


func test_fit_mode_does_not_pan() -> void:
	var camera := _camera()
	camera.pan(Vector2(100, 0))
	assert_eq(camera.position, Vector2(15, 110))


func test_panning_stops_at_the_airfield_edge() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(640, 360), 3)
	camera.pan(Vector2(5000, 0))
	assert_eq(camera.position.x, 0.0)
	camera.pan(Vector2(-10000, 0))
	assert_eq(camera.position.x, WINDOW.x - AIRFIELD.x * camera.scale)


func test_an_axis_smaller_than_the_window_stays_centred() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(640, 360), 1)
	assert_eq(camera.position.y, floorf((WINDOW.y - AIRFIELD.y * 3.0) / 2.0))
	camera.pan(Vector2(0, 50))
	assert_eq(camera.position.y, floorf((WINDOW.y - AIRFIELD.y * 3.0) / 2.0))


func test_a_new_reading_keeps_the_scale_and_the_centre() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(640, 360), 3)
	camera.pan(Vector2(-100, 0))
	var centre := _local(camera, WINDOW / 2.0)
	var scale := camera.scale
	camera.place(Vector2i(560, 200), WINDOW)
	assert_eq(camera.scale, scale)
	assert_true(_local(camera, WINDOW / 2.0).distance_to(centre) < 0.5)


func test_a_smaller_airfield_moves_the_view_only_to_its_edge() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(1200, 360), 3)
	camera.pan(Vector2(-5000, 0))
	camera.place(Vector2i(400, 200), WINDOW)
	assert_eq(camera.position.x, WINDOW.x - 400 * camera.scale)


func test_a_resized_window_keeps_the_centre() -> void:
	var camera := _camera()
	camera.zoom_at(Vector2(640, 360), 3)
	var centre := _local(camera, WINDOW / 2.0)
	var bigger := Vector2(1600, 900)
	camera.place(AIRFIELD, bigger)
	assert_true(_local(camera, bigger / 2.0).distance_to(centre) < 0.5)
