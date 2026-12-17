class_name PaintedGround
extends Node2D

const MARGIN := 64

var paints := 0

var _painter: Callable
var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _display := Sprite2D.new()
var _painted_plan := 0
var _painted_area := Rect2i()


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
	_display.centered = false
	_display.z_index = -1
	_display.texture = _viewport.get_texture()
	add_child(_display)


func refresh(plan: int, seen: Rect2) -> void:
	if not seen.is_finite() or seen.size.x <= 0.0 or seen.size.y <= 0.0:
		return
	var needed := Rect2i(Vector2i(seen.position.floor()), Vector2i.ZERO).expand(Vector2i(seen.end.ceil()))
	if plan == _painted_plan and paints > 0 and _painted_area.encloses(needed):
		return
	_painted_plan = plan
	_painted_area = needed.grow(MARGIN)
	_viewport.size = _painted_area.size
	_canvas.position = -Vector2(_painted_area.position)
	_display.position = Vector2(_painted_area.position)
	_canvas.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	paints += 1
