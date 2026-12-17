extends SceneTree

const Canvas := preload("res://tools/pixel_canvas.gd")
const OUTPUT := "res://art"

var _failed := false

const FRONT_BODY := [
	".....dddddd.....",
	".....eeeeee.....",
	".....444444.....",
	".....404404.....",
	".....444444.....",
	"......4444......",
	"....a9999998....",
	"....a9999998....",
	"....a9999998....",
	"....cccccccc....",
	"....a9999998....",
	"....eeeeeeee....",
	".....99..99.....",
	".....99..99.....",
	".....98..98.....",
	".....98..98.....",
	".....ff..ff.....",
	"....fff..fff....",
]

const BACK_BODY := [
	".....dddddd.....",
	".....dddddd.....",
	".....111111.....",
	".....111111.....",
	".....111111.....",
	"......4444......",
	"....99899899....",
	"....99899899....",
	"....99899899....",
	"....cccccccc....",
	"....99899899....",
	"....eeeeeeee....",
	".....99..99.....",
	".....99..99.....",
	".....98..98.....",
	".....98..98.....",
	".....ff..ff.....",
	"....fff..fff....",
]

const SEATED_UPPER := [
	".....dddddd.....",
	".....eeeeee.....",
	".....444444.....",
	".....404404.....",
	".....444444.....",
	"......4444......",
	"....a9999998....",
	"....a9999998....",
	"....a9999998....",
	"....a9999998....",
]

const SEATED_LOWER := [
	"...2222222222...",
	"...2288888822...",
	"...1299999921...",
	"...2299..9922...",
	"...1199..9911...",
	"...2288..8822...",
	"...2fff22fff2...",
	"...1fff11fff1...",
]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	_write("mechanic_working", _mechanic_working())
	_write("mechanic_waiting", _mechanic_waiting())
	_write("mechanic_resting", _mechanic_resting())
	_write("plane_south", [_plane_south(false, false), _plane_south(false, true)])
	_write("plane_south_open", [_plane_south(true, false)])
	_write("plane_east", [_plane_east(false), _plane_east(true)])
	_write("plane_shadow_east", [_plane_shadow_east()])
	_write("hangar_open", [_hangar(true)])
	_write("hangar_closed", [_hangar(false)])
	_write("tower", [_tower()])
	_write("cone", [_cone()])
	_write("tiles", _tiles())
	_write("shed", [_shed()])
	_write("tail", [_tail()])
	_write("toolbox", [_toolbox()])
	quit(1 if _failed else 0)


func _write(file_name: String, frames: Array) -> void:
	var path := ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT, file_name])
	var error := Canvas.strip(frames).save_png(path)
	if error != OK:
		push_error("could not write %s: %s" % [path, error_string(error)])
		_failed = true


func _mechanic_working() -> Array:
	var swings := [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, -1)]
	var hands := [Vector2i(12, 11), Vector2i(12, 11), Vector2i(12, 10), Vector2i(12, 11)]
	var frames := []
	for index in swings.size():
		var canvas := Canvas.new(16, 32)
		canvas.paste(BACK_BODY, 0, 12)
		canvas.line(3, 18, 3, 22, "9")
		canvas.put(3, 23, "4")
		var hand: Vector2i = hands[index]
		canvas.line(12, 18, hand.x, hand.y + 1, "9")
		canvas.put(hand.x, hand.y, "4")
		_wrench(canvas, hand, swings[index])
		canvas.outline()
		_feet_shadow(canvas)
		frames.append(canvas)
	return frames


func _wrench(canvas: RefCounted, hand: Vector2i, direction: Vector2i) -> void:
	var shaft_end := hand + direction * 3
	canvas.line(hand.x + direction.x, hand.y + direction.y, shaft_end.x, shaft_end.y, "c")
	var side := Vector2i(-direction.y, direction.x)
	var jaw := shaft_end + direction
	canvas.put(jaw.x + side.x, jaw.y + side.y, "c")
	canvas.put(jaw.x - side.x, jaw.y - side.y, "c")


