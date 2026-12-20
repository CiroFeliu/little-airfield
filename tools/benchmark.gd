extends SceneTree

const FPS := 15
const LARGE_PROJECTS := 30
const BUSY_PROJECTS := 10
const BUSY_WORKTREES := 5
const QUIET_WITH_TWO := 10
const USAGE := "Usage: godot --path . -s res://tools/benchmark.gd -- [--airfield demo|large|empty] [--ambience on|off] [--seconds N] [--warmup N]"

var _airfield: Airfield
var _previous: AirfieldModel = null
var _kind := "demo"
var _seconds := 6.0
var _ambient := true
var _warmup := 2.0
var _clock := 0.0
var _measuring := false
var _frames := 0
var _render_cpu_total := 0.0
var _render_gpu_total := 0.0
var _cpu_start := 0.0
var _wall_start := 0


func _initialize() -> void:
	if not _parse(OS.get_cmdline_user_args()):
		printerr(USAGE)
		quit(2)
		return
	Engine.max_fps = FPS
	RenderingServer.set_default_clear_color(Palette.INK)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if _kind == "empty":
		return
	_airfield = Airfield.new()
	if not _ambient:
		_airfield.ambience = null
	root.add_child(_airfield)
	root.size_changed.connect(_fit)
	if _kind == "demo":
		var feed := DemoFeed.new()
		feed.round_ready.connect(_on_round)
		root.add_child(feed)
	else:
		_on_round(large_airfield())


func _parse(arguments: PackedStringArray) -> bool:
	var index := 0
	while index < arguments.size():
		if index + 1 >= arguments.size():
			return false
		var value := arguments[index + 1]
		match arguments[index]:
			"--airfield":
				if value not in ["demo", "large", "empty"]:
					return false
				_kind = value
			"--ambience":
				if value not in ["on", "off"]:
					return false
				_ambient = value == "on"
			"--seconds":
				_seconds = value.to_float()
			"--warmup":
				_warmup = value.to_float()
			_:
				return false
		index += 2
	return _seconds > 0.0


func _process(delta: float) -> bool:
	_clock += delta
	if not _measuring and _clock >= _warmup:
		_measuring = true
		_cpu_start = _cpu_seconds()
		_wall_start = Time.get_ticks_usec()
		return false
	if not _measuring:
		return false
	_frames += 1
	_render_cpu_total += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
	_render_gpu_total += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	if _clock >= _warmup + _seconds:
		_report()
		return true
	return false


func _report() -> void:
	var wall := (Time.get_ticks_usec() - _wall_start) / 1000000.0
	var cpu_seconds := _cpu_seconds() - _cpu_start
	var frames := maxi(_frames, 1)
	print("airfield=%s ambience=%s window=%s fps=%.1f cpu=%.1f%% cpu_ms_per_frame=%.2f render_cpu_ms=%.2f render_gpu_ms=%.2f footprint_mb=%d" % [
		_kind, "on" if _ambient else "off", root.size, _frames / wall, cpu_seconds / wall * 100.0, cpu_seconds * 1000.0 / frames,
		_render_cpu_total / frames, _render_gpu_total / frames, _footprint_mb(),
	])


func _cpu_seconds() -> float:
	var output: Array = []
	OS.execute("ps", ["-o", "time=", "-p", str(OS.get_process_id())], output)
	var seconds := 0.0
	for part in str(output[0]).strip_edges().split(":"):
		seconds = seconds * 60.0 + part.to_float()
	return seconds


func _footprint_mb() -> int:
	var output: Array = []
	OS.execute("vmmap", ["-summary", str(OS.get_process_id())], output)
	for line in str(output[0]).split("\n"):
		if line.begins_with("Physical footprint:"):
			var amount := line.get_slice(":", 1).strip_edges()
			var number := amount.to_float()
			if amount.ends_with("G"):
				return roundi(number * 1024.0)
			if amount.ends_with("K"):
				return roundi(number / 1024.0)
			return roundi(number)
	return -1


func _on_round(model: AirfieldModel) -> void:
	_airfield.show_view(StandMapper.map(model, _previous))
	_previous = model
	_fit()


func _fit() -> void:
	var window := Vector2(root.size)
	var size := _airfield.airfield_size()
	var scale_factor := AirfieldLayout.scale_for(size, root.size, DisplayServer.screen_get_scale())
	_airfield.scale = Vector2.ONE * scale_factor
	_airfield.position = ((window - Vector2(size * scale_factor)) / 2.0).floor().max(Vector2.ZERO)


static func large_airfield() -> AirfieldModel:
	var model := AirfieldModel.new()
	var waiting := 0
	for index in LARGE_PROJECTS:
		var project := ProjectModel.new()
		project.name = "project-%02d" % (index + 1)
		project.repository = "/bench/%s" % project.name
		var count := BUSY_WORKTREES if index < BUSY_PROJECTS else (2 if index < BUSY_PROJECTS + QUIET_WITH_TWO else 1)
		for number in count:
			var worktree := WorktreeModel.new()
			worktree.is_main = number == 0
			worktree.branch = "main" if worktree.is_main else "feature/task-%02d-%d" % [index + 1, number]
			worktree.path = project.repository if worktree.is_main else "%s-worktrees/task-%d" % [project.repository, number]
			worktree.uncommitted_changes = 0
			if index < BUSY_PROJECTS:
				_make_busy(worktree, number, index)
				if number == 2 and index in [1, 2]:
					worktree.build_waiting = waiting
					waiting += 1
				if number == 1 and index == 0:
					worktree.build_running = 1
			elif number == 1:
				worktree.uncommitted_changes = 3
			project.worktrees.append(worktree)
		model.projects.append(project)
	return model


static func _make_busy(worktree: WorktreeModel, number: int, project_index: int) -> void:
	match number:
		0:
			if project_index % 3 == 0:
				worktree.agents.append(_agent(AgentModel.State.WORKING))
		1:
			worktree.agents.append(_agent(AgentModel.State.WORKING))
			worktree.agents.append(_agent(AgentModel.State.WORKING))
		2:
			worktree.agents.append(_agent(AgentModel.State.BLOCKED))
		3:
			worktree.agents.append(_agent(AgentModel.State.IDLE))
		4:
			worktree.uncommitted_changes = 5


static func _agent(state: AgentModel.State) -> AgentModel:
	var agent := AgentModel.new()
	agent.name = "agent"
	agent.state = state
	return agent
