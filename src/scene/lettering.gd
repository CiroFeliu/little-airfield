class_name Lettering
extends RefCounted

const FONT_PATH := "res://art/iso/font.png"
const FONT_TABLE := "res://art/iso/font.json"
const PLATES := "res://art/iso/plates.json"
const TRIMMED := "-_./ "

var texture: Texture2D
var height := 5
var spacing := 1
var fallback := "?"
var glyphs := {}
var plates := {}


static func load_default() -> Lettering:
	var lettering := Lettering.new()
	lettering.texture = load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null
	var table: Dictionary = _read(FONT_TABLE)
	lettering.height = table.get("height", 5)
	lettering.spacing = table.get("spacing", 1)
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


func fit(text: String, length: int) -> String:
	var fitted := text.to_upper()
	while not fitted.is_empty() and measure(fitted) > length:
		fitted = fitted.left(fitted.length() - 1)
		while not fitted.is_empty() and TRIMMED.contains(fitted.right(1)):
			fitted = fitted.left(fitted.length() - 1)
	return fitted


static func mirror(plate: Dictionary, frame_width: int) -> Dictionary:
	var length := int(plate["length"])
	var slope := int(plate["slope"])
	var mirrored := plate.duplicate()
	mirrored["x"] = frame_width - int(plate["x"]) - length
	mirrored["y"] = int(plate["y"]) + length / 2 * slope
	mirrored["slope"] = -slope
	return mirrored


func place(text: String, plate: Dictionary) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var fitted := fit(text, int(plate["length"]))
	var cursor := (int(plate["length"]) - measure(fitted)) / 2
	for character in fitted:
		var glyph := glyph_of(character)
		var width := int(glyphs[glyph]["width"])
		var drop := (cursor + width / 2) / 2 * int(plate["slope"])
		placed.append({"glyph": glyph, "x": int(plate["x"]) + cursor, "y": int(plate["y"]) + drop})
		cursor += width + spacing
	return placed


func write(canvas: CanvasItem, sprite_name: String, text: String, frame_top_left: Vector2, frame_width: int, mirrored: bool) -> void:
	if not has_plate(sprite_name) or text.is_empty():
		return
	var plate: Dictionary = plates[sprite_name]
	if mirrored:
		plate = mirror(plate, frame_width)
	var ink := Color(plate["ink"])
	for letter in place(text, plate):
		var entry: Dictionary = glyphs[letter["glyph"]]
		var region := Rect2(float(entry["x"]), 0.0, float(entry["width"]), float(height))
		canvas.draw_texture_rect_region(texture, Rect2(frame_top_left + Vector2(letter["x"], letter["y"]), region.size), region, ink)
