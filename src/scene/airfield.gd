class_name Airfield
extends Node2D

const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look
const TILE := AirfieldLayout.TILE
const TAXI_SPEED := 60.0
const TAKE_OFF_SECONDS := 5.0
const MECHANIC_SIZE := Vector2i(16, 32)
const LABEL_SIZE := 8
const TAIL_SLOTS: Array[int] = [6, 74, 40]
const TAIL_RISE := 22
const TOOLBOX_PILE_WIDTH := 2
const NOTICE_SECONDS := 6.0

signal worktree_clicked(path: String)

var view := AirfieldView.new()
var layout := AirfieldLayout.build(view)
var elapsed := 0.0

var _sheets := {}
var _plane_positions := {}
var _facing_west := {}
var _take_offs := {}
var _font: Font
var _pending_labels: Array[Dictionary] = []
var _label_layer := LabelLayer.new()
var _hits: Array[Dictionary] = []
var _notice := ""
var _notice_left := 0.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	add_child(_label_layer)
	_sheets = {
		"working": SpriteSheet.load_strip("mechanic_working", MECHANIC_SIZE, 4),
		"waiting": SpriteSheet.load_strip("mechanic_waiting", MECHANIC_SIZE, 2),
		"resting": SpriteSheet.load_strip("mechanic_resting", MECHANIC_SIZE, 2),
		"plane_south": SpriteSheet.load_strip("plane_south", AirfieldLayout.PLANE_SIZE, 2),
		"plane_open": SpriteSheet.load_strip("plane_south_open", AirfieldLayout.PLANE_SIZE, 1),
		"plane_east": SpriteSheet.load_strip("plane_east", AirfieldLayout.PLANE_SIZE, 2),
		"plane_shadow": SpriteSheet.load_strip("plane_shadow_east", AirfieldLayout.PLANE_SIZE, 1),
		"hangar_open": SpriteSheet.load_strip("hangar_open", AirfieldLayout.HANGAR_SIZE, 1),
		"hangar_closed": SpriteSheet.load_strip("hangar_closed", AirfieldLayout.HANGAR_SIZE, 1),
		"tower": SpriteSheet.load_strip("tower", AirfieldLayout.TOWER_SIZE, 1),
		"cone": SpriteSheet.load_strip("cone", Vector2i(16, 16), 1),
		"shed": SpriteSheet.load_strip("shed", AirfieldLayout.SHED_SIZE, 1),
		"tail": SpriteSheet.load_strip("tail", Vector2i(16, 16), 1),
		"toolbox": SpriteSheet.load_strip("toolbox", Vector2i(16, 16), 1),
		"tiles": SpriteSheet.load_strip("tiles", Vector2i(TILE, TILE), 8),
	}


func show_view(next: AirfieldView) -> void:
	view = next
	layout = AirfieldLayout.build(view)
	for stand in view.all_stands():
		if stand.plane == PlaneState.TAKING_OFF and not _take_offs.has(stand.key):
			_take_offs[stand.key] = 0.0
	queue_redraw()


func show_notice(text: String) -> void:
	_notice = text
	_notice_left = NOTICE_SECONDS
	queue_redraw()


static func pick(hits: Array[Dictionary], point: Vector2) -> String:
	for index in range(hits.size() - 1, -1, -1):
		if hits[index]["rect"].has_point(point):
			return hits[index]["key"]
	return ""


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var key := pick(_hits, to_local(click.position))
	if key != "":
		worktree_clicked.emit(key)
		get_viewport().set_input_as_handled()


func airfield_size() -> Vector2i:
	return layout.size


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
		else:
			var current: Vector2 = _plane_positions[stand.key]
			var next := current.move_toward(target, TAXI_SPEED * delta)
			if not is_equal_approx(next.x, current.x):
				_facing_west[stand.key] = next.x < current.x
			_plane_positions[stand.key] = next
		if _plane_positions[stand.key].is_equal_approx(target):
			_facing_west[stand.key] = stand.plane == PlaneState.HOLDING
	queue_redraw()


func _plane_target(stand: AirfieldView.StandView) -> Vector2:
	match stand.plane:
		PlaneState.ON_RUNWAY:
			return Vector2(layout.runway_slots[view.runway.find(stand)])
		PlaneState.HOLDING:
			return Vector2(layout.holding[stand.holding_position])
	return Vector2(_stand_origin(stand))


