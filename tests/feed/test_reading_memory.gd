extends Suite

const F := preload("res://tests/scene_fixtures.gd")
const READ_AT := 1700000000


func _memory() -> ReadingMemory:
	var clock := [READ_AT]
	var memory := ReadingMemory.new(func() -> int:
		clock[0] += 60
		return clock[0])
	return memory


func _good(names: Array[String]) -> AirfieldModel:
	var projects: Array[ProjectModel] = []
	for project_name in names:
		projects.append(F.project(project_name, [F.busy("/%s/a" % project_name), F.worktree("/%s/b" % project_name)] as Array[WorktreeModel]))
	return F.airfield(projects)


func _failing(project_name: String, reason: String) -> ProjectModel:
	var failed := F.project(project_name, [] as Array[WorktreeModel])
	failed.problem = reason
	return failed


func test_a_good_reading_is_stamped_with_its_time() -> void:
	var known := _memory().remember(_good(["alpha"]))
	assert_eq(known.projects[0].read_at, READ_AT + 60)
	assert_eq(known.projects[0].problem, "")


func test_a_timed_out_status_keeps_the_last_good_worktrees() -> void:
	var memory := _memory()
	memory.remember(_good(["alpha", "bravo"]))
	var known := memory.remember(F.airfield([_failing("alpha", "timed out"), _good(["bravo"]).projects[0]] as Array[ProjectModel]))
	assert_eq(known.projects[0].problem, "timed out")
	assert_eq(known.projects[0].worktrees.size(), 2)
	assert_eq(known.projects[0].read_at, READ_AT + 60)
	assert_eq(known.projects[1].read_at, READ_AT + 180)


func test_failures_in_a_row_keep_the_first_good_reading() -> void:
	var memory := _memory()
	memory.remember(_good(["alpha"]))
	memory.remember(F.airfield([_failing("alpha", "exit code 1")] as Array[ProjectModel]))
	var known := memory.remember(F.airfield([_failing("alpha", "timed out")] as Array[ProjectModel]))
	assert_eq(known.projects[0].problem, "timed out")
	assert_eq(known.projects[0].worktrees.size(), 2)
	assert_eq(known.projects[0].read_at, READ_AT + 60)


func test_a_project_never_read_stays_without_worktrees() -> void:
	var known := _memory().remember(F.airfield([_failing("alpha", "timed out")] as Array[ProjectModel]))
	assert_eq(known.projects[0].read_at, 0)
	assert_true(known.projects[0].worktrees.is_empty())


func test_a_failed_project_list_keeps_the_last_projects() -> void:
	var memory := _memory()
	memory.remember(F.airfield([_good(["alpha"]).projects[0], _failing("bravo", "timed out")] as Array[ProjectModel]))
	var failed := AirfieldModel.new()
	failed.problem = "project list: exit code 1"
	var known := memory.remember(failed)
	assert_eq(known.problem, "project list: exit code 1")
	assert_eq(known.projects.map(func(p): return p.name), ["alpha", "bravo"])
	assert_eq(known.projects[0].worktrees.size(), 2)


func test_a_missing_taxilane_keeps_the_last_projects() -> void:
	var memory := _memory()
	memory.remember(_good(["alpha"]))
	var missing := AirfieldModel.new()
	missing.problem = AirfieldModel.TAXILANE_NOT_FOUND
	var known := memory.remember(missing)
	assert_eq(known.problem, AirfieldModel.TAXILANE_NOT_FOUND)
	assert_eq(known.projects.size(), 1)


func test_an_unregistered_project_is_forgotten() -> void:
	var memory := _memory()
	memory.remember(_good(["alpha", "bravo"]))
	memory.remember(_good(["bravo"]))
	var known := memory.remember(F.airfield([_failing("alpha", "timed out")] as Array[ProjectModel]))
	assert_eq(known.projects[0].read_at, 0)
	assert_true(known.projects[0].worktrees.is_empty())


func test_a_failed_project_is_active_unless_it_timed_out() -> void:
	var memory := _memory()
	memory.remember(F.airfield([_failing("alpha", "exit code 1"), _failing("bravo", CommandResult.TIMED_OUT)] as Array[ProjectModel]))
	assert_true(memory.is_active("alpha"))
	assert_false(memory.is_active("bravo"))
