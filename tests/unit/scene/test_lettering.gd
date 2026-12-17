extends Suite


func _lettering() -> Lettering:
	return Lettering.load_default()


func test_text_is_written_in_capitals() -> void:
	assert_eq(_lettering().fit("orchard", 200), "ORCHARD")


func test_text_that_does_not_fit_is_cut_without_an_ellipsis_or_a_dangling_dash() -> void:
	var lettering := _lettering()
	var fitted := lettering.fit("kite-shop-and-more", 30)
	assert_true(lettering.measure(fitted) <= 30)
	assert_false(fitted.ends_with("-"))
	assert_false(fitted.ends_with("…"))


func test_unknown_characters_use_the_fallback() -> void:
	assert_eq(_lettering().glyph_of("ñ"), "?")


func test_the_branch_loses_its_prefix() -> void:
	assert_eq(Lettering.short_branch("feature/rain-gauge"), "rain-gauge")
	assert_eq(Lettering.short_branch("main"), "main")


func test_letters_step_down_the_slope_and_stay_centred() -> void:
	var lettering := _lettering()
	var plate := {"x": 10, "y": 20, "length": 40, "slope": 1}
	var placed := lettering.place("AB", plate)
	assert_eq(placed.size(), 2)
	var cursor := (40 - lettering.measure("AB")) / 2
	assert_eq(placed[0]["x"], 10 + cursor)
	assert_true(placed[1]["y"] >= placed[0]["y"])


func test_a_mirrored_plate_keeps_its_text_readable_and_flips_its_slope() -> void:
	var mirrored := Lettering.mirror({"x": 19, "y": 13, "length": 40, "slope": 1, "ink": "17283a"}, 88)
	assert_eq(mirrored["x"], 29)
	assert_eq(mirrored["y"], 33)
	assert_eq(mirrored["slope"], -1)


func test_every_plate_names_a_known_sprite() -> void:
	for sprite_name in _lettering().plates:
		assert_true(IsoSprite.TABLE.has(sprite_name), sprite_name)
