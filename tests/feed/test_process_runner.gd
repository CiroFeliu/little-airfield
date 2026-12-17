extends Suite


func _runner(timeout_msec: int = 5000) -> ProcessRunner:
	var runner := ProcessRunner.new()
	runner.timeout_msec = timeout_msec
	return runner


func test_reads_output_and_exit_code() -> void:
	var result := _runner().run(PackedStringArray(["/bin/sh", "-c", "echo out; echo err >&2; exit 3"]), "")
	assert_true(result.started)
	assert_false(result.timed_out)
	assert_eq(result.exit_code, 3)
	assert_eq(result.stdout, "out\n")
	assert_eq(result.stderr, "err\n")
	assert_eq(result.failure_reason(), "err")
	assert_false(result.succeeded())


func test_runs_in_the_working_directory_with_paths_as_arguments() -> void:
	var dir := OS.get_user_data_dir().path_join("feed test dir; $(false) 'q'")
	DirAccess.make_dir_recursive_absolute(dir)
	var result := _runner().run(PackedStringArray(["/bin/pwd", "-P"]), dir)
	DirAccess.remove_absolute(dir)
	assert_true(result.succeeded(), result.stderr)
	assert_true(result.stdout.strip_edges().ends_with(dir.get_file()), result.stdout)


func test_missing_working_directory_fails_with_a_reason() -> void:
	var result := _runner().run(PackedStringArray(["/bin/pwd"]), "/nonexistent/little-airfield")
	assert_false(result.succeeded())
	assert_false(result.failure_reason().is_empty())


func test_missing_command_fails() -> void:
	var result := _runner().run(PackedStringArray(["/nonexistent/taxilane", "status", "--json"]), "/")
	assert_false(result.succeeded())


func test_large_output_does_not_block() -> void:
	var result := _runner().run(PackedStringArray(["/bin/sh", "-c", "head -c 300000 /dev/zero | tr '\\0' a"]), "")
	assert_true(result.succeeded())
	assert_eq(result.stdout.length(), 300000)


func test_utf8_output_is_kept() -> void:
	var result := _runner().run(PackedStringArray(["/bin/sh", "-c", "printf 'caf\\303\\251'"]), "")
	assert_eq(result.stdout, "café")


func test_slow_command_is_killed_at_the_timeout() -> void:
	var started := Time.get_ticks_msec()
	var result := _runner(300).run(PackedStringArray(["/bin/sleep", "5"]), "")
	var elapsed := Time.get_ticks_msec() - started
	assert_true(result.timed_out)
	assert_false(result.succeeded())
	assert_eq(result.failure_reason(), "timed out")
	assert_true(elapsed < 2000, "took %d ms" % elapsed)


func test_default_timeout_is_twenty_seconds() -> void:
	assert_eq(ProcessRunner.new().timeout_msec, 20000)


func test_stop_request_ends_the_command_and_later_ones() -> void:
	var runner := _runner()
	runner.request_stop()
	var result := runner.run(PackedStringArray(["/bin/echo", "hi"]), "")
	assert_false(result.succeeded())
	runner.clear_stop()
	assert_true(runner.run(PackedStringArray(["/bin/echo", "hi"]), "").succeeded())


func test_a_timeout_for_one_command_overrides_the_default() -> void:
	var started := Time.get_ticks_msec()
	var result := _runner(5000).run(PackedStringArray(["/bin/sleep", "3"]), "", 200)
	assert_true(result.timed_out)
	assert_true(Time.get_ticks_msec() - started < 2000)