func _mechanic_waiting() -> Array:
	var open := Canvas.new(16, 32)
	open.paste(FRONT_BODY, 0, 12)
	open.line(3, 17, 3, 13, "9")
	open.line(12, 17, 12, 13, "9")
	open.put(3, 12, "4")
	open.put(12, 12, "4")
	open.put(3, 11, "e")
	open.put(12, 11, "e")
	open.outline()
	_paddle(open, 3, 7)
	_paddle(open, 12, 7)
	_feet_shadow(open)

	var crossed := Canvas.new(16, 32)
	crossed.paste(FRONT_BODY, 0, 12)
	crossed.line(4, 17, 4, 13, "9")
	crossed.line(11, 17, 11, 13, "9")
	crossed.line(4, 12, 8, 9, "9")
	crossed.line(11, 12, 7, 9, "9")
	crossed.put(9, 8, "4")
	crossed.put(6, 8, "4")
	crossed.outline()
	_paddle(crossed, 4, 5)
	_paddle(crossed, 11, 5)
	_feet_shadow(crossed)
	return [open, crossed]


func _paddle(canvas: RefCounted, centre_x: int, centre_y: int) -> void:
	canvas.disc(centre_x, centre_y, 3, "0")
	canvas.disc(centre_x, centre_y, 2, "3")
	canvas.put(centre_x - 1, centre_y - 1, "4")


func _mechanic_resting() -> Array:
	var frames := []
	for breath in [0, 1]:
		var canvas := Canvas.new(16, 32)
		canvas.paste(SEATED_UPPER, 0, 14 + breath)
		canvas.line(4, 20 + breath, 4, 23, "9")
		canvas.line(11, 20 + breath, 12, 22, "9")
		canvas.paste(SEATED_LOWER, 0, 23)
		canvas.put(5, 24, "4")
		canvas.put(12, 22, "4")
		canvas.rect(12, 20, 2, 2, "c")
		canvas.put(13, 21, "d")
		canvas.outline()
		canvas.put(13 - breath, 18 - breath, "c")
		_feet_shadow(canvas)
		frames.append(canvas)
	return frames


func _feet_shadow(canvas: RefCounted) -> void:
	for x in range(3, 13):
		if canvas.at(x, 31) == Canvas.CLEAR:
			canvas.put(x, 31, "f")


func _plane_south(panels_open: bool, propeller_turning: bool) -> RefCounted:
	var canvas := Canvas.new(48, 32)
	canvas.mirrored_rect(15, 3, 9, 3, "c")
	canvas.mirrored_rect(16, 2, 8, 1, "d")
	canvas.mirrored_rect(22, 1, 2, 5, "c")
	canvas.mirrored_rect(21, 6, 3, 6, "c")
	canvas.mirrored_rect(20, 12, 4, 15, "c")
	canvas.mirrored_rect(1, 13, 23, 6, "c")
	canvas.mirrored_rect(1, 13, 23, 1, "d")
	canvas.mirrored_rect(2, 18, 22, 1, "d")
	canvas.rect(1, 14, 2, 4, "6")
	canvas.rect(45, 14, 2, 4, "2")
	canvas.mirrored_rect(10, 16, 4, 1, "9")
	canvas.rect(23, 0, 2, 6, "d")
	canvas.mirrored_rect(20, 19, 1, 4, "9")
	canvas.mirrored_rect(21, 19, 3, 2, "a")
	canvas.put(21, 19, "b")
	canvas.mirrored_rect(20, 23, 4, 4, "2")
	canvas.mirrored_rect(21, 27, 3, 1, "2")
	canvas.put(21, 23, "c")
	canvas.mirrored_rect(22, 28, 2, 1, "d")
	if panels_open:
		canvas.mirrored_rect(21, 23, 3, 4, "f")
		canvas.put(21, 24, "e")
		canvas.put(26, 24, "e")
		canvas.put(22, 25, "e")
		canvas.put(25, 25, "e")
		canvas.mirrored_rect(16, 23, 3, 4, "d")
		canvas.rect(8, 14, 3, 2, "f")
		canvas.rect(8, 11, 3, 2, "d")
	canvas.outline()
	if propeller_turning:
		for x in range(15, 33, 2):
			canvas.put(x, 30, "d")
		canvas.put(14, 29, "d")
		canvas.put(33, 29, "d")
	else:
		canvas.rect(17, 30, 14, 1, "f")
		canvas.put(17, 30, "4")
		canvas.put(30, 30, "4")
	canvas.mirrored_rect(23, 29, 1, 2, "d")
	return canvas


func _plane_east(propeller_turning: bool) -> RefCounted:
	var canvas := Canvas.new(48, 32)
	_plane_east_body(canvas)
	canvas.outline()
	if propeller_turning:
		for y in range(7, 25, 2):
			canvas.put(43, y, "d")
	else:
		canvas.rect(43, 8, 1, 16, "f")
		canvas.put(43, 8, "4")
		canvas.put(43, 23, "4")
	canvas.rect(41, 15, 2, 2, "d")
	return canvas