func _stand_origin(stand: AirfieldView.StandView) -> Vector2i:
	return layout.planes.get(stand.key, Vector2i.ZERO)


func _draw() -> void:
	_pending_labels = []
	_hits = []
	_draw_ground()
	_draw_tower()
	for index in view.sheds.size():
		_draw_shed(view.sheds[index], layout.sheds[index])
	for index in view.hangars.size():
		_draw_hangar(view.hangars[index], layout.hangars[index])
	for stand in view.all_stands():
		_draw_stand(stand)
	for stand in view.all_stands():
		_draw_plane(stand)
	for stand in view.all_stands():
		_draw_mechanics(stand)
	if _notice != "":
		_label(_notice, Vector2(AirfieldLayout.MARGIN, 10), Palette.SAND, layout.size.x - AirfieldLayout.MARGIN * 2)
	_label_layer.show_labels(_pending_labels, global_position, scale.x)


func _tile(index: int, at: Vector2i, placeholder: Color) -> void:
	_sheets["tiles"].draw(self, Vector2(at), index, placeholder)


func _draw_ground() -> void:
	var cols := ceili(layout.size.x / float(TILE))
	var rows := ceili(layout.size.y / float(TILE))
	for row in rows:
		for col in cols:
			var at := Vector2i(col, row) * TILE
			_tile(1 if (col * 7 + row * 3) % 11 == 0 else 0, at, Palette.GREEN)
	for row in range(layout.apron_top / TILE, layout.taxiway.position.y / TILE):
		for col in cols:
			_tile(2, Vector2i(col, row) * TILE, Palette.SLATE)
	for col in cols:
		_tile(4, Vector2i(col * TILE, layout.taxiway.position.y), Palette.DARK)
		_tile(4, Vector2i(col * TILE, layout.taxiway.position.y + TILE), Palette.DARK)
		_tile(7, Vector2i(col * TILE, layout.runway.position.y), Palette.DARK)
		_tile(6, Vector2i(col * TILE, layout.runway.position.y + TILE), Palette.DARK)
		_tile(7, Vector2i(col * TILE, layout.runway.position.y + TILE * 2), Palette.DARK)


func _draw_tower() -> void:
	_sheets["tower"].draw(self, Vector2(layout.tower.position), 0, Palette.STEEL)
	if view.tower_sign != "":
		_label(view.tower_sign, Vector2(layout.tower.end.x + 4, layout.tower.position.y + 12), Palette.RED)


func _draw_hangar(hangar: AirfieldView.HangarView, rect: Rect2i) -> void:
	var sheet: SpriteSheet = _sheets["hangar_closed" if hangar.closed else "hangar_open"]
	sheet.draw(self, Vector2(rect.position), 0, Palette.RED if hangar.closed else Palette.STEEL)
	_label(hangar.name, Vector2(rect.position.x + 3, rect.position.y + 10), Palette.WHITE, AirfieldLayout.HANGAR_SIZE.x - 6)
	if not hangar.closed:
		for index in mini(hangar.stored, TAIL_SLOTS.size()):
			var at := rect.position + Vector2i(TAIL_SLOTS[index], rect.size.y - TAIL_RISE)
			_sheets["tail"].draw(self, Vector2(at), 0, Palette.WHITE)
	if hangar.closed:
		_label(hangar.reason, Vector2(rect.position.x, rect.end.y + 10), Palette.SAND)


func _draw_shed(shed: AirfieldView.ShedView, rect: Rect2i) -> void:
	_sheets["shed"].draw(self, Vector2(rect.position), 0, Palette.SLATE)
	_label(shed.name, Vector2(rect.position.x, rect.end.y + 7), Palette.WHITE, AirfieldLayout.SHED_PITCH.x - 2)
	for index in shed.parked:
		var pile := Vector2i(index % TOOLBOX_PILE_WIDTH * 4, -(index / TOOLBOX_PILE_WIDTH) * 3)
		var at := Vector2i(rect.end.x + 2, rect.end.y - 16) + pile
		_sheets["toolbox"].draw(self, Vector2(at), 0, Palette.SAND)


