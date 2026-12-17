extends Suite

const WS := ReadingPlan.WindowState
const NOW := 1000000


func _list(checked_ago: int, failed: bool = false) -> Dictionary:
	return {"checked_at": NOW - checked_ago, "failed": failed}


func _project(id: String, checked_ago: int, active: bool) -> Dictionary:
	return {"id": id, "checked_at": NOW - checked_ago if checked_ago >= 0 else -1, "active": active}


func test_the_list_goes_first_when_never_read() -> void:
	var plan := ReadingPlan.new()
	var step := plan.next({"checked_at": -1, "failed": false}, [] as Array[Dictionary], WS.FRONT, NOW)
	assert_eq(step["command"], ReadingPlan.LIST)


func test_a_project_never_read_is_due_at_once() -> void:
	var step := ReadingPlan.new().next(_list(0), [_project("a", 0, true), _project("b", -1, false)] as Array[Dictionary], WS.FRONT, NOW)
	assert_eq(step, {"command": ReadingPlan.STATUS, "id": "b"})


func test_an_active_project_is_due_after_fifteen_seconds_in_front() -> void:
	var plan := ReadingPlan.new()
	assert_eq(plan.next(_list(0), [_project("a", 14999, true)] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(0), [_project("a", 15000, true)] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.STATUS)


func test_an_active_project_waits_thirty_seconds_in_the_background() -> void:
	var plan := ReadingPlan.new()
	assert_eq(plan.next(_list(0), [_project("a", 20000, true)] as Array[Dictionary], WS.BACKGROUND, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(0), [_project("a", 30000, true)] as Array[Dictionary], WS.BACKGROUND, NOW)["command"], ReadingPlan.STATUS)


func test_a_quiet_project_waits_two_minutes_in_front_and_five_behind() -> void:
	var plan := ReadingPlan.new()
	assert_eq(plan.next(_list(0), [_project("a", 119000, false)] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(0), [_project("a", 120000, false)] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.STATUS)
	assert_eq(plan.next(_list(0), [_project("a", 299000, false)] as Array[Dictionary], WS.BACKGROUND, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(0), [_project("a", 300000, false)] as Array[Dictionary], WS.BACKGROUND, NOW)["command"], ReadingPlan.STATUS)


func test_the_list_is_read_every_five_minutes() -> void:
	var plan := ReadingPlan.new()
	assert_eq(plan.next(_list(299000), [] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(300000), [] as Array[Dictionary], WS.FRONT, NOW)["command"], ReadingPlan.LIST)


func test_a_failed_list_is_retried_at_the_active_pace_and_holds_statuses() -> void:
	var plan := ReadingPlan.new()
	var projects: Array[Dictionary] = [_project("a", 999999, true)]
	assert_eq(plan.next(_list(1000, true), projects, WS.FRONT, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(15000, true), projects, WS.FRONT, NOW)["command"], ReadingPlan.LIST)


func test_the_most_overdue_reading_goes_first() -> void:
	var projects: Array[Dictionary] = [_project("quiet", 130000, false), _project("active", 40000, true)]
	assert_eq(ReadingPlan.new().next(_list(0), projects, WS.FRONT, NOW)["id"], "active")


func test_nothing_is_read_while_minimised() -> void:
	var projects: Array[Dictionary] = [_project("a", -1, true)]
	assert_eq(ReadingPlan.new().next({"checked_at": -1, "failed": false}, projects, WS.MINIMISED, NOW)["command"], ReadingPlan.NOTHING)


func test_coming_back_to_the_front_makes_overdue_readings_due() -> void:
	var projects: Array[Dictionary] = [_project("a", 200000, false)]
	var plan := ReadingPlan.new()
	assert_eq(plan.next(_list(0), projects, WS.BACKGROUND, NOW)["command"], ReadingPlan.NOTHING)
	assert_eq(plan.next(_list(0), projects, WS.FRONT, NOW)["command"], ReadingPlan.STATUS)
