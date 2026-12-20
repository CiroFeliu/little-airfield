extends Suite

const FakeRunner := preload("res://tests/feed/fake_runner.gd")


func _status(fixture: String) -> ProjectModel:
	return TaxilaneParser.parse_status(FakeRunner.read_fixture(fixture), ProjectModel.new())


func _alpha_worktree(index: int) -> WorktreeModel:
	return _status("status_alpha.json").worktrees[index]


func test_project_list_reads_projects_and_ignores_extra_fields() -> void:
	var airfield := TaxilaneParser.parse_project_list(FakeRunner.read_fixture("project_list.json"))
	assert_eq(airfield.problem, "")
	assert_eq(airfield.projects.size(), 2)
	assert_eq(airfield.projects[0].id, "p-alpha")
	assert_eq(airfield.projects[0].name, "alpha")
	assert_eq(airfield.projects[0].repository, "/home/dev/projects/alpha")
	assert_eq(airfield.projects[1].name, "beta")


func test_project_list_empty() -> void:
	var airfield := TaxilaneParser.parse_project_list(FakeRunner.read_fixture("project_list_empty.json"))
	assert_eq(airfield.problem, "")
	assert_true(airfield.projects.is_empty())


func test_project_list_not_json_is_unreadable() -> void:
	var airfield := TaxilaneParser.parse_project_list(FakeRunner.read_fixture("not_json.txt"))
	assert_eq(airfield.problem, TaxilaneParser.UNREADABLE_OUTPUT)
	assert_true(airfield.projects.is_empty())


func test_top_level_that_is_not_an_object_is_unreadable() -> void:
	var text := FakeRunner.read_fixture("top_level_array.json")
	assert_eq(TaxilaneParser.parse_project_list(text).problem, TaxilaneParser.UNREADABLE_OUTPUT)
	assert_eq(TaxilaneParser.parse_status(text, ProjectModel.new()).problem, TaxilaneParser.UNREADABLE_OUTPUT)
	assert_eq(TaxilaneParser.parse_project_list("").problem, TaxilaneParser.UNREADABLE_OUTPUT)


func test_status_reads_every_worktree() -> void:
	var project := _status("status_alpha.json")
	assert_eq(project.problem, "")
	assert_eq(project.worktrees.size(), 6)


func test_main_worktree_with_working_agent_and_running_build() -> void:
	var worktree := _alpha_worktree(0)
	assert_eq(worktree.path, "/home/dev/projects/alpha")
	assert_eq(worktree.branch, "main")
	assert_true(worktree.is_main)
	assert_false(worktree.folder_missing)
	assert_eq(worktree.problem, "")
	assert_eq(worktree.uncommitted_changes, 2)
	assert_false(worktree.merged)
	assert_eq(worktree.build_running, 1)
	assert_eq(worktree.build_waiting, WorktreeModel.NOT_WAITING)
	assert_eq(worktree.agents.size(), 1)
	assert_eq(worktree.agents[0].name, "claude")
	assert_eq(worktree.agents[0].state, AgentModel.State.WORKING)


func test_blocked_agent_and_waiting_build() -> void:
	var worktree := _alpha_worktree(1)
	assert_false(worktree.is_main)
	assert_eq(worktree.branch, "feature/wings")
	assert_eq(worktree.agents[0].state, AgentModel.State.BLOCKED)
	assert_eq(worktree.build_running, 0)
	assert_eq(worktree.build_waiting, 2)


func test_agent_states_including_null_and_unknown() -> void:
	var worktree := _alpha_worktree(2)
	var states: Array = worktree.agents.map(func(agent: AgentModel) -> AgentModel.State: return agent.state)
	assert_eq(states, [AgentModel.State.DONE, AgentModel.State.IDLE, AgentModel.State.UNKNOWN, AgentModel.State.UNKNOWN])
	assert_eq(worktree.agents[3].name, "aider")
	assert_true(worktree.merged)
	assert_eq(worktree.build_running, 0)
	assert_eq(worktree.build_waiting, WorktreeModel.NOT_WAITING)


