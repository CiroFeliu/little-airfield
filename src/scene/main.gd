extends Node2D

const USAGE_EXIT := 2

var _airfield: Airfield
var _previous: AirfieldModel = null


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.INK)
	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.error != "":
		printerr(options.error)
		get_tree().quit(USAGE_EXIT)
		return
	_airfield = Airfield.new()
	add_child(_airfield)
	get_viewport().size_changed.connect(_fit)
	if options.demo:
		var feed := DemoFeed.new()
		feed.round_ready.connect(_on_round)
		add_child(feed)
	else:
		_start_live()
	if options.capture_path != "":
		_capture_later(options.capture_path, options.capture_after)


func _start_live() -> void:
	var feed := LiveFeed.new()
	feed.round_ready.connect(_on_round)
	add_child(feed)


func _on_round(model: AirfieldModel) -> void:
	_airfield.show_view(StandMapper.map(model, _previous))
	_previous = model
	_fit()


func _fit() -> void:
	var window := get_viewport().get_visible_rect().size
	var size := _airfield.airfield_size()
	var scale_factor := AirfieldLayout.scale_for(size, Vector2i(window))
	_airfield.scale = Vector2.ONE * scale_factor
	_airfield.position = ((window - Vector2(size * scale_factor)) / 2.0).floor().max(Vector2.ZERO)


func _capture_later(path: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(path)
	if error != OK:
		printerr("Could not write the capture to %s" % path)
	get_tree().quit(0 if error == OK else 1)