func _draw_stand(stand: AirfieldView.StandView) -> void:
	if not layout.stands.has(stand.key):
		return
	var origin: Vector2i = layout.stands[stand.key]
	_tile(3, origin + Vector2i(TILE, 0), Palette.SAND)
	_tile(3, origin + Vector2i(TILE * 2, 0), Palette.SAND)
	_label(stand.label, Vector2(origin.x + 2, origin.y + AirfieldLayout.STAND_SIZE.y - 4), Palette.WHITE, AirfieldLayout.STAND_SIZE.x - 4)
	if stand.warning:
		_sheets["cone"].draw(self, Vector2(origin + Vector2i(0, 16)), 0, Palette.ORANGE)


func _draw_plane(stand: AirfieldView.StandView) -> void:
	if stand.plane == PlaneState.DEPARTED:
		return
	var at: Vector2 = _plane_positions.get(stand.key, Vector2(_plane_target(stand)))
	if stand.plane == PlaneState.TAKING_OFF:
		_draw_take_off(stand)
		return
	var spinning := int(elapsed * 12.0) % 2
	_hits.append({"rect": Rect2(at, AirfieldLayout.PLANE_SIZE), "key": stand.key})
	var at_stand := at.is_equal_approx(Vector2(_stand_origin(stand)))
	if not at_stand:
		if _facing_west.get(stand.key, false):
			_sheets["plane_east"].draw_facing_west(self, at, spinning, Palette.WHITE)
		else:
			_sheets["plane_east"].draw(self, at, spinning, Palette.WHITE)
	elif stand.plane == PlaneState.PANELS_OPEN:
		_sheets["plane_open"].draw(self, at, 0, Palette.SAND)
	else:
		_sheets["plane_south"].draw(self, at, 0, Palette.WHITE)


func _draw_take_off(stand: AirfieldView.StandView) -> void:
	var t: float = _take_offs.get(stand.key, TAKE_OFF_SECONDS)
	if t >= TAKE_OFF_SECONDS:
		return
	var progress := t / TAKE_OFF_SECONDS
	var start := Vector2(float(AirfieldLayout.MARGIN), layout.runway.position.y + (AirfieldLayout.RUNWAY_HEIGHT - AirfieldLayout.PLANE_SIZE.y) / 2.0)
	var run := progress * progress * (layout.size.x + AirfieldLayout.PLANE_SIZE.x)
	var lift := maxf(0.0, progress - 0.4) * 60.0
	var shadow := Vector2(start.x + run, start.y).round()
	var plane := Vector2(start.x + run, start.y - lift).round()
	_sheets["plane_shadow"].draw(self, shadow, 0, Color(Palette.INK, 0.5))
	_sheets["plane_east"].draw(self, plane, int(elapsed * 16.0) % 2, Palette.WHITE)


func _draw_mechanics(stand: AirfieldView.StandView) -> void:
	var origin := Vector2(_stand_origin(stand))
	var base := origin + Vector2(0, AirfieldLayout.PLANE_SIZE.y - 8)
	if stand.is_main:
		base = origin + Vector2(AirfieldLayout.PLANE_SIZE.x, 0)
	for index in stand.mechanics.size():
		var at := (base + Vector2(index * MECHANIC_SIZE.x, 0)).round()
		_hits.append({"rect": Rect2(at, MECHANIC_SIZE), "key": stand.key})
		_draw_mechanic(stand.mechanics[index], at, index)


func _draw_mechanic(look: Look, at: Vector2, offset: int) -> void:
	match look:
		Look.WORKING:
			var frame := int(elapsed * 8.0 + offset) % 4
			_sheets["working"].draw(self, at + Vector2(0, -1 if frame % 2 == 0 else 0), frame, Palette.BLUE)
		Look.WAITING:
			var frame := int(elapsed * 4.0 + offset) % 2
			_sheets["waiting"].draw(self, at + Vector2(0, -2 if frame == 0 else 0), frame, Palette.ORANGE)
		Look.RESTING:
			var frame := int(elapsed * 0.8 + offset) % 2
			_sheets["resting"].draw(self, at, frame, Palette.STEEL)


func _label(text: String, at: Vector2, color: Color, max_width: float = -1.0) -> void:
	if text == "":
		return
	_pending_labels.append({"text": text, "at": at, "color": color, "size": LABEL_SIZE, "max_width": max_width})