func _plane_east_body(canvas: RefCounted) -> void:
	canvas.rect(3, 9, 4, 14, "c")
	canvas.rect(2, 10, 1, 12, "d")
	canvas.rect(3, 14, 4, 4, "c")
	canvas.rect(7, 13, 6, 6, "c")
	canvas.rect(13, 12, 26, 8, "c")
	canvas.rect(13, 19, 26, 1, "d")
	canvas.rect(13, 18, 26, 1, "9")
	canvas.rect(1, 15, 8, 2, "d")
	canvas.rect(23, 1, 6, 30, "c")
	canvas.rect(23, 1, 1, 30, "d")
	canvas.rect(24, 1, 5, 2, "2")
	canvas.rect(24, 29, 5, 2, "6")
	canvas.rect(25, 9, 1, 4, "9")
	canvas.rect(25, 19, 1, 4, "9")
	canvas.rect(29, 12, 3, 6, "a")
	canvas.put(29, 13, "b")
	canvas.rect(32, 12, 7, 8, "2")
	canvas.rect(39, 13, 2, 6, "2")
	canvas.rect(32, 13, 2, 1, "c")


func _plane_shadow_east() -> RefCounted:
	var body := Canvas.new(48, 32)
	_plane_east_body(body)
	body.rect(41, 15, 2, 2, "d")
	return body.silhouette("f")


func _hangar(doors_open: bool) -> RefCounted:
	var canvas := Canvas.new(96, 64)
	canvas.rect(1, 1, 94, 18, "8")
	for x in range(3, 94, 4):
		canvas.rect(x, 2, 1, 16, "f")
	canvas.rect(1, 1, 94, 1, "9")
	canvas.rect(1, 18, 94, 1, "f")
	canvas.rect(1, 19, 94, 44, "d")
	canvas.rect(1, 19, 1, 44, "c")
	canvas.rect(94, 19, 1, 44, "e")
	canvas.rect(1, 19, 94, 1, "e")
	canvas.rect(9, 25, 78, 1, "e")
	canvas.put(11, 22, "4")
	canvas.put(84, 22, "4")
	if doors_open:
		canvas.rect(10, 26, 76, 37, "0")
		canvas.rect(10, 52, 76, 11, "f")
		canvas.rect(10, 26, 76, 1, "f")
	else:
		canvas.rect(10, 26, 76, 37, "e")
		for x in range(10, 86, 19):
			canvas.rect(x, 26, 1, 37, "f")
			canvas.rect(x + 4, 31, 11, 3, "a")
			canvas.rect(x + 4, 31, 11, 1, "b")
		canvas.rect(10, 26, 76, 1, "f")
		canvas.rect(47, 26, 2, 37, "f")
	canvas.outline()
	return canvas


func _tower() -> RefCounted:
	var canvas := Canvas.new(32, 64)
	canvas.rect(16, 2, 1, 1, "2")
	canvas.rect(16, 3, 1, 10, "e")
	canvas.rect(5, 13, 22, 3, "8")
	canvas.rect(5, 13, 22, 1, "9")
	canvas.rect(4, 16, 24, 2, "f")
	canvas.rect(5, 18, 22, 9, "a")
	for x in range(5, 27, 5):
		canvas.rect(x, 18, 1, 9, "f")
	canvas.rect(7, 19, 2, 1, "b")
	canvas.rect(17, 19, 2, 1, "b")
	canvas.rect(4, 27, 24, 2, "e")
	canvas.rect(10, 29, 12, 34, "d")
	canvas.rect(10, 29, 1, 34, "c")
	canvas.rect(21, 29, 1, 34, "e")
	for y in [34, 42, 50]:
		canvas.rect(15, y, 2, 3, "f")
	canvas.rect(14, 56, 4, 7, "e")
	canvas.put(16, 59, "4")
	canvas.outline()
	return canvas


func _cone() -> RefCounted:
	var canvas := Canvas.new(16, 16)
	canvas.rect(2, 12, 12, 2, "1")
	canvas.rect(2, 12, 12, 1, "2")
	for y in range(2, 12):
		var half := (y - 2) / 2 + 1
		var colour := "c" if y in [5, 6, 9, 10] else "2"
		canvas.rect(8 - half, y, half * 2, 1, colour)
	canvas.put(7, 3, "c")
	canvas.outline()
	return canvas


