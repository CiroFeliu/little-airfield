extends Suite

const FakeRunner := preload("res://tests/feed/fake_runner.gd")
const REPOSITORY := "/home/dev/projects/beta"
const PAUSE_SECONDS := 0.15
const CALL_MSEC := 40


func _runner() -> FakeRunner:
	var runner := FakeRunner.new()
	runner.delay_msec = CALL_MSEC
	runner.respond(REPOSITORY, CommandResult.success(FakeRunner.read_fixture("status_beta.json")))
	runner.respond("", CommandResult.success('{"projects":[{"id":"b","name":"beta","repository":"%s"}]}' % REPOSITORY))
	return runner


func _poller(runner: FakeRunner) -> FeedPoller:
	return FeedPoller.new(runner, func() -> String: return "/fake/bin/taxilane", Callable(), PAUSE_SECONDS)


func test_rounds_never_overlap_and_pause_between_them() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(800)
	poller.stop()
	var calls := runner.calls()
	var rounds := calls.size() / 2
	assert_true(rounds >= 3, "only %d rounds" % rounds)
	assert_true(rounds <= 5, "%d rounds, pause ignored" % rounds)
	assert_eq(runner.max_active(), 1)
	for index in range(2, calls.size(), 2):
		assert_eq(calls[index]["working_dir"], "")
		var previous_end: int = calls[index - 1]["end"]
		var gap: int = calls[index]["start"] - previous_end
		assert_true(gap >= int(PAUSE_SECONDS * 1000) - 5, "gap of %d ms" % gap)


func test_stop_ends_the_thread_and_no_round_follows() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(100)
	poller.stop()
	assert_false(poller.is_running())
	assert_eq(runner.stop_requests, 1)
	var count := runner.calls().size()
	OS.delay_msec(300)
	assert_eq(runner.calls().size(), count)


func test_a_missing_taxilane_keeps_polling() -> void:
	var runner := _runner()
	var lookups := [0]
	var poller := FeedPoller.new(runner, func() -> String:
		lookups[0] += 1
		return "", Callable(), 0.05)
	poller.start()
	OS.delay_msec(300)
	poller.stop()
	assert_true(lookups[0] >= 2, "looked up %d times" % lookups[0])
	assert_eq(runner.calls().size(), 0)


func test_start_twice_keeps_one_thread() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	poller.start()
	OS.delay_msec(300)
	poller.stop()
	assert_eq(runner.max_active(), 1)


func test_a_round_delivered_after_stop_is_dropped() -> void:
	var received: Array[AirfieldModel] = []
	var poller := FeedPoller.new(_runner(), func() -> String: return "", func(model: AirfieldModel) -> void: received.append(model), PAUSE_SECONDS)
	poller.start()
	poller.stop()
	poller.deliver(AirfieldModel.new(), 1)
	assert_true(received.is_empty())


func test_a_round_of_the_running_generation_is_delivered() -> void:
	var received: Array[AirfieldModel] = []
	var runner := _runner()
	var poller := FeedPoller.new(runner, func() -> String: return "", func(model: AirfieldModel) -> void: received.append(model), 10.0)
	poller.start()
	poller.deliver(AirfieldModel.new(), 1)
	poller.stop()
	assert_eq(received.size(), 1)

