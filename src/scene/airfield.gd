class_name Airfield
extends Node2D

signal worktree_clicked(path: String)

const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look
const TILE := AirfieldLayout.TILE
const TAXI_SPEED := 60.0
const TAKE_OFF_SECONDS := 5.0
const TAKE_OFF_CLIMB := 90.0
const LABEL_SIZE := 8
const TAIL_SLOTS: Array[int] = [60, 43, 27]
const TOOLBOX_PILE_WIDTH := 2
const NOTICE_SECONDS := 6.0
const MECHANIC_FOOT := Vector2(8, 28)
const MAIN_PLANE_OUT := 44
const SCENERY_CHANCE := 9
const VIEW_MARGIN := 2
const GROUND_BLEED := 48
const SCENERY_BLEED := 14
const Tiles := {
	"grass": 0, "grass_variant": 1, "apron": 2, "stand": 3, "taxiway": 4, "taxiway_line": 5,
	"runway": 6, "runway_centreline": 7, "grass_flowers": 8, "grass_tall": 9, "apron_cracked": 10, "apron_worn": 11,
	"runway_edge_north": 12, "runway_edge_south": 13, "runway_skid": 14,
}

var view := AirfieldView.new()
var layout := AirfieldLayout.build(view)
var elapsed := 0.0

var _sprites := {}
var _lettering := Lettering.load_default()
var _plane_positions := {}
var _headings := {}
var _take_offs := {}
var _pending_labels: Array[Dictionary] = []
var _label_layer := LabelLayer.new()
var _hits: Array[Dictionary] = []
var _things: Array[Dictionary] = []
var _infos: Array[Dictionary] = []
var _hovered := Vector2(-1, -1)
var _offset := Vector2.ZERO
var _fitting := false
var _ground := Node2D.new()
var _markings := GroundMarkings.new()
var _notice := ""
var _notice_left := 0.0


func _ready() -> void:
	_ground.z_index = -1
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	add_child(_label_layer)
	for sprite_name in IsoSprite.TABLE:
		_sprites[sprite_name] = IsoSprite.named(sprite_name)


func show_view(next: AirfieldView) -> void:
	view = next
	layout = AirfieldLayout.build(view)
	_offset = Vector2.ZERO
	_offset = _content_rect().position
	_markings.update(layout)
	_ground.queue_redraw()
	_forget_gone(view)
	for stand in view.all_stands():
		if stand.plane == PlaneState.TAKING_OFF and not _take_offs.has(stand.key):
			_take_offs[stand.key] = 0.0
	queue_redraw()


func _forget_gone(next: AirfieldView) -> void:
	var present := {}
	for stand in next.all_stands():
		present[stand.key] = true
		if stand.plane != PlaneState.TAKING_OFF:
			_take_offs.erase(stand.key)
	for state in [_plane_positions, _headings, _take_offs]:
		for key in state.keys():
			if not present.has(key):
				state.erase(key)


func show_notice(text: String) -> void:
	_notice = text
	_notice_left = NOTICE_SECONDS
	queue_redraw()


func airfield_size() -> Vector2i:
	return Vector2i(_content_rect().size.ceil())


func _content_rect() -> Rect2:
	_things = []
	_fitting = true
	_collect_all()
	_fitting = false
	var bounds := Rect2(_screen(Vector2(layout.runway.end)), Vector2.ZERO)
	for thing in _things:
		if thing.get("scenery", false):
			continue
		var sprite: IsoSprite = _sprites.get(thing["sprite"], IsoSprite.named(thing["sprite"]))
		var rect := sprite.screen_rect(_screen(thing["ground"]))
		bounds = bounds.merge(rect)
	return bounds.grow_individual(TILE, VIEW_MARGIN, TILE, VIEW_MARGIN)


static func pick(hits: Array[Dictionary], point: Vector2) -> String:
	for index in range(hits.size() - 1, -1, -1):
		var hit: Dictionary = hits[index]
		if not hit["rect"].has_point(point):
			continue
		if hit.has("opaque") and not hit["opaque"].call(point):
			continue
		return hit["key"]
	return ""


