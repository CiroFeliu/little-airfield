class_name IsoSprite
extends RefCounted

const TABLE := {
	"tiles": [Vector2i(32, 16), 15, Vector2i(16, 16)],
	"plane_sw": [Vector2i(88, 76), 2, Vector2i(48, 48)],
	"plane_sw_open": [Vector2i(88, 76), 1, Vector2i(48, 48)],
	"plane_ne": [Vector2i(88, 76), 2, Vector2i(48, 48)],
	"plane_sw_shadow": [Vector2i(88, 76), 1, Vector2i(48, 48)],
	"plane_ne_shadow": [Vector2i(88, 76), 1, Vector2i(48, 48)],
	"mechanic_working": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_waiting": [Vector2i(48, 48), 2, Vector2i(16, 16)],
	"mechanic_resting": [Vector2i(48, 48), 2, Vector2i(16, 16)],
	"mechanic_working_walk_sw": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_working_walk_ne": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_waiting_walk_sw": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_waiting_walk_ne": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_resting_walk_sw": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"mechanic_resting_walk_ne": [Vector2i(48, 48), 4, Vector2i(16, 16)],
	"hangar_open": [Vector2i(160, 136), 1, Vector2i(96, 64)],
	"hangar_closed": [Vector2i(160, 136), 1, Vector2i(96, 64)],
	"shed": [Vector2i(80, 64), 1, Vector2i(32, 32)],
	"tower": [Vector2i(96, 150), 1, Vector2i(48, 48)],
	"tail": [Vector2i(40, 32), 1, Vector2i(8, 8)],
	"cone": [Vector2i(16, 20), 1, Vector2i(8, 8)],
	"toolbox": [Vector2i(24, 24), 1, Vector2i(8, 8)],
	"tree": [Vector2i(40, 56), 1, Vector2i(16, 16)],
	"bush": [Vector2i(32, 24), 1, Vector2i(16, 8)],
	"drums": [Vector2i(40, 32), 1, Vector2i(16, 16)],
	"corner": [Vector2i(48, 48), 1, Vector2i(16, 16)],
	"cat": [Vector2i(20, 16), 1, Vector2i(8, 8)],
	"cat_walking": [Vector2i(24, 16), 4, Vector2i(8, 8)],
	"cloud_shadow": [Vector2i(224, 112), 1, Vector2i(16, 16)],
	"beacon": [Vector2i(16, 16), 2, Vector2i(8, 8)],
	"pump": [Vector2i(24, 36), 1, Vector2i(8, 8)],
	"windsock": [Vector2i(56, 56), 4, Vector2i(8, 8)],
}

var texture: Texture2D
var frame_size: Vector2i
var frames: int
var footprint: Vector2i


static func named(sprite_name: String) -> IsoSprite:
	var entry: Array = TABLE[sprite_name]
	var sprite := IsoSprite.new()
	var path := "res://art/iso/%s.png" % sprite_name
	sprite.texture = load(path) if ResourceLoader.exists(path) else null
	sprite.frame_size = entry[0]
	sprite.frames = entry[1]
	sprite.footprint = entry[2]
	return sprite


var _image: Image
var _drawn := Rect2i()


func opaque_at(top_left_at: Vector2, point: Vector2, frame: int, mirrored: bool) -> bool:
	if texture == null:
		return true
	if _image == null:
		_image = texture.get_image()
	var local := (point - top_left_at).floor()
	if mirrored:
		local.x = frame_size.x - 1 - local.x
	if local.x < 0 or local.y < 0 or local.x >= frame_size.x or local.y >= frame_size.y:
		return false
	return _image.get_pixel(int(local.x) + (frame % frames) * frame_size.x, int(local.y)).a > 0.5


func opaque_in_any_frame_at(top_left_at: Vector2, point: Vector2, mirrored: bool) -> bool:
	for frame in frames:
		if opaque_at(top_left_at, point, frame, mirrored):
			return true
	return false


func top_left(ground: Vector2) -> Vector2:
	return ground + Iso.anchor_offset(frame_size, footprint)


func screen_rect(ground: Vector2) -> Rect2:
	return Rect2(top_left(ground), frame_size)


func drawn_rect(ground: Vector2, mirrored: bool) -> Rect2:
	if texture == null:
		return screen_rect(ground)
	if not _drawn.has_area():
		_drawn = _used_by_any_frame()
	var left := frame_size.x - _drawn.end.x if mirrored else _drawn.position.x
	return Rect2(top_left(ground) + Vector2(left, _drawn.position.y), _drawn.size)


func _used_by_any_frame() -> Rect2i:
	var image := texture.get_image()
	var used := image.get_region(Rect2i(Vector2i.ZERO, frame_size)).get_used_rect()
	for frame in range(1, frames):
		used = used.merge(image.get_region(Rect2i(Vector2i(frame * frame_size.x, 0), frame_size)).get_used_rect())
	return used


func draw(canvas: CanvasItem, ground: Vector2, frame: int, placeholder: Color, mirrored: bool = false) -> void:
	if texture == null:
		_draw_box(canvas, ground, placeholder)
		return
	var top_left := ground + Iso.anchor_offset(frame_size, footprint)
	var region := Rect2(Vector2((frame % frames) * frame_size.x, 0), frame_size)
	if mirrored:
		canvas.draw_set_transform(Vector2(ground.x * 2.0, 0.0), 0.0, Vector2(-1, 1))
	canvas.draw_texture_rect_region(texture, Rect2(top_left, frame_size), region)
	if mirrored:
		canvas.draw_set_transform(Vector2.ZERO)


func _draw_box(canvas: CanvasItem, ground: Vector2, color: Color) -> void:
	var half := Vector2(footprint) / 2.0
	var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var base: Array[Vector2] = []
	for corner in corners:
		base.append(ground + Iso.project(corner))
	var height := maxf(2.0, frame_size.y - (footprint.x + footprint.y) / 2.0)
	var lift := Vector2(0, -height)
	canvas.draw_colored_polygon(PackedVector2Array([base[3], base[2], base[2] + lift, base[3] + lift]), color.darkened(0.25))
	canvas.draw_colored_polygon(PackedVector2Array([base[1], base[2], base[2] + lift, base[1] + lift]), color.darkened(0.45))
	canvas.draw_colored_polygon(PackedVector2Array([base[0] + lift, base[1] + lift, base[2] + lift, base[3] + lift]), color)
	canvas.draw_polyline(PackedVector2Array([base[0] + lift, base[1] + lift, base[2] + lift, base[3] + lift, base[0] + lift]), Palette.INK, 1.0)
