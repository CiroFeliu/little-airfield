class_name PaintedGround
extends Node2D

var paints := 0

var _painter: Callable
var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _display := Sprite2D.new()
var _painted_for: Array = []


func _init(painter: Callable) -> void:
	_painter = painter
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_viewport.snap_2d_transforms_to_pixel = ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false)
	_viewport.snap_2d_vertices_to_pixel = ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false)
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_canvas.draw.connect(func() -> void: _painter.call(_canvas))
	_viewport.add_child(_canvas)
	add_child(_viewport)
	_display.top_level = true
	_display.centered = false
	_display.z_index = -1
	_display.texture = _viewport.get_texture()
	add_child(_display)


func refresh(plan: int, placed: Transform2D, window: Vector2i) -> void:
	var wanted := [plan, placed, window]
	if wanted == _painted_for or window.x <= 0 or window.y <= 0:
		return
	_painted_for = wanted
	_viewport.size = window
	_canvas.transform = placed
	_canvas.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	paints += 1
