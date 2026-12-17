extends Suite


func test_short_text_is_kept() -> void:
	assert_eq(LabelLayer.fit(ThemeDB.fallback_font, "main", 8, 100.0), "main")


func test_long_text_is_cut_with_an_ellipsis_to_fit() -> void:
	var font := ThemeDB.fallback_font
	var fitted := LabelLayer.fit(font, "feature/a-very-long-branch-name", 8, 40.0)
	assert_true(fitted.ends_with("…"))
	assert_true(font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x <= 40.0)


func test_no_limit_keeps_everything() -> void:
	assert_eq(LabelLayer.fit(ThemeDB.fallback_font, "feature/a-very-long-branch-name", 8, -1.0), "feature/a-very-long-branch-name")