static func heading_of(step: Vector2) -> String:
	if absf(step.x) >= absf(step.y):
		return "east" if step.x > 0.0 else "west"
	return "south" if step.y > 0.0 else "north"


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_hovered = to_local(motion.position)
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var key := pick(_hits, to_local(click.position))
	if key != "":
		worktree_clicked.emit(key)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	elapsed += delta
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice = ""
	for key in _take_offs.keys():
		_take_offs[key] += delta
	for stand in view.all_stands():
		var target := _plane_target(stand)
		if not _plane_positions.has(stand.key):
			_plane_positions[stand.key] = target
		var current: Vector2 = _plane_positions[stand.key]
		var next := current.move_toward(target, TAXI_SPEED * delta)
		if not next.is_equal_approx(current):
			_headings[stand.key] = heading_of(next - current)
		else:
			_headings[stand.key] = _resting_heading(stand)
		_plane_positions[stand.key] = next
	queue_redraw()


func _resting_heading(stand: AirfieldView.StandView) -> String:
	match stand.plane:
		PlaneState.HOLDING:
			return "east"
		PlaneState.ON_RUNWAY:
			return "west"
	return "south"


func _plane_target(stand: AirfieldView.StandView) -> Vector2:
	match stand.plane:
		PlaneState.ON_RUNWAY:
			return Vector2(layout.runway_slots[view.runway.find(stand)])
		PlaneState.HOLDING:
			return Vector2(layout.holding[stand.holding_position])
	return _stand_top_left(stand)


func _stand_top_left(stand: AirfieldView.StandView) -> Vector2:
	var top_left := Vector2(layout.planes.get(stand.key, Vector2i.ZERO))
	if stand.is_main and stand.plane != PlaneState.PANELS_OPEN:
		top_left.y += MAIN_PLANE_OUT
	return top_left


func _screen(ground: Vector2) -> Vector2:
	return (Iso.origin(layout.size) + Iso.project(ground) - _offset).round()


func _draw() -> void:
	_pending_labels = []
	_hits = []
	_infos = []
	_things = []
	_collect_all()
	_things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["depth"] < b["depth"])
	for thing in _things:
		if thing["shadow"]:
			_draw_thing(thing)
	for thing in _things:
		if not thing["shadow"]:
			_draw_thing(thing)
	_label_hovered()
	if _notice != "":
		_label(_notice, Vector2(8, 12), Palette.SAND, airfield_size().x - 16)
	_label_layer.show_labels(_pending_labels, global_position, scale.x)


func _collect_all() -> void:
	_collect_buildings()
	_collect_scenery()
	for stand in view.all_stands():
		_collect_plane(stand)
		_collect_mechanics(stand)


func _label_hovered() -> void:
	for index in range(_infos.size() - 1, -1, -1):
		var info: Dictionary = _infos[index]
		var rect: Rect2 = info["rect"]
		if not rect.has_point(_hovered):
			continue
		var at := Vector2(rect.position.x, rect.position.y - 2)
		for line in info["lines"]:
			_label(line, at, Palette.WHITE, maxf(rect.size.x, 120.0))
			at.y += LABEL_SIZE + 3
		return


func _add(sprite_name: String, ground: Vector2, frame: int = 0, mirrored: bool = false, key: String = "", lift: float = 0.0, shadow: bool = false, lines: Array[String] = []) -> void:
	_things.append({"sprite": sprite_name, "ground": ground, "frame": frame, "mirrored": mirrored, "key": key, "lift": lift, "shadow": shadow, "lines": lines, "depth": Iso.depth(ground)})


