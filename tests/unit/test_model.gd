extends Suite


func test_agent_state_reads_known_values() -> void:
	assert_eq(AgentModel.state_from("working"), AgentModel.State.WORKING)
	assert_eq(AgentModel.state_from("blocked"), AgentModel.State.BLOCKED)
	assert_eq(AgentModel.state_from("done"), AgentModel.State.DONE)
	assert_eq(AgentModel.state_from("idle"), AgentModel.State.IDLE)


func test_agent_state_reads_null_and_unknown_as_unknown() -> void:
	assert_eq(AgentModel.state_from(null), AgentModel.State.UNKNOWN)
	assert_eq(AgentModel.state_from("thinking"), AgentModel.State.UNKNOWN)


func test_worktree_defaults_mean_nothing_known() -> void:
	var worktree := WorktreeModel.new()
	assert_eq(worktree.uncommitted_changes, WorktreeModel.UNKNOWN_CHANGES)
	assert_eq(worktree.build_waiting, WorktreeModel.NOT_WAITING)
	assert_eq(worktree.build_running, 0)
	assert_true(worktree.agents.is_empty())


func test_airfield_starts_without_projects_or_problem() -> void:
	var airfield := AirfieldModel.new()
	assert_eq(airfield.problem, "")
	assert_true(airfield.projects.is_empty())
	var project := ProjectModel.new()
	project.worktrees.append(WorktreeModel.new())
	airfield.projects.append(project)
	assert_eq(airfield.projects[0].worktrees.size(), 1)
