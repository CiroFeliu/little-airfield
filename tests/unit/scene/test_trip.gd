extends Suite

const CORNER: PackedVector2Array = [Vector2(0, 0), Vector2(100, 0), Vector2(100, 60)]


func test_a_trip_starts_and_ends_where_its_points_do() -> void:
	var trip := Trip.new(CORNER.duplicate(), 40.0, 12.0)
	assert_eq(trip.position(), Vector2(0, 0))
	trip.advance(100.0)
	assert_true(trip.is_over())
	assert_eq(trip.position(), Vector2(100, 60))


func test_it_faces_the_stretch_it_is_on() -> void:
	var trip := Trip.new(CORNER.duplicate(), 40.0, 12.0)
	assert_eq(trip.heading("north"), "east")
	while trip.travelled() < 110.0:
		trip.advance(0.1)
	assert_eq(trip.heading("north"), "south")


func test_it_never_goes_back_nor_jumps() -> void:
	var trip := Trip.new(CORNER.duplicate(), 40.0, 12.0)
	var before := 0.0
	while not trip.is_over():
		trip.advance(1.0 / 15.0)
		var now := trip.travelled()
		assert_true(now >= before and now - before < 6.0, "from %s to %s" % [before, now])
		before = now


func test_a_long_trip_ends_within_the_longest_time() -> void:
	var trip := Trip.new(PackedVector2Array([Vector2.ZERO, Vector2(5000, 0)]), 40.0, 12.0)
	assert_eq(trip.seconds, 12.0)


func test_a_trip_to_the_same_place_is_over_at_once() -> void:
	var trip := Trip.new(PackedVector2Array([Vector2(3, 4), Vector2(3, 4)]), 40.0, 12.0)
	assert_true(trip.is_over())
	assert_eq(trip.position(), Vector2(3, 4))
	assert_eq(trip.heading("west"), "west")


func test_the_four_headings() -> void:
	assert_eq(Trip.heading_of(Vector2(1, 0)), "east")
	assert_eq(Trip.heading_of(Vector2(-1, 0)), "west")
	assert_eq(Trip.heading_of(Vector2(0, 1)), "south")
	assert_eq(Trip.heading_of(Vector2(0, -1)), "north")
