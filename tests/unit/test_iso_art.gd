extends Suite

const ART := "res://art/iso"
const SHEETS := {
	"tiles.png": [Vector2i(32, 16), 15],
	"plane_sw.png": [Vector2i(88, 76), 2],
	"plane_sw_open.png": [Vector2i(88, 76), 1],
	"plane_ne.png": [Vector2i(88, 76), 2],
	"plane_sw_shadow.png": [Vector2i(88, 76), 1],
	"plane_ne_shadow.png": [Vector2i(88, 76), 1],
	"mechanic_working.png": [Vector2i(48, 48), 4],
	"mechanic_waiting.png": [Vector2i(48, 48), 2],
	"mechanic_resting.png": [Vector2i(48, 48), 2],
	"mechanic_working_walk_sw.png": [Vector2i(48, 48), 4],
	"mechanic_working_walk_ne.png": [Vector2i(48, 48), 4],
	"mechanic_waiting_walk_sw.png": [Vector2i(48, 48), 4],
	"mechanic_waiting_walk_ne.png": [Vector2i(48, 48), 4],
	"mechanic_resting_walk_sw.png": [Vector2i(48, 48), 4],
	"mechanic_resting_walk_ne.png": [Vector2i(48, 48), 4],
	"hangar_open.png": [Vector2i(160, 136), 1],
	"hangar_closed.png": [Vector2i(160, 136), 1],
	"shed.png": [Vector2i(80, 64), 1],
	"tower.png": [Vector2i(96, 150), 1],
	"tail.png": [Vector2i(40, 32), 1],
	"cone.png": [Vector2i(16, 20), 1],
	"toolbox.png": [Vector2i(24, 24), 1],
	"tree.png": [Vector2i(40, 56), 1],
	"bush.png": [Vector2i(32, 24), 1],
	"drums.png": [Vector2i(40, 32), 1],
	"corner.png": [Vector2i(48, 48), 1],
	"cat.png": [Vector2i(20, 16), 1],
	"cat_walking.png": [Vector2i(24, 16), 4],
	"cloud_shadow.png": [Vector2i(224, 112), 1],
	"beacon.png": [Vector2i(16, 16), 2],
	"pump.png": [Vector2i(24, 36), 1],
	"windsock.png": [Vector2i(56, 56), 4],
}
const COLOUR_LIMIT := 64
const SHADOW := "2a20406e"
const PLATES := ["hangar_closed", "hangar_open", "plane_ne", "plane_sw", "plane_sw_open", "shed"]
const INK_CONTRAST := 4.5
const PADDLE_ORANGES := ["e2520fff", "ff7a12ff", "ffa32eff"]


func test_every_sheet_has_its_frame_size_and_count() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			fail("%s is missing" % file_name)
			continue
		var frame: Vector2i = SHEETS[file_name][0]
		assert_eq(image.get_size(), Vector2i(frame.x * SHEETS[file_name][1], frame.y), file_name)


func test_the_app_icon_is_a_rounded_square_used_by_the_app_and_its_export() -> void:
	var path := "res://art/icon.png"
	var icon := Image.load_from_file(ProjectSettings.globalize_path(path))
	assert_eq(icon.get_size(), Vector2i(1024, 1024))
	assert_eq(icon.get_pixel(0, 0).a, 0.0, "the corner is clear")
	assert_eq(icon.get_pixel(512, 512).a, 1.0, "the middle is filled")
	assert_eq(ProjectSettings.get_setting("application/config/icon"), path)
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	assert_eq(presets.get_value("preset.0.options", "application/icon"), path)


func test_every_frame_draws_something_and_none_repeats() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			continue
		var frame: Vector2i = SHEETS[file_name][0]
		var seen := []
		for index in SHEETS[file_name][1]:
			var region := image.get_region(Rect2i(Vector2i(index * frame.x, 0), frame))
			assert_false(region.is_invisible(), "%s frame %d is empty" % [file_name, index])
			assert_false(region.get_data() in seen, "%s frame %d repeats another" % [file_name, index])
			seen.append(region.get_data())


func test_the_whole_set_shares_one_limited_palette() -> void:
	var found := {}
	for file_name in SHEETS:
		for colour in _colours(_load(file_name)):
			found[colour] = true
			if not colour.ends_with("ff"):
				assert_eq(colour, SHADOW, "%s has another partly transparent colour" % file_name)
	found.erase(SHADOW)
	assert_true(found.size() <= COLOUR_LIMIT, "%d colours" % found.size())


func test_the_planes_shadow_is_not_cut_by_its_frame() -> void:
	for file_name in ["plane_sw_shadow.png", "plane_ne_shadow.png"]:
		var image := _load(file_name)
		var inner := Rect2i(Vector2i.ZERO, image.get_size()).grow(-1)
		assert_true(inner.encloses(image.get_used_rect()), file_name)