func _shed() -> RefCounted:
	var canvas := Canvas.new(32, 32)
	canvas.rect(1, 1, 30, 10, "8")
	for x in range(3, 30, 4):
		canvas.rect(x, 2, 1, 8, "f")
	canvas.rect(1, 1, 30, 1, "9")
	canvas.rect(1, 10, 30, 1, "f")
	canvas.rect(1, 11, 30, 20, "d")
	canvas.rect(1, 11, 1, 20, "c")
	canvas.rect(30, 11, 1, 20, "e")
	canvas.rect(1, 11, 30, 1, "e")
	canvas.rect(9, 16, 14, 15, "e")
	canvas.rect(9, 16, 14, 1, "f")
	canvas.rect(15, 16, 2, 15, "f")
	canvas.rect(11, 19, 3, 2, "a")
	canvas.rect(18, 19, 3, 2, "a")
	canvas.rect(11, 19, 3, 1, "b")
	canvas.rect(18, 19, 3, 1, "b")
	canvas.put(4, 14, "4")
	canvas.outline()
	return canvas


func _tail() -> RefCounted:
	var canvas := Canvas.new(16, 16)
	canvas.rect(2, 11, 12, 2, "d")
	canvas.rect(2, 11, 12, 1, "c")
	canvas.rect(7, 2, 2, 13, "c")
	canvas.rect(8, 2, 1, 13, "d")
	canvas.rect(7, 2, 2, 2, "2")
	canvas.rect(6, 13, 4, 2, "c")
	canvas.rect(6, 14, 4, 1, "d")
	canvas.outline("f")
	return canvas


func _toolbox() -> RefCounted:
	var canvas := Canvas.new(16, 16)
	canvas.rect(2, 3, 12, 3, "1")
	canvas.rect(2, 3, 12, 1, "2")
	canvas.rect(2, 8, 12, 6, "2")
	canvas.rect(2, 8, 12, 1, "c")
	canvas.rect(2, 13, 12, 1, "1")
	canvas.rect(3, 6, 10, 2, "f")
	canvas.rect(5, 5, 1, 3, "d")
	canvas.put(4, 5, "d")
	canvas.put(6, 5, "d")
	canvas.rect(9, 4, 1, 4, "e")
	canvas.rect(10, 4, 2, 1, "4")
	canvas.rect(6, 10, 4, 1, "1")
	canvas.outline()
	return canvas


func _tiles() -> Array:
	var grass := _grass(1)
	var grass_variant := _grass(2)
	var apron := _apron()
	var stand: RefCounted = apron.copy()
	stand.rect(7, 0, 2, 16, "4")
	var taxiway := _surface("e", "f", 3)
	taxiway.rect(0, 7, 16, 2, "4")
	var runway := _surface("f", "e", 4)
	var centreline: RefCounted = runway.copy()
	centreline.rect(2, 7, 10, 2, "c")
	var edge: RefCounted = runway.copy()
	edge.rect(0, 1, 16, 2, "c")
	return [grass, grass_variant, apron, stand, taxiway, runway, centreline, edge]


func _grass(seed: int) -> RefCounted:
	var canvas := Canvas.new(16, 16)
	canvas.rect(0, 0, 16, 16, "6")
	for y in 16:
		for x in 16:
			var roll := _noise(x, y, seed)
			if roll % 53 == 0:
				canvas.put(x, y, "5")
			elif roll % 47 == 0 and y > 0:
				canvas.put(x, y, "7")
				canvas.put(x, y - 1, "7")
	if seed == 2:
		canvas.put(4, 5, "4")
		canvas.put(11, 11, "c")
		canvas.put(12, 3, "4")
	return canvas


func _apron() -> RefCounted:
	var canvas := _surface("d", "e", 5)
	canvas.rect(0, 0, 16, 1, "e")
	canvas.rect(0, 0, 1, 16, "e")
	return canvas


func _surface(base: String, speck: String, seed: int) -> RefCounted:
	var canvas := Canvas.new(16, 16)
	canvas.rect(0, 0, 16, 16, base)
	for y in 16:
		for x in 16:
			if _noise(x, y, seed) % 61 == 0:
				canvas.put(x, y, speck)
	return canvas


func _noise(x: int, y: int, seed: int) -> int:
	var value := x * 374761393 + y * 668265263 + seed * 982451653
	value = (value ^ (value >> 13)) * 1274126177
	return absi(value ^ (value >> 16))
