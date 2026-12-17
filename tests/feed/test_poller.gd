extends Suite

const FakeRunner := preload("res://tests/feed/fake_runner.gd")
const ACTIVE := "/home/dev/projects/active"
const QUIET := "/home/dev/projects/quiet%d"
const QUIET_COUNT := 9
const SCALE := 0.01
const CALL_MSEC := 5


func _status(build_waiting: String) -> String:
	return FakeRunner.read_fixture("status_beta.json").replace('"waiting":1', '"waiting":%s' % build_waiting)


func _runner() -> FakeRunner:
	var runner := FakeRunner.new()
	runner.delay_msec = CALL_MSEC
	var projects: Array[String] = ['{"id":"active","name":"active","repository":"%s"}' % ACTIVE]
	runner.respond(ACTIVE, CommandResult.success(_status("1")))
	for index in QUIET_COUNT:
		var repository := QUIET % index
		projects.append('{"id":"q%d","name":"q%d","repository":"%s"}' % [index, index, repository])
		runner.respond(repository, CommandResult.success(_status("null")))
	runner.respond("", CommandResult.success('{"projects":[%s]}' % ",".join(projects)))
	return runner


func _poller(runner: FakeRunner, received: Array[AirfieldModel] = []) -> FeedPoller:
	return FeedPoller.new(runner, func() -> String: return "/fake/bin/taxilane", func(model: AirfieldModel) -> void: received.append(model), ReadingPlan.scaled(SCALE))


func _reads_of(runner: FakeRunner, working_dir: String) -> int:
	return runner.calls().filter(func(call: Dictionary) -> bool: return call["working_dir"] == working_dir).size()


func test_commands_never_overlap() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(400)
	poller.stop()
	assert_eq(runner.max_active(), 1)


func test_an_active_project_is_read_more_often_than_quiet_ones() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(1200)
	poller.stop()
	var active := _reads_of(runner, ACTIVE)
	assert_true(active >= 6 and active <= 9, "active read %d times" % active)
	for index in QUIET_COUNT:
		var quiet := _reads_of(runner, QUIET % index)
		assert_true(quiet >= 1 and quiet <= 2, "quiet %d read %d times" % [index, quiet])
	assert_eq(_reads_of(runner, ""), 1)


func test_the_background_slows_every_pace() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.set_window(ReadingPlan.WindowState.BACKGROUND)
	poller.start()
	OS.delay_msec(1200)
	poller.stop()
	var active := _reads_of(runner, ACTIVE)
	assert_true(active >= 3 and active <= 5, "active read %d times" % active)


func test_nothing_is_read_while_minimised_and_everything_when_back() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(100)
	poller.set_window(ReadingPlan.WindowState.MINIMISED)
	OS.delay_msec(50)
	var before := runner.calls().size()
	OS.delay_msec(1500)
	assert_eq(runner.calls().size(), before)
	poller.set_window(ReadingPlan.WindowState.FRONT)
	OS.delay_msec(150)
	poller.stop()
	for index in QUIET_COUNT:
		assert_true(_reads_of(runner, QUIET % index) >= 2, "quiet %d not read again" % index)


func test_a_quiet_project_that_wakes_up_is_read_at_the_active_pace() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	OS.delay_msec(100)
	runner.respond(QUIET % 0, CommandResult.success(_status("1")))
	OS.delay_msec(1400)
	poller.stop()
	var reads := _reads_of(runner, QUIET % 0)
	assert_true(reads >= 3, "woken project read %d times" % reads)


func test_a_missing_taxilane_keeps_trying_at_the_active_pace() -> void:
	var runner := _runner()
	var lookups := [0]
	var poller := FeedPoller.new(runner, func() -> String:
		lookups[0] += 1
		return "", Callable(), ReadingPlan.scaled(SCALE))
	poller.start()
	OS.delay_msec(500)
	poller.stop()
	assert_true(lookups[0] >= 3, "looked up %d times" % lookups[0])
	assert_eq(runner.calls().size(), 0)


func test_stop_ends_the_thread_and_nothing_follows() -> void:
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


func test_start_twice_keeps_one_thread() -> void:
	var runner := _runner()
	var poller := _poller(runner)
	poller.start()
	poller.start()
	OS.delay_msec(300)
	poller.stop()
	assert_eq(runner.max_active(), 1)


func test_a_model_delivered_after_stop_is_dropped() -> void:
	var received: Array[AirfieldModel] = []
	var poller := _poller(_runner(), received)
	poller.start()
	poller.stop()
	poller.deliver(AirfieldModel.new(), 1)
	assert_true(received.is_empty())


func test_a_model_of_the_running_generation_is_delivered() -> void:
	var received: Array[AirfieldModel] = []
	var poller := _poller(_runner(), received)
	poller.start()
	poller.deliver(AirfieldModel.new(), 1)
	poller.stop()
	assert_eq(received.size(), 1)
