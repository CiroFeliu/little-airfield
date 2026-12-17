extends Suite


func _lettering() -> Lettering:
	return Lettering.load_default()


func test_text_is_written_in_capitals() -> void:
	assert_eq(_lettering().fit("orchard", 200), "ORCHARD")


func test_text_that_does_not_fit_is_cut_without_an_ellipsis_or_a_dangling_dash() -> void:
	var lettering := _lettering()
	var fitted := lettering.fit("kite-shop-and-more", 30)
	assert_true(lettering.measure(fitted) * lettering.narrowest <= 30.0)
	assert_false(fitted.ends_with("-"))
	assert_false(fitted.ends_with("…"))


func test_unknown_characters_use_the_fallback() -> void:
	assert_eq(_lettering().glyph_of("ñ"), "?")


func test_the_branch_loses_its_prefix() -> void:
	assert_eq(Lettering.short_branch("feature/rain-gauge"), "rain-gauge")
	assert_eq(Lettering.short_branch("main"), "main")


func test_text_follows_its_surface_and_stays_centred() -> void:
	var lettering := _lettering()
	var plate := {"centre": [30.0, 20.0], "right": [1.0, 0.5], "down": [-1.0, 0.5], "length": 40}
	var surface := lettering.surface("AB", plate, Vector2(100, 200))
	assert_eq(surface.x, Vector2(1.0, 0.5))
	assert_eq(surface.y, Vector2(-1.0, 0.5))
	var middle := Vector2(lettering.measure("AB"), lettering.height) / 2.0
	assert_true((surface * middle).is_equal_approx(Vector2(130, 220)))


func test_a_text_slightly_too_long_is_narrowed_before_it_is_cut() -> void:
	var lettering := _lettering()
	var length := int(lettering.measure("ORCHARD") * 0.9)
	var plate := {"centre": [0.0, 0.0], "right": [1.0, 0.0], "down": [0.0, 1.0], "length": length}
	assert_eq(lettering.fit("orchard", length), "ORCHARD")
	var width := lettering.surface("ORCHARD", plate, Vector2.ZERO).x.x * lettering.measure("ORCHARD")
	assert_true(is_equal_approx(width, length))


func test_a_mirrored_plate_keeps_its_text_readable() -> void:
	var plate := {"centre": [30.0, 20.0], "right": [1.0, 0.5], "down": [-1.25, 0.75], "length": 40, "ink": "17283a"}
	var mirrored := Lettering.mirror(plate, 88)
	assert_eq(mirrored["centre"], [58.0, 20.0])
	assert_eq(mirrored["right"], [1.0, -0.5])
	assert_eq(mirrored["down"], [1.25, 0.75])


func test_every_plate_names_a_known_sprite() -> void:
	for sprite_name in _lettering().plates:
		assert_true(IsoSprite.TABLE.has(sprite_name), sprite_name)
