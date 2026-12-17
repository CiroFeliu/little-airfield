extends Suite


func _exists_among(paths: Array) -> Callable:
	return func(candidate: String) -> bool: return paths.has(candidate)


func test_environment_variable_wins() -> void:
	var found := TaxilaneLocator.locate("/custom/taxilane", "/usr/bin", "/home/dev", _exists_among(["/usr/bin/taxilane"]), "/work")
	assert_eq(found, "/custom/taxilane")


func test_path_is_searched_in_order() -> void:
	var exists := _exists_among(["/second/taxilane", "/third/taxilane"])
	assert_eq(TaxilaneLocator.locate("", "/first:/second:/third", "/home/dev", exists, "/work"), "/second/taxilane")


func test_path_comes_before_fallbacks() -> void:
	var exists := _exists_among(["/tools/taxilane", "/opt/homebrew/bin/taxilane"])
	assert_eq(TaxilaneLocator.locate("", "/usr/bin:/tools", "/home/dev", exists, "/work"), "/tools/taxilane")


func test_started_from_the_dock_without_path() -> void:
	var exists := _exists_among(["/opt/homebrew/bin/taxilane", "/usr/local/bin/taxilane"])
	assert_eq(TaxilaneLocator.locate("", "/usr/bin:/bin", "/home/dev", exists, "/work"), "/opt/homebrew/bin/taxilane")


func test_fallbacks_follow_their_order() -> void:
	var exists := _exists_among(["/usr/local/bin/taxilane", "/home/dev/.local/bin/taxilane"])
	assert_eq(TaxilaneLocator.locate("", "", "/home/dev", exists, "/work"), "/usr/local/bin/taxilane")
	assert_eq(TaxilaneLocator.locate("", "", "/home/dev", _exists_among(["/home/dev/.local/bin/taxilane"]), "/work"), "/home/dev/.local/bin/taxilane")


func test_nothing_found_is_empty() -> void:
	assert_eq(TaxilaneLocator.locate("", "/usr/bin", "/home/dev", _exists_among([]), "/work"), "")


func test_home_fallback_skipped_without_home() -> void:
	assert_eq(TaxilaneLocator.locate("", "", "", _exists_among(["/.local/bin/taxilane"]), "/work"), "")


func test_relative_override_becomes_absolute() -> void:
	assert_eq(TaxilaneLocator.locate("./bin/taxilane", "", "/home/dev", _exists_among([]), "/work"), "/work/bin/taxilane")


func test_bare_override_is_left_to_the_shell() -> void:
	assert_eq(TaxilaneLocator.locate("taxilane", "", "/home/dev", _exists_among([]), "/work"), "taxilane")


func test_relative_path_entry_becomes_absolute() -> void:
	assert_eq(TaxilaneLocator.locate("", "bin:/usr/bin", "/home/dev", _exists_among(["/work/bin/taxilane"]), "/work"), "/work/bin/taxilane")


func test_relative_path_entry_skipped_without_working_dir() -> void:
	assert_eq(TaxilaneLocator.locate("", "bin", "/home/dev", _exists_among(["bin/taxilane"]), ""), "")
