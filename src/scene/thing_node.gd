class_name ThingNode
extends Node2D

var sprite_name := ""
var sprite: IsoSprite
var at := Vector2.ZERO
var frame := 0
var mirrored := false
var text := ""
var placeholder := Color.WHITE
var lettering: Lettering
var key := ""
var lines: Array[String] = []
var depth := 0.0
var redraws := 0


func show_thing(next_name: String, next_sprite: IsoSprite, next_at: Vector2, next_frame: int, next_mirrored: bool, next_text: String) -> void:
	if next_name == sprite_name and next_at == at and next_frame == frame and next_mirrored == mirrored and next_text == text:
		return
	sprite_name = next_name
	sprite = next_sprite
	at = next_at
	frame = next_frame
	mirrored = next_mirrored
	text = next_text
	placeholder = placeholder_of(next_name)
	redraws += 1
	queue_redraw()


static func placeholder_of(name_of_sprite: String) -> Color:
	if name_of_sprite.begins_with("mechanic_waiting"):
		return Palette.ORANGE
	if name_of_sprite.begins_with("mechanic"):
		return Palette.BLUE
	if name_of_sprite.ends_with("shadow"):
		return Color(Palette.INK, 0.4)
	if name_of_sprite.begins_with("plane"):
		return Palette.WHITE
	return Palette.STEEL


func show_opacity(next: float) -> void:
	if modulate.a != next:
		modulate.a = next


func screen_rect() -> Rect2:
	return sprite.screen_rect(at)


func hit() -> Dictionary:
	var drawn := sprite
	var top_left := sprite.top_left(at)
	var drawn_frame := frame
	var drawn_mirrored := mirrored
	return {"rect": screen_rect(), "key": key, "opaque": func(point: Vector2) -> bool: return drawn.opaque_at(top_left, point, drawn_frame, drawn_mirrored)}


func drawn_rect() -> Rect2:
	return sprite.drawn_rect(at, mirrored)


func rests_under(point: Vector2) -> bool:
	return screen_rect().has_point(point) and sprite.opaque_in_any_frame_at(sprite.top_left(at), point, mirrored)


func _draw() -> void:
	sprite.draw(self, at, frame, placeholder, mirrored)
	if text != "" and lettering != null:
		lettering.write(self, sprite_name, text, sprite.top_left(at), sprite.frame_size.x, mirrored)
