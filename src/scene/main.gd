extends Node2D

const USAGE_EXIT := 2
const OPEN_TIMEOUT_MSEC := 90000
const FPS_FOCUSED := 15
const FPS_IN_BACKGROUND := 6

var _airfield: Airfield
var _controls: AirfieldControls
var _previous := PreviousReadings.new()
var _opener: WorktreeOpener


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.INK)
	Engine.max_fps = FPS_FOCUSED
	get_window().focus_entered.connect(_on_focus.bind(true))
	get_window().focus_exited.connect(_on_focus.bind(false))
	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.error != "":
		printerr(options.error)
		get_tree().quit(USAGE_EXIT)
		return
	_fit_window_to_screen()
	_airfield = Airfield.new()
	add_child(_airfield)
	_controls = AirfieldControls.new(_airfield)
	_controls.focused = get_window().has_focus()
	add_child(_controls)
	get_viewport().size_changed.connect(_fit)
	if options.demo:
		var feed := DemoFeed.new()
		feed.round_ready.connect(_on_round)
		add_child(feed)
	else:
		_start_live()
	if options.capture_path != "" and DisplayServer.get_name() == "headless":
		printerr("Could not capture: nothing is drawn without a window")
		get_tree().quit(USAGE_EXIT)
		return
	if options.capture_path != "":
		_capture_later(options.capture_path, options.capture_after)


func _start_live() -> void:
	_airfield.ambience = AirfieldAmbience.new(int(Time.get_unix_time_from_system()))
	var feed := LiveFeed.new()
	feed.round_ready.connect(_on_round)
	add_child(feed)
	var opener_runner := ProcessRunner.new()
	opener_runner.timeout_msec = OPEN_TIMEOUT_MSEC
	_opener = WorktreeOpener.new(opener_runner, TaxilaneLocator.find, _on_open_failed)
	_airfield.worktree_clicked.connect(_opener.open)


func _on_open_failed(reason: String) -> void:
	printerr("Could not open the worktree: %s" % reason)
	_airfield.show_notice("Could not open the worktree: %s" % reason)


func _exit_tree() -> void:
	if _opener != null:
		_opener.stop()


func _on_round(model: AirfieldModel) -> void:
	_airfield.show_view(StandMapper.map(model, _previous.before(model)))
	_fit()


func _fit() -> void:
	_controls.place(get_viewport().get_visible_rect().size, DisplayServer.screen_get_scale())


func _on_focus(focused: bool) -> void:
	Engine.max_fps = FPS_FOCUSED if focused else FPS_IN_BACKGROUND
	if _controls != null:
		_controls.focused = focused


func _fit_window_to_screen() -> void:
	var screen_scale := DisplayServer.screen_get_scale()
	if screen_scale <= 1.0 or DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.size = (Vector2(window.size) * screen_scale).min(Vector2(screen.size))
	window.position = screen.position + (screen.size - window.size) / 2


func _capture_later(path: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("Could not capture: nothing is drawn without a window")
		get_tree().quit(1)
		return
	var error := image.save_png(path)
	if error != OK:
		printerr("Could not write the capture to %s" % path)
	get_tree().quit(0 if error == OK else 1)
