class_name LiveFeed
extends Node

signal round_ready(model: AirfieldModel)

var _poller: FeedPoller


func _ready() -> void:
	_poller = FeedPoller.new(ProcessRunner.new(), TaxilaneLocator.find, round_ready.emit)
	_poller.start()


func _exit_tree() -> void:
	if _poller != null:
		_poller.stop()
