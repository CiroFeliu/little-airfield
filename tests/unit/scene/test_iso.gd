extends Suite


func test_a_tile_becomes_a_two_to_one_diamond() -> void:
	assert_eq(Iso.project(Vector2(16, 0)), Vector2(16, 8))
	assert_eq(Iso.project(Vector2(0, 16)), Vector2(-16, 8))
	assert_eq(Iso.project(Vector2(16, 16)), Vector2(0, 16))


func test_nearer_points_are_drawn_later() -> void:
	assert_true(Iso.depth(Vector2(10, 10)) > Iso.depth(Vector2(10, 5)))
	assert_true(Iso.depth(Vector2(10, 10)) > Iso.depth(Vector2(5, 10)))


func test_the_whole_plan_fits_the_projected_size() -> void:
	var flat := Vector2i(300, 200)
	var size := Iso.size(flat)
	var origin := Iso.origin(flat)
	for corner in [Vector2(0, 0), Vector2(300, 0), Vector2(0, 200), Vector2(300, 200)]:
		var at: Vector2 = origin + Iso.project(corner)
		assert_true(at.x >= 0 and at.x <= size.x and at.y >= 0 and at.y <= size.y, str(corner))


func test_the_anchor_sits_above_the_bottom_by_a_quarter_of_the_footprint() -> void:
	assert_eq(Iso.anchor_offset(Vector2i(88, 72), Vector2i(48, 32)), Vector2(-44, -52))
	assert_eq(Iso.anchor_offset(Vector2i(48, 48), Vector2i(16, 16)), Vector2(-24, -40))


func test_the_table_matches_every_sheet_in_the_art_folder() -> void:
	for sprite_name in IsoSprite.TABLE:
		var sprite := IsoSprite.named(sprite_name)
		assert_true(sprite.texture != null, sprite_name)
		if sprite.texture != null:
			assert_eq(Vector2i(sprite.texture.get_size()), Vector2i(sprite.frame_size.x * sprite.frames, sprite.frame_size.y), sprite_name)


func test_a_plane_is_solid_in_its_middle_and_clear_in_its_corner() -> void:
	var sprite := IsoSprite.named("plane_sw")
	assert_false(sprite.opaque_at(Vector2.ZERO, Vector2(0, 0), 0, false))
	var solid := false
	for x in range(30, 60):
		if sprite.opaque_at(Vector2.ZERO, Vector2(x, 40), 0, false):
			solid = true
	assert_true(solid)
