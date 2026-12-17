extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const FRAME := 1.0 / 15.0
const MINUTE := 60.0


func _layout() -> AirfieldLayout:
	return AirfieldLayout.build(StandMapper.map(F.single(F.busy("/a-1"))))


func _state(ambience: AirfieldAmbience, layout: AirfieldLayout) -> Array:
	var cloud: Variant = ambience.cloud_ground(layout) if ambience.cloud_is_out() else null
	return [cloud, ambience.cat_ground(layout), ambience.cat_is_walking(), ambience.beacon_frame(), ambience.windsock_frame()]


func test_the_same_seed_gives_the_same_moment_whatever_the_frames() -> void:
	var layout := _layout()
	var often := AirfieldAmbience.new(5)
	var seldom := AirfieldAmbience.new(5)
	for frame in int(600.0 / FRAME):
		often.advance(frame * FRAME, layout)
	for moment in [100.0, 600.0]:
		often.advance(600.0, layout)
		seldom.advance(moment, layout)
	assert_eq(_state(often, layout), _state(seldom, layout))


func test_the_cat_spends_most_of_its_time_still() -> void:
	var layout := _layout()
	var ambience := AirfieldAmbience.new(5)
	var walking := 0
	var frames := int(30.0 * MINUTE / FRAME)
	for frame in frames:
		ambience.advance(frame * FRAME, layout)
		if ambience.cat_is_walking():
			walking += 1
	assert_true(walking > 0, "it never moves")
	assert_true(walking < frames / 5, "it walks %d of %d frames" % [walking, frames])


func test_the_cat_never_jumps_and_keeps_off_the_concrete() -> void:
	var layout := _layout()
	var ambience := AirfieldAmbience.new(5)
	ambience.advance(0.0, layout)
	var before := ambience.cat_ground(layout)
	for frame in int(20.0 * MINUTE / FRAME):
		ambience.advance(frame * FRAME, layout)
		var now := ambience.cat_ground(layout)
		if now.distance_to(before) > 2.0 or Rect2(layout.apron).has_point(now):
			fail("from %s to %s" % [before, now])
			return
		before = now


func test_there_are_quiet_spells_between_clouds() -> void:
	var layout := _layout()
	var ambience := AirfieldAmbience.new(5)
	var clear := 0
	for second in int(20.0 * MINUTE):
		ambience.advance(second, layout)
		if not ambience.cloud_is_out():
			clear += 1
	assert_true(clear > 2.0 * MINUTE, "only %d clear seconds" % clear)


func test_the_windsock_is_never_faster_than_a_gust() -> void:
	var layout := _layout()
	var ambience := AirfieldAmbience.new(5)
	ambience.advance(0.0, layout)
	var before := ambience.windsock_frame()
	var turns := 0
	for frame in int(5.0 * MINUTE / FRAME):
		ambience.advance(frame * FRAME, layout)
		if ambience.windsock_frame() != before:
			turns += 1
			before = ambience.windsock_frame()
	assert_true(turns < 5.0 * MINUTE * AirfieldAmbience.GUST, "%d turns" % turns)
