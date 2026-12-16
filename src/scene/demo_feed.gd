class_name DemoFeed
extends Node

signal round_ready(model: AirfieldModel)

var _timeline := DemoTimeline.load_default()
var _index := 0
var _left := 0.0


func _ready() -> void:
	_emit_current()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_index += 1
		_emit_current()


func _emit_current() -> void:
	_left = _timeline.seconds_at(_index)
	round_ready.emit(_timeline.model_at(_index))
