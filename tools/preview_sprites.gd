extends SceneTree

const WORLD := Vector2i(400, 224)
const TILE := 16
const GRASS := 0
const GRASS_VARIANT := 1
const APRON := 2
const STAND := 3
const TAXIWAY := 4
const RUNWAY := 5
const CENTRELINE := 6
const EDGE := 7

var _world := Node2D.new()


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 2:
		printerr("usage: godot --path . --screen 1 -s tools/preview_sprites.gd -- <scale> <output.png>")
		quit(2)
		return
	var scale := int(arguments[0])
	root.add_child(_world)
	_world.scale = Vector2(scale, scale)
	_lay_ground()
	_place_buildings()
	_place_stands()
	_place_runway()
	_place_strips()
	_capture.call_deferred(scale, arguments[1])


func _capture(scale: int, output: String) -> void:
	for frame in 5:
		await process_frame
	var image := root.get_texture().get_image()
	var size := Vector2i(mini(WORLD.x * scale, image.get_width()), mini(WORLD.y * scale, image.get_height()))
	var cropped := image.get_region(Rect2i(Vector2i.ZERO, size))
	var error := cropped.save_png(output)
	quit(0 if error == OK else 1)


func _texture(file_name: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % file_name)))


func _sprite(file_name: String, frames: int, frame: int, position: Vector2i, flip_v: bool = false) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _texture(file_name)
	sprite.hframes = frames
	sprite.frame = frame
	sprite.centered = false
	sprite.flip_v = flip_v
	sprite.position = position
	_world.add_child(sprite)
	return sprite


func _tile(kind: int, column: int, row: int, flip_v: bool = false) -> void:
	_sprite("tiles", 8, kind, Vector2i(column * TILE, row * TILE), flip_v)


func _lay_ground() -> void:
	for row in WORLD.y / TILE:
		for column in WORLD.x / TILE:
			_tile(GRASS_VARIANT if (column * 7 + row * 3) % 5 == 0 else GRASS, column, row)
	for row in range(4, 7):
		for column in range(3, 16):
			_tile(APRON, column, row)
	for column in [4, 7]:
		_tile(STAND, column, 5)
		_tile(STAND, column, 6)
	for column in range(0, 25):
		_tile(TAXIWAY, column, 8)
	for column in range(0, 25):
		_tile(EDGE, column, 10)
		_tile(CENTRELINE if column % 2 == 0 else RUNWAY, column, 11)
		_tile(EDGE, column, 12, true)


func _place_buildings() -> void:
	_sprite("tower", 1, 0, Vector2i(8, 0))
	_sprite("hangar_open", 1, 0, Vector2i(48, 0))
	_sprite("hangar_closed", 1, 0, Vector2i(152, 0))


func _place_stands() -> void:
	_sprite("plane_south", 2, 0, Vector2i(72, 30))
	_sprite("plane_south", 2, 1, Vector2i(52, 70))
	_sprite("mechanic_working", 4, 1, Vector2i(66, 76))
	_sprite("mechanic_waiting", 2, 0, Vector2i(52, 96))
	_sprite("mechanic_resting", 2, 0, Vector2i(86, 96))
	_sprite("plane_south_open", 1, 0, Vector2i(100, 70))
	_sprite("cone", 1, 0, Vector2i(192, 80))


func _place_runway() -> void:
	_sprite("plane_east", 2, 0, Vector2i(8, 116))
	_sprite("plane_east", 2, 1, Vector2i(120, 164))
	_sprite("plane_shadow_east", 1, 0, Vector2i(272, 172))
	_sprite("plane_east", 2, 1, Vector2i(266, 158))


func _place_strips() -> void:
	var strips := [["mechanic_working", 4], ["mechanic_waiting", 2], ["mechanic_resting", 2]]
	var top := 4
	for entry in strips:
		for frame in entry[1]:
			_sprite(entry[0], entry[1], frame, Vector2i(262 + frame * 18, top))
		top += 34
