extends Suite

const ART := "res://art"
const SHEETS := {
	"mechanic_working.png": [Vector2i(16, 32), 4],
	"mechanic_waiting.png": [Vector2i(16, 32), 2],
	"mechanic_resting.png": [Vector2i(16, 32), 2],
	"plane_south.png": [Vector2i(48, 32), 2],
	"plane_south_open.png": [Vector2i(48, 32), 1],
	"plane_east.png": [Vector2i(48, 32), 2],
	"plane_shadow_east.png": [Vector2i(48, 32), 1],
	"hangar_open.png": [Vector2i(96, 64), 1],
	"hangar_closed.png": [Vector2i(96, 64), 1],
	"tower.png": [Vector2i(32, 64), 1],
	"cone.png": [Vector2i(16, 16), 1],
	"tiles.png": [Vector2i(16, 16), 8],
	"shed.png": [Vector2i(32, 32), 1],
	"tail.png": [Vector2i(16, 16), 1],
	"toolbox.png": [Vector2i(16, 16), 1],
}
const SWEETIE_16 := [
	"1a1c2c", "5d275d", "b13e53", "ef7d57", "ffcd75", "a7f070", "38b764", "257179",
	"29366f", "3b5dc9", "41a6f6", "73eff7", "f4f4f4", "94b0c2", "566c86", "333c57",
]
const PADDLE_ORANGE := "ef7d57"


func test_every_sheet_has_its_frame_size_and_count() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			fail("%s is missing" % file_name)
			continue
		var frame: Vector2i = SHEETS[file_name][0]
		var count: int = SHEETS[file_name][1]
		assert_eq(image.get_size(), Vector2i(frame.x * count, frame.y), file_name)


func test_every_frame_draws_something() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			continue
		var frame: Vector2i = SHEETS[file_name][0]
		for index in SHEETS[file_name][1]:
			var region := image.get_region(Rect2i(Vector2i(index * frame.x, 0), frame))
			assert_false(region.is_invisible(), "%s frame %d is empty" % [file_name, index])


func test_animated_frames_differ() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		var frame: Vector2i = SHEETS[file_name][0]
		var count: int = SHEETS[file_name][1]
		if image == null or count < 2:
			continue
		var first := image.get_region(Rect2i(Vector2i.ZERO, frame)).get_data()
		for index in range(1, count):
			var other := image.get_region(Rect2i(Vector2i(index * frame.x, 0), frame)).get_data()
			assert_true(other != first, "%s frame %d repeats frame 0" % [file_name, index])


func test_only_sweetie_16_and_transparency_are_used() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			continue
		var strays := _colours(image).filter(func(hex: String) -> bool: return hex not in SWEETIE_16)
		assert_true(strays.is_empty(), "%s uses %s" % [file_name, strays])


func test_paddle_orange_appears_only_on_the_waiting_mechanic() -> void:
	for file_name in SHEETS:
		var image := _load(file_name)
		if image == null:
			continue
		var has_orange := PADDLE_ORANGE in _colours(image)
		assert_eq(has_orange, file_name == "mechanic_waiting.png", file_name)


func test_no_image_outside_the_table() -> void:
	for file_name in DirAccess.get_files_at(ART):
		if file_name.ends_with(".png") and file_name != "icon.png":
			assert_true(SHEETS.has(file_name), "%s is not in design.md's table" % file_name)


func test_credits_cover_every_image() -> void:
	var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	assert_false(credits.is_empty(), "CREDITS.md is missing")
	for file_name in DirAccess.get_files_at(ART):
		if file_name.ends_with(".png"):
			assert_true(credits.contains("art/%s" % file_name), "CREDITS.md does not cover %s" % file_name)


func _load(file_name: String) -> Image:
	var path := ProjectSettings.globalize_path("%s/%s" % [ART, file_name])
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	return image


func _colours(image: Image) -> Array:
	var found := {}
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a >= 1.0:
				found[colour.to_html(false)] = true
			elif colour.a > 0.0:
				found["partly transparent"] = true
	return found.keys()
