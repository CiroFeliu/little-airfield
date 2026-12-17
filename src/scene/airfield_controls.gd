class_name AirfieldControls
extends Node

const DRAG_THRESHOLD := 4.0
const PINCH_STEP := 1.25
const ARROW_SHARE := 0.25
const ARROWS := {KEY_LEFT: Vector2.RIGHT, KEY_RIGHT: Vector2.LEFT, KEY_UP: Vector2.DOWN, KEY_DOWN: Vector2.UP}

var camera := AirfieldCamera.new()
var focused := true:
	set(value):
		focused = value
		if not value:
			_release()

var _airfield: Airfield
var _window := Vector2.ZERO
var _screen_scale := 1.0
var _pressed := false
var _pressed_at := Vector2.ZERO
var _dragging := false
var _pinch := 1.0
var _origin := Vector2.ZERO
var _placed := false


func _init(airfield: Airfield) -> void:
	_airfield = airfield


func place(window: Vector2, screen_scale: float = 1.0) -> void:
	_window = window
	_screen_scale = screen_scale
	var origin := _airfield.ground_origin()
	if _placed:
		camera.shift(origin - _origin)
	_origin = origin
	_placed = true
	camera.place(_airfield.airfield_size(), window, screen_scale)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if _handle(event):
		get_viewport().set_input_as_handled()


func _handle(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return _on_button(event)
	if event is InputEventMouseMotion:
		return _on_motion(event)
	if event is InputEventMagnifyGesture:
		return _on_pinch(event)
	if event is InputEventPanGesture:
		return _on_scroll(event)
	if event is InputEventKey:
		return _on_key(event)
	return false


func _on_button(button: InputEventMouseButton) -> bool:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if not button.pressed or not focused:
				return false
			_zoom_at(button.position, 1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			return true
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_pressed = true
				_pressed_at = button.position
				_dragging = false
				return false
			var was_drag := _dragging
			var was_pressed := _pressed
			_release()
			if was_drag or not was_pressed:
				return true
			return _airfield.open_at(button.position)
	return false


func _on_motion(motion: InputEventMouseMotion) -> bool:
	_airfield.hover_at(motion.position)
	if _pressed and motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		_release()
	if not _pressed:
		return false
	if not _dragging and motion.position.distance_to(_pressed_at) >= DRAG_THRESHOLD:
		_dragging = true
		_pan(motion.position - _pressed_at)
		return true
	if _dragging:
		_pan(motion.relative)
		return true
	return false


func _on_pinch(pinch: InputEventMagnifyGesture) -> bool:
	if not focused:
		return false
	_pinch *= pinch.factor
	if _pinch >= PINCH_STEP:
		_pinch = 1.0
		_zoom_at(pinch.position, 1)
	elif _pinch <= 1.0 / PINCH_STEP:
		_pinch = 1.0
		_zoom_at(pinch.position, -1)
	return true


func _on_scroll(scroll: InputEventPanGesture) -> bool:
	if not focused or camera.mode != AirfieldCamera.Mode.FREE:
		return false
	_pan(-scroll.delta * maxf(_screen_scale, 1.0))
	return true


func _on_key(key: InputEventKey) -> bool:
	if not key.pressed:
		return false
	if key.is_command_or_control_pressed():
		match key.keycode:
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				camera.zoom_at_centre(1)
			KEY_MINUS, KEY_KP_SUBTRACT:
				camera.zoom_at_centre(-1)
			KEY_0 when key.shift_pressed:
				camera.zoom_at_centre(1)
			KEY_0, KEY_KP_0:
				camera.back_to_fit()
			_:
				return false
		_apply()
		return true
	if ARROWS.has(key.keycode) and camera.mode == AirfieldCamera.Mode.FREE:
		_pan(ARROWS[key.keycode] * _window * ARROW_SHARE)
		return true
	return false


func _release() -> void:
	_pressed = false
	_dragging = false


func _zoom_at(point: Vector2, steps: int) -> void:
	camera.zoom_at(point, steps)
	_apply()


func _pan(delta: Vector2) -> void:
	camera.pan(delta)
	_apply()


func _apply() -> void:
	_airfield.scale = Vector2.ONE * camera.scale
	_airfield.position = camera.position
