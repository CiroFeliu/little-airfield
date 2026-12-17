extends Suite

const WINDOW := Vector2(800, 600)
const SIZE := Vector2(120, 40)
const PIXEL := 2


func _layer(labels: Array[Dictionary], scale_factor: float, window: Vector2 = WINDOW) -> LabelLayer:
	var layer := LabelLayer.new()
	layer.lettering = Lettering.load_default()
	layer.show_labels(labels, Vector2.ZERO, scale_factor, window, PIXEL)
	return layer


func _label(lines: Array[String], anchor: Rect2) -> Array[Dictionary]:
	return [{"lines": lines, "anchor": anchor, "ink": Palette.INK}]


func test_a_tag_keeps_its_size_at_any_scale_of_the_airfield() -> void:
	var labels := _label(["feature/old-recipes-index"], Rect2(100, 100, 40, 40))
	var small := _layer(labels, 1.0)
	var large := _layer(labels, 3.0)
	assert_eq(small.tags()[0]["rect"].size, large.tags()[0]["rect"].size)
	assert_eq(small.tags()[0]["lines"], ["FEATURE/OLD-RECIPES-INDEX"] as Array[String])
	small.free()
	large.free()


func test_a_tag_sits_above_what_it_names() -> void:
	var anchor := Rect2(300, 300, 80, 60)
	var rect := Rect2(LabelLayer.place(anchor, SIZE, WINDOW, PIXEL), SIZE)
	assert_true(rect.end.y <= anchor.position.y)
	assert_eq(rect.get_center().x, anchor.get_center().x)


func test_a_tag_stays_inside_the_window_at_every_edge() -> void:
	for at: Vector2 in [Vector2(-20, 300), Vector2(780, 300), Vector2(300, -10), Vector2(300, 590), Vector2(780, 590), Vector2(-20, -20)]:
		var rect := Rect2(LabelLayer.place(Rect2(at, Vector2(60, 60)), SIZE, WINDOW, PIXEL), SIZE)
		assert_true(Rect2(Vector2.ZERO, WINDOW).encloses(rect), "%s leaves the window" % rect)


func test_a_notice_waits_at_the_bottom_away_from_the_tower() -> void:
	var layer := _layer([{"lines": ["could not open"], "ink": Palette.INK}] as Array[Dictionary], 1.0)
	var rect: Rect2 = layer.tags()[0]["rect"]
	assert_true(Rect2(Vector2.ZERO, WINDOW).encloses(rect))
	assert_true(rect.position.y > WINDOW.y / 2.0)
	layer.free()


func test_a_thing_without_a_name_gets_no_tag() -> void:
	var layer := _layer(_label([""], Rect2(100, 100, 40, 40)), 1.0)
	assert_eq(layer.tags(), [] as Array[Dictionary])
	layer.free()


func test_an_endless_error_stays_small() -> void:
	var window := Vector2(1200, 800)
	var layer := _layer([{"lines": ["error ".repeat(300)], "ink": Palette.INK}] as Array[Dictionary], 1.0, window)
	var rect: Rect2 = layer.tags()[0]["rect"]
	assert_true(rect.size.y < window.y / 4.0, str(rect))
	layer.free()


func test_a_thing_larger_than_the_window_is_named_at_the_top_of_what_shows() -> void:
	var anchor := Rect2(-900, -200, 1100, 1400)
	var rect := Rect2(LabelLayer.place(anchor, SIZE, WINDOW, PIXEL), SIZE)
	assert_eq(rect.position, Vector2(40, LabelLayer.MARGIN * PIXEL))


func test_the_notice_moves_up_when_another_tag_is_in_its_corner() -> void:
	var layer := _layer([
		{"lines": ["taxilane not found"], "anchor": Rect2(60, 900, 0, 0), "ink": Palette.RED},
		{"lines": ["could not open"], "ink": Palette.INK},
	] as Array[Dictionary], 1.0)
	var tags := layer.tags()
	assert_false(tags[0]["rect"].intersects(tags[1]["rect"]))
	for tag in tags:
		assert_true(Rect2(Vector2.ZERO, WINDOW).encloses(tag["rect"]), str(tag["rect"]))
	layer.free()


func test_the_notice_stays_clear_of_the_sign_and_of_the_hovered_name() -> void:
	var layer := _layer([
		{"lines": ["taxilane not found"], "anchor": Rect2(100, 482, 0, 0), "ink": Palette.RED},
		{"lines": ["feature/rain-gauge"], "anchor": Rect2(100, 522, 0, 0), "ink": Palette.INK},
		{"lines": ["could not open ".repeat(20)], "ink": Palette.INK},
	] as Array[Dictionary], 1.0)
	var tags := layer.tags()
	assert_eq(tags.size(), 3)
	for other in 2:
		assert_false(tags[other]["rect"].intersects(tags[2]["rect"]), "%s covers %s" % [tags[2]["rect"], tags[other]["rect"]])
	assert_true(Rect2(Vector2.ZERO, WINDOW).encloses(tags[2]["rect"]))
	layer.free()


func test_a_tag_goes_below_when_there_is_no_room_above() -> void:
	var anchor := Rect2(300, 10, 60, 60)
	assert_true(LabelLayer.place(anchor, SIZE, WINDOW, PIXEL).y >= anchor.end.y)


func test_a_long_reason_stays_inside_a_narrow_window() -> void:
	var window := Vector2(300, 400)
	var layer := _layer(_label(["orchard", "taxilane status took too long and was stopped after 90 seconds"], Rect2(250, 200, 80, 60)), 1.0, window)
	var tag := layer.tags()[0]
	assert_true(tag["lines"].size() > 2)
	assert_true(Rect2(Vector2.ZERO, window).encloses(tag["rect"]), str(tag["rect"]))
	layer.free()
