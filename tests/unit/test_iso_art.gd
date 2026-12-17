extends Suite

const ART := "res://art/iso"
const SHEETS := {
	"tiles.png": [Vector2i(32, 16), 12],
	"plane_sw.png": [Vector2i(88, 72), 2],
	"plane_sw_open.png": [Vector2i(88, 72), 1],
	"plane_ne.png": [Vector2i(88, 72), 2],
	"plane_sw_shadow.png": [Vector2i(88, 72), 1],
	"plane_ne_shadow.png": [Vector2i(88, 72), 1],
	"mechanic_working.png": [Vector2i(48, 48), 4],
	"mechanic_waiting.png": [Vector2i(48, 48), 2],
	"mechanic_resting.png": [Vector2i(48, 48), 2],
	"hangar_open.png": [Vector2i(160, 136), 1],
	"hangar_closed.png": [Vector2i(160, 136), 1],
	"shed.png": [Vector2i(64, 64), 1],
	"tower.png": [Vector2i(64, 112), 1],
	"tail.png": [Vector2i(40, 32), 1],
	"cone.png": [Vector2i(16, 20), 1],
	"toolbox.png": [Vector2i(24, 24), 1],
	"tree.png": [Vector2i(40, 56), 1],
	"bush.png": [Vector2i(32, 24), 1],
	"drums.png": [Vector2i(40, 32), 1],
	"corner.png": [Vector2i(48, 48), 1],
	"cat.png": [Vector2i(20, 16), 1],
	"pump.png": [Vector2i(24, 36), 1],
	"windsock.png": [Vector2i(56, 56), 4],
}
const COLOUR_LIMIT := 64
const SHADOW := "2a20406e"
const PADDLE_ORANGES := ["e2520fff", "ff7a12ff", "ffa32eff"]


func test_every_sheet_has_its_frame_size_and_count() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			fail("%s is missing" % file_name)
			continue
		var frame: Vector2i = SHEETS[file_name][0]
		assert_eq(image.get_size(), Vector2i(frame.x * SHEETS[file_name][1], frame.y), file_name)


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
			assert_true(SHEETS.has(file_name), "%s is not in the table" % file_name)
			assert_true(credits.contains("`%s`" % file_name.get_basename()), "CREDITS.md does not cover %s" % file_name)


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
