extends Suite


func test_no_arguments_is_live_without_capture() -> void:
	var options := LaunchOptions.parse(PackedStringArray(), "/work")
	assert_false(options.demo)
	assert_eq(options.capture_path, "")
	assert_eq(options.error, "")


func test_demo_with_capture_resolves_a_relative_path() -> void:
	var options := LaunchOptions.parse(PackedStringArray(["--demo", "--capture", "shot.png", "--capture-after", "1.5"]), "/work")
	assert_true(options.demo)
	assert_eq(options.capture_path, "/work/shot.png")
	assert_eq(options.capture_after, 1.5)
	assert_eq(options.error, "")


func test_capture_without_demo_is_refused() -> void:
	var options := LaunchOptions.parse(PackedStringArray(["--capture", "/tmp/shot.png"]), "/work")
	assert_true(options.error.contains("--demo"))


func test_capture_needs_a_value() -> void:
	assert_eq(LaunchOptions.parse(PackedStringArray(["--demo", "--capture"]), "/work").error, "--capture needs a value")


func test_capture_after_needs_a_number() -> void:
	assert_true(LaunchOptions.parse(PackedStringArray(["--demo", "--capture-after", "soon"]), "/work").error != "")


func test_unknown_options_are_refused() -> void:
	assert_eq(LaunchOptions.parse(PackedStringArray(["--live"]), "/work").error, "Unknown option: --live")
