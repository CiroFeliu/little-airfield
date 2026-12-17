class_name Lettering
extends RefCounted

const FONT_PATH := "res://art/iso/font.png"
const FONT_TABLE := "res://art/iso/font.json"
const PLATES := "res://art/iso/plates.json"
const SEPARATORS := " -_./"
const CUT := "…"
const PLAIN := {
	"A": "ÀÁÂÃÄÅĀĂĄ", "AE": "Æ", "C": "ÇĆČĊ", "D": "ĎĐÐ", "E": "ÈÉÊËĒĖĘĚ", "G": "ĞĢĠ", "I": "ÌÍÎÏĪĮİ", "K": "Ķ",
	"L": "ŁĽĻĹ", "N": "ÑŃŇŅ", "O": "ÒÓÔÕÖØŌŐ", "OE": "Œ", "R": "ŘŔ", "S": "ŚŠŞȘ", "SS": "ßẞ", "T": "ŤŢȚ",
	"U": "ÙÚÛÜŪŮŰŲ", "Y": "ÝŸ", "Z": "ŹŻŽ", "'": "‘’´", "\"": "“”„«»", "-": "‐‑–—−", ".": "·•", " ": "\t\u00a0",
	"": "\u0300\u0301\u0302\u0303\u0308\u030a\u030c\u0327",
}

static var _plain_of := _by_character()

var texture: Texture2D
var height := 7
var spacing := 1
var fallback := "?"
var glyphs := {}
var plates := {}


static func load_default() -> Lettering:
	var lettering := Lettering.new()
	lettering.texture = load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null
	var table: Dictionary = _read(FONT_TABLE)
	lettering.height = table.get("height", 7)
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


static func _by_character() -> Dictionary:
	var plain_of := {}
	for plain_text: String in PLAIN:
		for character: String in PLAIN[plain_text]:
			plain_of[character] = plain_text
	return plain_of


static func plain(text: String) -> String:
	var written := ""
	for character in text.to_upper():
		written += _plain_of.get(character, character)
	return written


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
	var fitted := plain(text)
	var kept := _count_in(fitted, length)
	if kept == fitted.length():
		return fitted
	var cut := _without_separators_at_end(fitted.left(kept))
	if SEPARATORS.contains(fitted[kept]):
		return cut
	var whole := _without_separators_at_end(fitted.left(_last_separator(fitted.left(kept)) + 1))
	return whole if not whole.is_empty() and measure(whole) * 3 >= length * 2 else cut


func wrap(text: String, room: int, most: int) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in plain(text).split("\n", false):
		var rest := paragraph.strip_edges()
		while not rest.is_empty():
			var kept := maxi(1, _count_in(rest, room))
			if kept < rest.length() and rest[kept] != " ":
				var separator := _last_separator(rest.left(kept))
				kept = separator + 1 if separator > 0 else kept
			lines.append(rest.left(kept).strip_edges())
			rest = rest.substr(kept).strip_edges()
			if lines.size() > most:
				return _cut_to(lines, room, most)
	return lines


func _cut_to(lines: Array[String], room: int, most: int) -> Array[String]:
	var kept: Array[String] = lines.slice(0, most)
	var last: String = kept[-1]
	kept[-1] = _without_separators_at_end(last.left(_count_in(last, room - measure(CUT) - spacing))) + CUT
	return kept


func _count_in(text: String, length: float) -> int:
	var width := -spacing
	for index in text.length():
		width += int(glyphs[glyph_of(text[index])]["width"]) + spacing
		if width > length:
			return index
	return text.length()


static func _last_separator(text: String) -> int:
	for index in range(text.length() - 1, -1, -1):
		if SEPARATORS.contains(text[index]):
			return index
	return -1


static func _without_separators_at_end(text: String) -> String:
	var end := text.length()
	while end > 0 and SEPARATORS.contains(text[end - 1]):
		end -= 1
	return text.left(end)


static func mirror(plate: Dictionary, frame_width: int) -> Dictionary:
	var mirrored := plate.duplicate()
	mirrored["centre"] = [frame_width - plate["centre"][0], plate["centre"][1]]
	mirrored["right"] = [plate["right"][0], -plate["right"][1]]
	mirrored["down"] = [-plate["down"][0], plate["down"][1]]
	return mirrored


func surface(fitted: String, plate: Dictionary, frame_top_left: Vector2) -> Transform2D:
	var width := maxi(measure(fitted), 1)
	var right := _vector(plate["right"])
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