func test_detached_worktree_with_changes_and_no_agents() -> void:
	var worktree := _alpha_worktree(3)
	assert_eq(worktree.branch, "")
	assert_true(worktree.agents.is_empty())
	assert_eq(worktree.uncommitted_changes, 5)


func test_status_null_with_status_problem_is_kept() -> void:
	var worktree := _alpha_worktree(4)
	assert_eq(worktree.path, "/home/dev/projects/alpha-worktrees/broken")
	assert_eq(worktree.uncommitted_changes, WorktreeModel.UNKNOWN_CHANGES)
	assert_false(worktree.merged)
	assert_eq(worktree.problem, "fatal: not a git repository")


func test_missing_folder_is_kept() -> void:
	var worktree := _alpha_worktree(5)
	assert_true(worktree.folder_missing)
	assert_eq(worktree.uncommitted_changes, WorktreeModel.UNKNOWN_CHANGES)
	assert_eq(worktree.problem, "")


func test_activity_and_sessions_never_reach_the_model() -> void:
	var agent := _alpha_worktree(0).agents[0]
	var fields: Array = agent.get_property_list().map(func(property: Dictionary) -> String: return property["name"])
	assert_false(fields.has("activity"))
	assert_false(fields.has("sessions"))


func test_wrongly_typed_fields_read_as_null() -> void:
	var project := _status("status_wrong_types.json")
	assert_eq(project.problem, "")
	assert_eq(project.worktrees.size(), 2)
	var first := project.worktrees[0]
	assert_eq(first.path, "")
	assert_eq(first.branch, "")
	assert_false(first.is_main)
	assert_false(first.folder_missing)
	assert_eq(first.problem, "")
	assert_true(first.agents.is_empty())
	assert_eq(first.uncommitted_changes, WorktreeModel.UNKNOWN_CHANGES)
	assert_false(first.merged)
	assert_eq(first.build_running, 0)
	assert_eq(first.build_waiting, WorktreeModel.NOT_WAITING)
	var second := project.worktrees[1]
	assert_eq(second.agents.size(), 1)
	assert_eq(second.agents[0].name, "")
	assert_eq(second.agents[0].state, AgentModel.State.UNKNOWN)
	assert_eq(second.uncommitted_changes, WorktreeModel.UNKNOWN_CHANGES)


func test_worktrees_null_is_an_empty_project() -> void:
	var project := _status("status_worktrees_null.json")
	assert_eq(project.problem, "")
	assert_true(project.worktrees.is_empty())


func test_status_not_json_is_unreadable() -> void:
	var project := _status("not_json.txt")
	assert_eq(project.problem, TaxilaneParser.UNREADABLE_OUTPUT)
	assert_true(project.worktrees.is_empty())


func test_status_without_a_worktrees_list_is_unreadable() -> void:
	var project := TaxilaneParser.parse_status('{"groups": [], "ungrouped": [], "failures": []}', ProjectModel.new())
	assert_eq(project.problem, TaxilaneParser.UNREADABLE_OUTPUT)
	assert_true(project.worktrees.is_empty())


func test_the_commit_and_what_is_left_to_push_are_read() -> void:
	assert_eq(_alpha_worktree(0).head, "0000000000000000000000000000000000000001")
	assert_eq(_alpha_worktree(0).commits_to_push, 0)
	assert_eq(_alpha_worktree(1).commits_to_push, WorktreeModel.NO_UPSTREAM)


func test_a_wrongly_typed_commit_or_upstream_is_read_as_missing() -> void:
	for upstream in ["\"gone\"", "{\"ahead\": null}", "{\"ahead\": \"2\"}", "{}"]:
		var text := "{\"worktrees\": [{\"path\": \"/a\", \"head\": 7, \"status\": {\"upstream\": %s}}]}" % upstream
		var worktree := TaxilaneParser.parse_status(text, ProjectModel.new()).worktrees[0]
		assert_eq(worktree.head, "", upstream)
		assert_eq(worktree.commits_to_push, WorktreeModel.NO_UPSTREAM, upstream)
