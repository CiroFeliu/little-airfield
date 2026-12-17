class_name LiveFeed
extends Node

signal round_ready(model: AirfieldModel)

var _poller: FeedPoller


func _ready() -> void:
	_poller = FeedPoller.new(ProcessRunner.new(), TaxilaneLocator.find, round_ready.emit)
	_poller.set_window(_window_state())
	_poller.start()


func _process(_delta: float) -> void:
	if _poller != null:
		_poller.set_window(_window_state())


func _window_state() -> ReadingPlan.WindowState:
	var window := get_window()
	if window.mode == Window.MODE_MINIMIZED:
		return ReadingPlan.WindowState.MINIMISED
	return ReadingPlan.WindowState.FRONT if window.has_focus() else ReadingPlan.WindowState.BACKGROUND


func _exit_tree() -> void:
	if _poller != null:
		_poller.stop()
