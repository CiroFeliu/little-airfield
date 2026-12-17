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
	assert_eq(_lettering().glyph_of("機"), "?")


func test_accents_and_typographic_marks_become_plain_letters() -> void:
	assert_eq(Lettering.plain("mañana"), "MANANA")
	assert_eq(Lettering.plain("bu\u0301squeda"), "BUSQUEDA")
	assert_eq(Lettering.plain("can’t open “straße” — œuvre"), "CAN'T OPEN \"STRASSE\" - OEUVRE")


func test_a_text_with_too_many_lines_ends_in_an_ellipsis() -> void:
	var lettering := _lettering()
	var lines := lettering.wrap("too long ".repeat(100), 80, 3)
	assert_eq(lines.size(), 3)
	assert_true(lines[2].ends_with("…"))
	assert_true(lettering.measure(lines[2]) <= 80)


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


func _room(text: String) -> int:
	return _lettering().measure(text)


func test_a_text_that_fits_exactly_is_kept_whole() -> void:
	assert_eq(_lettering().fit("kite-shop", _room("KITE-SHOP")), "KITE-SHOP")


func test_a_long_text_is_cut_at_a_separator_near_the_end() -> void:
	assert_eq(_lettering().fit("old-recipes-index", _room("OLD-RECIPES-IN")), "OLD-RECIPES")


func test_a_long_text_is_cut_mid_word_when_the_separator_is_far() -> void:
	assert_eq(_lettering().fit("old-recipes-index", _room("OLD-RECIP")), "OLD-RECIP")


func test_a_word_that_ends_at_the_cut_is_kept() -> void:
	assert_eq(_lettering().fit("windmill-ab-cd", _room("WINDMILL-AB")), "WINDMILL-AB")


func test_a_cut_never_leaves_a_separator_at_the_end() -> void:
	assert_eq(_lettering().fit("main--index", _room("MAIN--")), "MAIN")


func test_letters_keep_their_width_on_a_short_plate() -> void:
	var plate := {"centre": [0.0, 0.0], "right": [1.0, 0.0], "down": [0.0, 1.0], "length": 5}
	assert_eq(_lettering().surface("ORCHARD", plate, Vector2.ZERO).x, Vector2(1.0, 0.0))


func test_ordinary_names_fit_their_plates_whole() -> void:
	var lettering := _lettering()
	for names: Array in [["shed", "tide-table"], ["shed", "kite-shop"], ["hangar_open", "little-airfield"], ["plane_sw", "old-keeper"], ["plane_ne", "rain-gauge"]]:
		assert_eq(lettering.fit(names[1], lettering.plates[names[0]]["length"]), (names[1] as String).to_upper())


func test_a_long_reason_is_wrapped_without_losing_anything() -> void:
	var lettering := _lettering()
	var lines := lettering.wrap("status took too long: feature/a-very-long-branch-name\nlast read at 10:30", 80, 99)
	for line in lines:
		assert_true(lettering.measure(line) <= 80, line)
	assert_eq("".join(lines).replace(" ", ""), "STATUSTOOKTOOLONG:FEATURE/A-VERY-LONG-BRANCH-NAMELASTREADAT10:30")


func test_a_word_longer_than_the_room_is_broken() -> void:
	assert_eq("".join(_lettering().wrap("x".repeat(40), 30, 99)), "X".repeat(40))


func test_a_mirrored_plate_keeps_its_text_readable() -> void:
	var plate := {"centre": [30.0, 20.0], "right": [1.0, 0.5], "down": [-1.25, 0.75], "length": 40, "ink": "17283a"}
	var mirrored := Lettering.mirror(plate, 88)
	assert_eq(mirrored["centre"], [58.0, 20.0])
	assert_eq(mirrored["right"], [1.0, -0.5])
	assert_eq(mirrored["down"], [1.25, 0.75])


func test_every_plate_names_a_known_sprite() -> void:
	for sprite_name in _lettering().plates:
		assert_true(IsoSprite.TABLE.has(sprite_name), sprite_name)