func _draw_thing(thing: Dictionary) -> void:
	var sprite: IsoSprite = _sprites[thing["sprite"]]
	var at := _screen(thing["ground"]) - Vector2(0, thing["lift"])
	sprite.draw(self, at, thing["frame"], _placeholder(thing["sprite"]), thing["mirrored"])
	if thing.has("text"):
		_lettering.write(self, thing["sprite"], thing["text"], sprite.top_left(at), sprite.frame_size.x, thing["mirrored"])
	if thing["key"] != "":
		_hits.append({"rect": sprite.screen_rect(at), "key": thing["key"], "opaque": _opaque_check(sprite, sprite.top_left(at), thing["frame"], thing["mirrored"])})
	if not thing["lines"].is_empty():
		_infos.append({"rect": sprite.screen_rect(at), "lines": thing["lines"]})


static func _opaque_check(sprite: IsoSprite, top_left_at: Vector2, frame: int, mirrored: bool) -> Callable:
	return func(point: Vector2) -> bool: return sprite.opaque_at(top_left_at, point, frame, mirrored)


func _placeholder(sprite_name: String) -> Color:
	if sprite_name.begins_with("mechanic_waiting"):
		return Palette.ORANGE
	if sprite_name.begins_with("mechanic"):
		return Palette.BLUE
	if sprite_name.ends_with("shadow"):
		return Color(Palette.INK, 0.4)
	if sprite_name.begins_with("plane"):
		return Palette.WHITE
	return Palette.STEEL


func _draw_ground() -> void:
	var tiles: IsoSprite = _sprites["tiles"]
	var cols := ceili(layout.size.x / float(TILE)) + GROUND_BLEED
	var rows := ceili(layout.size.y / float(TILE)) + GROUND_BLEED
	for row in range(-GROUND_BLEED, rows):
		for col in range(-GROUND_BLEED, cols):
			var cell := Vector2i(col, row)
			var centre := Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0
			var kind := _tile_kind(cell)
			tiles.draw(_ground, _screen(centre), Tiles[kind], _tile_colour(kind))
	if _markings.texture != null:
		_markings.draw(_ground, layout, _lettering, _offset)


func _tile_kind(cell: Vector2i) -> String:
	var y := cell.y * TILE
	var noise := _noise(cell) % 100
	var at := cell * TILE
	if at.x < layout.runway.end.x and y >= layout.runway.position.y and y < layout.runway.end.y:
		return _runway_kind(cell, noise)
	if at.x < layout.taxiway.end.x and y >= layout.taxiway.position.y and y < layout.taxiway.end.y:
		var lined := y == layout.taxiway.position.y + TILE and at.x < layout.entry().position.x
		return "taxiway_line" if lined else "taxiway"
	if layout.entry().has_point(at):
		return "taxiway"
	if layout.apron.has_point(at):
		if noise < 6:
			return "apron_cracked"
		return "apron_worn" if noise < 16 else "apron"
	if noise < 7:
		return "grass_flowers"
	if noise < 18:
		return "grass_tall"
	return "grass_variant" if noise < 40 else "grass"


func _runway_kind(cell: Vector2i, noise: int) -> String:
	var row := cell.y - layout.runway.position.y / TILE
	if row == 0:
		return "runway_edge_north"
	if row == layout.runway.size.y / TILE - 1:
		return "runway_edge_south"
	var from_end := layout.runway.end.x / TILE - cell.x
	if from_end <= 5:
		return "runway"
	if row == layout.runway.size.y / TILE / 2 and from_end % 4 != 1:
		return "runway_centreline"
	return "runway_skid" if noise < 22 else "runway"


func _tile_colour(kind: String) -> Color:
	if kind.begins_with("grass"):
		return Palette.GREEN
	if kind.begins_with("apron"):
		return Palette.STEEL
	return Palette.DARK


static func _noise(cell: Vector2i) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663))


func _centre(rect: Rect2i) -> Vector2:
	return Vector2(rect.position) + Vector2(rect.size) / 2.0


func _collect_buildings() -> void:
	var tower_ground := Vector2(layout.tower.position) + Vector2(24, 32)
	_add("tower", tower_ground)
	if view.tower_sign != "":
		_label(view.tower_sign, _screen(tower_ground) + Vector2(30, -112), Palette.RED)
	for index in view.sheds.size():
		_collect_shed(view.sheds[index], layout.sheds[index])
	for index in view.hangars.size():
		_collect_hangar(view.hangars[index], layout.hangars[index])


