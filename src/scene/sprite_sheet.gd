class_name SpriteSheet
extends RefCounted

var texture: Texture2D
var frame_size: Vector2i
var frames: int


static func load_strip(file_name: String, frame_size: Vector2i, frames: int) -> SpriteSheet:
	var sheet := SpriteSheet.new()
	var path := "res://art/%s.png" % file_name
	sheet.texture = load(path) if ResourceLoader.exists(path) else null
	sheet.frame_size = frame_size
	sheet.frames = frames
	return sheet


func draw_facing_west(canvas: CanvasItem, at: Vector2, frame: int, placeholder: Color) -> void:
	canvas.draw_set_transform(at + Vector2(frame_size.x, 0), 0.0, Vector2(-1, 1))
	draw(canvas, Vector2.ZERO, frame, placeholder)
	canvas.draw_set_transform(Vector2.ZERO)


func draw(canvas: CanvasItem, at: Vector2, frame: int, placeholder: Color) -> void:
	var rect := Rect2(at, frame_size)
	if texture == null:
		canvas.draw_rect(rect, placeholder)
		canvas.draw_rect(rect, Palette.INK, false, 1.0)
		return
	var region := Rect2(Vector2((frame % frames) * frame_size.x, 0), frame_size)
	canvas.draw_texture_rect_region(texture, rect, region)
