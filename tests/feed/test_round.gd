extends Suite

const FakeRunner := preload("res://tests/feed/fake_runner.gd")
const TAXILANE := "/fake/bin/taxilane"
const ALPHA := "/home/dev/projects/alpha"
const BETA := "/home/dev/projects/beta"


func _runner() -> FakeRunner:
	var runner := FakeRunner.new()
	runner.respond_fixture("", "project_list.json")
	runner.respond_fixture(ALPHA, "status_alpha.json")
	runner.respond_fixture(BETA, "status_beta.json")
	return runner


func test_one_round_runs_only_the_read_commands() -> void:
	var runner := _runner()
	var airfield := FeedRound.run_round(runner, TAXILANE)
	var calls := runner.calls()
	assert_eq(calls.size(), 3)
	assert_eq(calls[0]["arguments"], PackedStringArray([TAXILANE, "project", "list", "--json"]))
	assert_eq(calls[0]["working_dir"], "")
	assert_eq(calls[1]["arguments"], PackedStringArray([TAXILANE, "status", "--json"]))
	assert_eq(calls[1]["working_dir"], ALPHA)
	assert_eq(calls[2]["arguments"], PackedStringArray([TAXILANE, "status", "--json"]))
	assert_eq(calls[2]["working_dir"], BETA)
	assert_eq(airfield.problem, "")
	assert_eq(airfield.projects[0].worktrees.size(), 6)
	assert_eq(airfield.projects[1].worktrees.size(), 1)


func test_taxilane_not_found() -> void:
	var runner := _runner()
	var airfield := FeedRound.run_round(runner, "")
	assert_eq(airfield.problem, AirfieldModel.TAXILANE_NOT_FOUND)
	assert_true(airfield.projects.is_empty())
	assert_eq(runner.calls().size(), 0)


func test_taxilane_that_cannot_start() -> void:
	var runner := _runner()
	runner.respond("", CommandResult.not_started())
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.problem, "project list: could not start")
	assert_true(airfield.projects.is_empty())


func test_project_list_failure_gives_one_line_reason() -> void:
	var runner := _runner()
	runner.respond("", CommandResult.failure(1, "\ntaxilane: settings unreadable\nmore detail\n"))
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.problem, "project list: taxilane: settings unreadable")
	assert_eq(runner.calls().size(), 1)


func test_project_list_not_json() -> void:
	var runner := _runner()
	runner.respond_fixture("", "not_json.txt")
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.problem, "project list: unreadable output")


func test_one_failing_project_keeps_the_other() -> void:
	var runner := _runner()
	runner.respond(ALPHA, CommandResult.failure(1, "taxilane: not a git repository\n"))
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.problem, "")
	assert_eq(airfield.projects.size(), 2)
	assert_eq(airfield.projects[0].problem, "taxilane: not a git repository")
	assert_true(airfield.projects[0].worktrees.is_empty())
	assert_eq(airfield.projects[1].problem, "")
	assert_eq(airfield.projects[1].worktrees.size(), 1)


func test_failure_without_stderr_names_the_exit_code() -> void:
	var runner := _runner()
	runner.respond(BETA, CommandResult.failure(2, ""))
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.projects[1].problem, "exit code 2")


func test_timed_out_status_counts_as_failed() -> void:
	var runner := _runner()
	runner.respond(BETA, CommandResult.timeout())
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.projects[0].problem, "")
	assert_eq(airfield.projects[1].problem, "timed out")
	assert_true(airfield.projects[1].worktrees.is_empty())


func test_status_exit_zero_but_not_json() -> void:
	var runner := _runner()
	runner.respond_fixture(ALPHA, "not_json.txt")
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.projects[0].problem, "unreadable output")
	assert_eq(airfield.projects[1].worktrees.size(), 1)


func test_project_without_repository_is_not_read() -> void:
	var runner := FakeRunner.new()
	runner.respond_fixture("", "project_list_no_repository.json")
	var airfield := FeedRound.run_round(runner, TAXILANE)
	assert_eq(airfield.projects[0].problem, FeedRound.NO_REPOSITORY)
	assert_eq(runner.calls().size(), 1)


func test_status_gets_ninety_seconds_and_project_list_the_runner_default() -> void:
	var runner := _runner()
	FeedRound.run_round(runner, TAXILANE)
	var calls := runner.calls()
	assert_eq(calls[0]["timeout_msec"], 0)
	assert_eq(calls[1]["timeout_msec"], 90000)


func test_status_timeout_from_the_environment() -> void:
	assert_eq(FeedRound.status_timeout_msec(""), 90000)
	assert_eq(FeedRound.status_timeout_msec("180"), 180000)
	assert_eq(FeedRound.status_timeout_msec(" 45 "), 45000)
	assert_eq(FeedRound.status_timeout_msec("0"), 90000)
	assert_eq(FeedRound.status_timeout_msec("-5"), 90000)
	assert_eq(FeedRound.status_timeout_msec("soon"), 90000)