func _collect_hangar(hangar: AirfieldView.HangarView, rect: Rect2i) -> void:
	var centre := _centre(rect)
	var lines: Array[String] = [hangar.name]
	if hangar.reason != "":
		lines.append(hangar.reason)
	_add("hangar_closed" if hangar.closed else "hangar_open", centre, 0, false, "", 0.0, false, lines)
	_things[-1]["text"] = hangar.name
	if hangar.closed:
		return
	if hangar.stale:
		_add("cone", Vector2(rect.end.x + 4, rect.end.y + 4))
	for index in mini(hangar.stored, TAIL_SLOTS.size()):
		_add("tail", Vector2(rect.position.x + TAIL_SLOTS[index], rect.end.y - 10))


func _collect_shed(shed: AirfieldView.ShedView, rect: Rect2i) -> void:
	var centre := _centre(rect)
	var lines: Array[String] = [shed.name]
	_add("shed", centre, 0, false, "", 0.0, false, lines)
	_things[-1]["text"] = shed.name
	for index in shed.parked:
		var pile := Vector2(index % TOOLBOX_PILE_WIDTH * 8, index / TOOLBOX_PILE_WIDTH * 8)
		_add("toolbox", Vector2(rect.end.x + 6, rect.position.y + 6) + pile)


func _collect_scenery() -> void:
	var blocked: Array[Rect2] = []
	blocked.append(Rect2(layout.apron).grow_individual(0, 0, TILE * 2, 0))
	blocked.append(_to_the_west(layout.taxiway).grow_individual(0, 0, TILE * 4, TILE))
	blocked.append(_to_the_west(layout.runway).grow_individual(0, 0, TILE * 4, TILE * 3))
	var cols := layout.size.x / TILE
	var rows := layout.size.y / TILE
	for row in range(-SCENERY_BLEED, rows + SCENERY_BLEED):
		for col in range(-SCENERY_BLEED, cols + SCENERY_BLEED):
			var cell := Vector2i(col, row)
			var ground := Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0
			if _noise(cell * 7 + Vector2i(3, 1)) % 100 >= SCENERY_CHANCE:
				continue
			if not _tile_kind(cell).begins_with("grass"):
				continue
			if blocked.any(func(rect: Rect2) -> bool: return rect.has_point(ground)):
				continue
			_add("tree" if _noise(cell) % 3 == 0 else "bush", ground)
			_things[-1]["scenery"] = true
	_add("windsock", Vector2(layout.size.x - TILE, layout.taxiway.position.y - 6), int(elapsed * 3.0) % 4)
	_things[-1]["scenery"] = true
	if not layout.hangars.is_empty():
		var first := layout.hangars[0]
		_add("drums", Vector2(first.position.x - 6, first.position.y + 12))
		_things[-1]["scenery"] = true
		_add("pump", Vector2(layout.tower.position.x + 8, layout.tower.end.y + 12))
		_things[-1]["scenery"] = true


func _to_the_west(paved: Rect2i) -> Rect2:
	return Rect2(paved).grow_individual(SCENERY_BLEED * TILE, 0, 0, 0)


