extends Suite

const FakeRunner := preload("res://tests/feed/fake_runner.gd")
const WORKTREE := "/home/dev/projects/beta-worktrees/feature-kite"


func _opener(runner: FakeRunner, taxilane: String = "/fake/bin/taxilane") -> WorktreeOpener:
	return WorktreeOpener.new(runner, func() -> String: return taxilane, Callable())


func test_opening_runs_taxilane_open_with_the_path() -> void:
	var runner := FakeRunner.new()
	runner.respond(WORKTREE, CommandResult.success("{}"))
	var opener := _opener(runner)
	assert_true(opener.open(WORKTREE))
	opener.wait()
	var calls := runner.calls()
	assert_eq(calls.size(), 1)
	assert_eq(Array(calls[0]["arguments"]), ["/fake/bin/taxilane", "open", WORKTREE, "--json"])
	assert_eq(calls[0]["working_dir"], WORKTREE)


func test_a_second_click_while_opening_is_ignored() -> void:
	var runner := FakeRunner.new()
	runner.delay_msec = 150
	var opener := _opener(runner)
	assert_true(opener.open(WORKTREE))
	assert_false(opener.open(WORKTREE))
	opener.wait()
	assert_eq(runner.calls().size(), 1)
	assert_false(opener.is_busy())


func test_it_can_open_again_once_done() -> void:
	var runner := FakeRunner.new()
	var opener := _opener(runner)
	opener.open(WORKTREE)
	opener.wait()
	assert_true(opener.open(WORKTREE))
	opener.wait()
	assert_eq(runner.calls().size(), 2)


func test_a_missing_taxilane_runs_nothing() -> void:
	var runner := FakeRunner.new()
	var opener := _opener(runner, "")
	opener.open(WORKTREE)
	opener.wait()
	assert_eq(runner.calls().size(), 0)
	assert_false(opener.is_busy())


func test_stop_asks_the_runner_to_stop_and_waits() -> void:
	var runner := FakeRunner.new()
	runner.delay_msec = 100
	var opener := _opener(runner)
	opener.open(WORKTREE)
	opener.stop()
	assert_eq(runner.stop_requests, 1)
	assert_false(opener.is_busy())
