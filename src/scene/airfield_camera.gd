class_name AirfieldCamera
extends RefCounted

enum Mode { FIT, FREE }

const MAX_FREE_SCALE := 8

var mode := Mode.FIT
var scale := 1.0
var position := Vector2.ZERO

var _airfield := Vector2.ZERO
var _window := Vector2.ZERO
var _screen_scale := 1.0
var _centre := Vector2.ZERO


func place(airfield_size: Vector2i, window: Vector2, screen_scale: float = 1.0) -> void:
	_airfield = Vector2(airfield_size)
	_window = window
	_screen_scale = screen_scale
	if mode == Mode.FIT:
		_fit()
		return
	scale = clampf(scale, smallest_free(), largest())
	position = (_window / 2.0 - _centre * scale).round()
	_clamp()


func shift(local_delta: Vector2) -> void:
	if mode == Mode.FREE:
		_centre += local_delta


func fit_scale() -> float:
	return AirfieldLayout.scale_for(Vector2i(_airfield), Vector2i(_window), _screen_scale)


func smallest_free() -> float:
	return floorf(fit_scale()) + 1.0


func largest() -> float:
	return maxf(smallest_free(), MAX_FREE_SCALE * maxi(1, roundi(_screen_scale)))


func zoom_at(point: Vector2, steps: int) -> void:
	if steps == 0:
		return
	var next := scale + steps
	if mode == Mode.FIT:
		if steps < 0:
			return
		next = smallest_free() + steps - 1
	if next < smallest_free():
		back_to_fit()
		return
	next = minf(next, largest())
	if mode == Mode.FREE and next == scale:
		return
	var local := (point - position) / scale
	mode = Mode.FREE
	scale = next
	position = (point - local * scale).round()
	_clamp()


func zoom_at_centre(steps: int) -> void:
	zoom_at(_window / 2.0, steps)


func pan(delta: Vector2) -> void:
	if mode != Mode.FREE:
		return
	position = (position + delta).round()
	_clamp()


func back_to_fit() -> void:
	mode = Mode.FIT
	_fit()


func _fit() -> void:
	scale = fit_scale()
	position = ((_window - _airfield * scale) / 2.0).floor().max(Vector2.ZERO)
	_centre = (_window / 2.0 - position) / scale


func _clamp() -> void:
	var drawn := _airfield * scale
	for axis in 2:
		if drawn[axis] > _window[axis]:
			position[axis] = clampf(position[axis], _window[axis] - drawn[axis], 0.0)
		else:
			position[axis] = floorf((_window[axis] - drawn[axis]) / 2.0)
	_centre = (_window / 2.0 - position) / scale