func _collect_plane(stand: AirfieldView.StandView) -> void:
	if stand.plane == PlaneState.DEPARTED:
		return
	if stand.plane == PlaneState.TAKING_OFF:
		_collect_take_off(stand)
		return
	var top_left: Vector2 = _plane_target(stand) if _fitting else _plane_positions.get(stand.key, _plane_target(stand))
	var ground := top_left + Vector2(AirfieldLayout.PLANE_SIZE) / 2.0
	var heading: String = _headings.get(stand.key, _resting_heading(stand))
	var moving := not top_left.is_equal_approx(_plane_target(stand)) or heading != "south"
	var spinning := int(elapsed * 12.0) % 2 if moving else 0
	var sprite := "plane_sw"
	var mirrored := false
	match heading:
		"north":
			sprite = "plane_ne"
		"east":
			mirrored = true
		"west":
			sprite = "plane_ne"
			mirrored = true
		_:
			if stand.plane == PlaneState.PANELS_OPEN:
				sprite = "plane_sw_open"
	var shadow := "plane_ne_shadow" if sprite == "plane_ne" else "plane_sw_shadow"
	_add(shadow, ground, 0, mirrored, "", 0.0, true)
	var lines: Array[String] = [stand.label]
	_add(sprite, ground, spinning, mirrored, stand.key, 0.0, false, lines)
	_things[-1]["text"] = Lettering.short_branch(stand.label)
	if stand.warning and layout.stands.has(stand.key):
		_add("cone", Vector2(layout.stands[stand.key]) + Vector2(6, 26))
	elif stand.warning and stand.is_main:
		_add("cone", _stand_top_left(stand) + Vector2(-6, AirfieldLayout.PLANE_SIZE.y))


func _collect_take_off(stand: AirfieldView.StandView) -> void:
	var t: float = _take_offs.get(stand.key, TAKE_OFF_SECONDS)
	if t >= TAKE_OFF_SECONDS:
		return
	var progress := t / TAKE_OFF_SECONDS
	var start := Vector2(layout.runway.end.x - AirfieldLayout.MARGIN - AirfieldLayout.RUNWAY_LEAD - AirfieldLayout.PLANE_SIZE.x / 2.0, layout.runway.position.y + AirfieldLayout.RUNWAY_HEIGHT / 2.0)
	var ground := start - Vector2(progress * progress * (layout.size.x + AirfieldLayout.PLANE_SIZE.x), 0)
	var lift := maxf(0.0, progress - 0.4) * TAKE_OFF_CLIMB
	_add("plane_ne_shadow", ground, 0, true, "", 0.0, true)
	_add("plane_ne", ground, int(elapsed * 16.0) % 2, true, stand.key, lift)
	_things[-1]["text"] = Lettering.short_branch(stand.label)
	_things[-1]["scenery"] = true


func _collect_mechanics(stand: AirfieldView.StandView) -> void:
	if stand.mechanics.is_empty() or stand.plane == PlaneState.TAKING_OFF or stand.plane == PlaneState.DEPARTED:
		return
	var plane_top_left: Vector2 = _plane_target(stand) if _fitting else _plane_positions.get(stand.key, _plane_target(stand))
	var base := plane_top_left + Vector2(0, AirfieldLayout.PLANE_SIZE.y - 8)
	if stand.is_main and stand.plane != PlaneState.ON_RUNWAY and stand.plane != PlaneState.HOLDING:
		base = plane_top_left + Vector2(AirfieldLayout.PLANE_SIZE.x, 0)
	var plane_screen := _screen(plane_top_left + Vector2(AirfieldLayout.PLANE_SIZE) / 2.0)
	for index in stand.mechanics.size():
		var ground := base + Vector2(index * 16, 0) + MECHANIC_FOOT
		var faces_left := plane_screen.x < _screen(ground).x
		_collect_mechanic(stand.mechanics[index], ground, index, faces_left, stand.key)


func _collect_mechanic(look: Look, ground: Vector2, offset: int, faces_left: bool, key: String) -> void:
	match look:
		Look.WORKING:
			_add("mechanic_working", ground, int(elapsed * 8.0 + offset) % 4, faces_left, key)
		Look.WAITING:
			_add("mechanic_waiting", ground, int(elapsed * 4.0 + offset) % 2, false, key)
		Look.RESTING:
			_add("mechanic_resting", ground, int(elapsed * 0.8 + offset) % 2, faces_left, key)


func _label(text: String, at: Vector2, color: Color, max_width: float = -1.0) -> void:
	if text == "":
		return
	_pending_labels.append({"text": text, "at": at, "color": color, "size": LABEL_SIZE, "max_width": max_width})