func test_paddle_orange_appears_only_on_the_waiting_mechanic() -> void:
	for file_name in SHEETS:
		var colours := _colours(_load(file_name))
		var has_orange := PADDLE_ORANGES.any(func(hex: String) -> bool: return hex in colours)
		assert_eq(has_orange, file_name == "mechanic_waiting.png", file_name)


func test_every_tile_fills_exactly_its_diamond() -> void:
	var image := _load("tiles.png")
	if image == null:
		return
	for index in SHEETS["tiles.png"][1]:
		for y in 16:
			for x in 32:
				var inside := absf(x - 15.5) / 16.0 + absf(y - 7.5) / 8.0 < 1.0
				var painted := image.get_pixel(index * 32 + x, y).a > 0.0
				if inside != painted:
					fail("tile %d at %d,%d" % [index, x, y])
					return


func test_every_image_is_listed_and_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	for file_name in DirAccess.get_files_at(ART):
		if file_name.ends_with(".png"):
			assert_true(SHEETS.has(file_name) or file_name == "font.png", "%s is not in the table" % file_name)
			assert_true(credits.contains("`%s`" % file_name.get_basename()), "CREDITS.md does not cover %s" % file_name)


func test_the_font_table_matches_its_image() -> void:
	var font := _table("font")
	var image := _load("font.png")
	var end := 0
	for letter in font["glyphs"]:
		var glyph: Dictionary = font["glyphs"][letter]
		assert_eq(int(glyph["x"]), end, "'%s' starts at the wrong column" % letter)
		end = int(glyph["x"] + glyph["width"] + font["spacing"])
	assert_eq(image.get_size(), Vector2i(end, int(font["height"])))
	assert_eq(_colours(image), ["fff6daff"])


func test_the_font_has_every_letter_of_a_name_and_none_repeats() -> void:
	var font := _table("font")
	var image := _load("font.png")
	var seen := {}
	for code in range(32, 127):
		var letter := String.chr(code).to_upper()
		assert_true(font["glyphs"].has(letter), "'%s' is missing" % letter)
	for letter in font["glyphs"]:
		var glyph: Dictionary = font["glyphs"][letter]
		var cell := image.get_region(Rect2i(int(glyph["x"]), 0, int(glyph["width"]), int(font["height"])))
		assert_eq(cell.is_invisible(), letter == " ", "'%s'" % letter)
		var key := "%s %s" % [cell.get_size(), cell.get_data().hex_encode()]
		assert_false(seen.has(key), "'%s' looks like '%s'" % [letter, seen.get(key)])
		seen[key] = letter


func test_every_plate_is_blank_under_its_text_and_contrasts_with_its_ink() -> void:
	var plates := _table("plates")
	var names := plates.keys()
	names.sort()
	assert_eq(names, PLATES)
	var height := int(_table("font")["height"])
	for plate_name in plates:
		var plate: Dictionary = plates[plate_name]
		var file_name := "%s.png" % plate_name
		var image := _load(file_name)
		var ink := Color(plate["ink"] as String)
		var frame: Vector2i = SHEETS[file_name][0]
		var centre := Vector2(plate["centre"][0], plate["centre"][1])
		var right := Vector2(plate["right"][0], plate["right"][1])
		var down := Vector2(plate["down"][0], plate["down"][1])
		assert_true(right.x > 0.0 and down.y > 0.0, "%s reads backwards or upside down" % plate_name)
		for index in SHEETS[file_name][1]:
			for column in int(plate["length"]):
				for row in height:
					var across: float = column + 0.5 - plate["length"] / 2.0
					var at := Vector2i((centre + right * across + down * (row + 0.5 - height / 2.0)).floor())
					var inside := Rect2i(Vector2i.ZERO, frame).has_point(at)
					var under := image.get_pixel(at.x + index * frame.x, at.y) if inside else Color.TRANSPARENT
					if under.a < 1.0 or _contrast(under, ink) < INK_CONTRAST:
						fail("%s frame %d has no clear plate at %s" % [file_name, index, at])


func _contrast(one: Color, other: Color) -> float:
	var lights := [one.srgb_to_linear().get_luminance(), other.srgb_to_linear().get_luminance()]
	return (lights.max() + 0.05) / (lights.min() + 0.05)


func _table(table_name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [ART, table_name]))


func _load(file_name: String) -> Image:
	var path := ProjectSettings.globalize_path("%s/%s" % [ART, file_name])
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	return image


func _colours(image: Image) -> Array:
	var found := {}
	if image == null:
		return []
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a > 0.0:
				found[colour.to_html(true)] = true
	return found.keys()
