class_name Lettering
extends RefCounted

const FONT_PATH := "res://art/iso/font.png"
const FONT_TABLE := "res://art/iso/font.json"
const PLATES := "res://art/iso/plates.json"
const TRIMMED := "-_./ "

var texture: Texture2D
var height := 7
var spacing := 1
var narrowest := 1.0
var fallback := "?"
var glyphs := {}
var plates := {}


static func load_default() -> Lettering:
	var lettering := Lettering.new()
	lettering.texture = load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null
	var table: Dictionary = _read(FONT_TABLE)
	lettering.height = table.get("height", 7)
	lettering.spacing = table.get("spacing", 1)
	lettering.narrowest = table.get("narrowest", 1.0)
	lettering.fallback = table.get("fallback", "?")
	lettering.glyphs = table.get("glyphs", {})
	lettering.plates = _read(PLATES)
	return lettering


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func short_branch(branch: String) -> String:
	var slash := branch.find("/")
	return branch.substr(slash + 1) if slash >= 0 else branch


func has_plate(sprite_name: String) -> bool:
	return plates.has(sprite_name) and texture != null


func glyph_of(character: String) -> String:
	return character if glyphs.has(character) else fallback


func measure(text: String) -> int:
	if text.is_empty():
		return 0
	var width := 0
	for character in text:
		width += int(glyphs[glyph_of(character)]["width"]) + spacing
	return width - spacing


func fit(text: String, length: float) -> String:
	var fitted := text.to_upper()
	while not fitted.is_empty() and measure(fitted) * narrowest > length:
		fitted = fitted.left(fitted.length() - 1)
		while not fitted.is_empty() and TRIMMED.contains(fitted.right(1)):
			fitted = fitted.left(fitted.length() - 1)
	return fitted


static func mirror(plate: Dictionary, frame_width: int) -> Dictionary:
	var mirrored := plate.duplicate()
	mirrored["centre"] = [frame_width - plate["centre"][0], plate["centre"][1]]
	mirrored["right"] = [plate["right"][0], -plate["right"][1]]
	mirrored["down"] = [-plate["down"][0], plate["down"][1]]
	return mirrored


func surface(fitted: String, plate: Dictionary, frame_top_left: Vector2) -> Transform2D:
	var width := maxi(measure(fitted), 1)
	var right := _vector(plate["right"]) * minf(1.0, float(plate["length"]) / width)
	var down := _vector(plate["down"])
	var start := _vector(plate["centre"]) - right * width / 2.0 - down * height / 2.0
	return Transform2D(right, down, frame_top_left + start)


func write(canvas: CanvasItem, sprite_name: String, text: String, frame_top_left: Vector2, frame_width: int, mirrored: bool) -> void:
	if not has_plate(sprite_name) or text.is_empty():
		return
	var plate: Dictionary = plates[sprite_name]
	if mirrored:
		plate = mirror(plate, frame_width)
	var ink := Color(plate["ink"])
	var fitted := fit(text, plate["length"])
	write_on(canvas, fitted, surface(fitted, plate, frame_top_left), ink)


func write_on(canvas: CanvasItem, text: String, on: Transform2D, ink: Color) -> void:
	canvas.draw_set_transform_matrix(on)
	var cursor := 0.0
	for character in text:
		var entry: Dictionary = glyphs[glyph_of(character)]
		var region := Rect2(float(entry["x"]), 0.0, float(entry["width"]), float(height))
		canvas.draw_texture_rect_region(texture, Rect2(Vector2(cursor, 0.0), region.size), region, ink)
		cursor += region.size.x + spacing
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _vector(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])
