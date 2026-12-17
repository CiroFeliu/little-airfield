class_name Airfield
extends Node2D

signal worktree_clicked(path: String)

const PlaneState := AirfieldView.PlaneState
const Look := AirfieldView.Look
const TILE := AirfieldLayout.TILE
const TAXI_SPEED := 60.0
const TAKE_OFF_SECONDS := 5.0
const TAKE_OFF_CLIMB := 90.0
const TAG_SCALE := 2
const TOWER_TOP := Vector2(0, -126)
const NOWHERE := Vector2.INF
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

var _sprites := _load_sprites()
var _lettering := Lettering.load_default()
var _plane_positions := {}
var _headings := {}
var _take_offs := {}
var _pending_labels: Array[Dictionary] = []
var _label_layer := LabelLayer.new()
var _things: Array[Dictionary] = []
var _hovered := NOWHERE
var _offset := Vector2.ZERO
var _size := Vector2i.ZERO
var _fitting := false
var _ground := PaintedGround.new(_draw_ground)
var _shadow_layer := Node2D.new()
var _thing_layer := Node2D.new()
var _markings := GroundMarkings.new()
var _notice := ""
var _notice_left := 0.0
var _nodes := {}
var _static: Array[Dictionary] = []
var _dynamic: Array[Dictionary] = []
var _static_ids := {}
var _dynamic_ids := {}
var _scenery: Array[Dictionary] = []
var _scenery_plan := 0
var _plan := 0
var _sign: Array[Dictionary] = []
var _info_nodes: Array[ThingNode] = []
var _order_dirty := true


func _init() -> void:
	_label_layer.lettering = _lettering
	add_child(_ground)
	add_child(_shadow_layer)
	add_child(_thing_layer)
	add_child(_label_layer)
	set_notify_transform(true)
	show_view(view)


static func _load_sprites() -> Dictionary:
	var sprites := {}
	for sprite_name in IsoSprite.TABLE:
		sprites[sprite_name] = IsoSprite.named(sprite_name)
	return sprites


func show_view(next: AirfieldView) -> void:
	view = next
	layout = AirfieldLayout.build(view)
	_offset = Vector2.ZERO
	var content := _content_rect()
	_offset = content.position
	_size = Vector2i(content.size.ceil())
	_markings.update(layout)
	_plan = hash([layout.size, layout.runway, layout.taxiway, layout.apron, layout.entry(), layout.tower, layout.hangars, _markings.drawn_for])
	_forget_gone(view)
	for stand in view.all_stands():
		if stand.plane == PlaneState.TAKING_OFF and not _take_offs.has(stand.key):
			_take_offs[stand.key] = 0.0
	_show_static()
	_show_frame()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_show_frame()
	elif what == NOTIFICATION_WM_MOUSE_EXIT:
		_hovered = NOWHERE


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


func airfield_size() -> Vector2i:
	return _size


func ground_origin() -> Vector2:
	return _screen(Vector2.ZERO)


func ground_paints() -> int:
	return _ground.paints


func tags() -> Array[Dictionary]:
	return _label_layer.tags()


func labels() -> Array[Dictionary]:
	return _label_layer.shown()


func thing_nodes() -> Array[ThingNode]:
	var nodes: Array[ThingNode] = []
	for node: ThingNode in _nodes.values():
		nodes.append(node)
	return nodes


func _content_rect() -> Rect2:
	_things = []
	_fitting = true
	_collect_buildings()
	_collect_stands()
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


func hover_at(point: Vector2) -> void:
	_hovered = point


func open_at(point: Vector2) -> bool:
	var key := pick(_hits(), to_local(point))
	if key == "":
		return false
	worktree_clicked.emit(key)
	return true


func _hits() -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for child in _thing_layer.get_children():
		var node := child as ThingNode
		if node.key != "":
			hits.append(node.hit())
	return hits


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
	_show_frame()


func _show_frame() -> void:
	_show_dynamic()
	if is_inside_tree():
		_ground.refresh(hash([_plan, _offset]), _seen_area())
	_show_labels()


func _seen_area() -> Rect2:
	var seen := get_global_transform().affine_inverse() * get_viewport_rect()
	return seen.merge(Rect2(Vector2.ZERO, Vector2(_size)))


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


func _show_static() -> void:
	_pending_labels = []
	_things = []
	_collect_buildings()
	_sign = _pending_labels
	if _scenery_plan != _plan or _scenery.is_empty():
		var buildings := _things
		_things = []
		_collect_scenery()
		_scenery = _things
		_scenery_plan = _plan
		_things = buildings
	_things.append_array(_scenery)
	var seen := {}
	_reconcile(_things, _static_ids, seen)
	_static_ids = seen
	_static = _things
	_sort(_static)
	_order_dirty = true


func _show_dynamic() -> void:
	_things = []
	_collect_windsock()
	_collect_stands()
	var seen := {}
	var changed := _reconcile(_things, _dynamic_ids, seen)
	_dynamic_ids = seen
	_dynamic = _things
	if changed or _order_dirty:
		_sort(_dynamic)
		_order()


func _reconcile(things: Array[Dictionary], previous: Dictionary, seen: Dictionary) -> bool:
	var changed := false
	for index in things.size():
		var thing := things[index]
		if seen.has(thing["id"]):
			thing["id"] = "%s#%d" % [thing["id"], index]
		seen[thing["id"]] = true
		var node: ThingNode = _nodes.get(thing["id"])
		if node == null:
			node = _new_node(thing)
			changed = true
		elif node.depth != thing["depth"]:
			changed = true
		_apply(node, thing)
	for id in previous:
		if not seen.has(id) and _nodes.has(id):
			_nodes[id].free()
			_nodes.erase(id)
			changed = true
	return changed


func _new_node(thing: Dictionary) -> ThingNode:
	var node := ThingNode.new()
	node.lettering = _lettering
	(_shadow_layer if thing["shadow"] else _thing_layer).add_child(node)
	_nodes[thing["id"]] = node
	return node


func _apply(node: ThingNode, thing: Dictionary) -> void:
	node.key = thing["key"]
	node.lines = thing["lines"]
	node.depth = thing["depth"]
	var at := _screen(thing["ground"]) - Vector2(0, thing["lift"])
	node.show_thing(thing["sprite"], _sprites[thing["sprite"]], at, thing["frame"], thing["mirrored"], thing.get("text", ""))


func _order() -> void:
	var shadows: Array[ThingNode] = []
	var others: Array[ThingNode] = []
	var from_static := 0
	var from_dynamic := 0
	while from_static < _static.size() or from_dynamic < _dynamic.size():
		var thing: Dictionary
		if from_dynamic >= _dynamic.size() or (from_static < _static.size() and _static[from_static]["depth"] <= _dynamic[from_dynamic]["depth"]):
			thing = _static[from_static]
			from_static += 1
		else:
			thing = _dynamic[from_dynamic]
			from_dynamic += 1
		var node: ThingNode = _nodes[thing["id"]]
		if thing["shadow"]:
			shadows.append(node)
		else:
			others.append(node)
	_place(_shadow_layer, shadows)
	_place(_thing_layer, others)
	_info_nodes = others.filter(func(node: ThingNode) -> bool: return not node.lines.is_empty())
	_order_dirty = false


static func _place(layer: Node2D, nodes: Array[ThingNode]) -> void:
	for index in nodes.size():
		if nodes[index].get_index() != index:
			layer.move_child(nodes[index], index)


func _show_labels() -> void:
	_pending_labels = _sign.duplicate()
	_label_hovered()
	if _notice != "":
		_pending_labels.append({"lines": [_notice], "ink": Palette.INK})
	var window := get_viewport_rect().size if is_inside_tree() else Vector2(_size) * scale
	var pixel := _tag_pixel() if not _pending_labels.is_empty() else 1
	_label_layer.show_labels(_pending_labels, global_position, scale.x, window, pixel)


static func _tag_pixel() -> int:
	return maxi(1, roundi(TAG_SCALE * maxf(DisplayServer.screen_get_scale(), 1.0)))


func _collect_stands() -> void:
	for stand in view.all_stands():
		_collect_plane(stand)
		_collect_mechanics(stand)


func _label_hovered() -> void:
	if _hovered == NOWHERE:
		return
	var hovered := to_local(_hovered)
	for index in range(_info_nodes.size() - 1, -1, -1):
		var node := _info_nodes[index]
		if not node.rests_under(hovered):
			continue
		_pending_labels.append({"lines": node.lines, "anchor": node.drawn_rect(), "ink": Palette.INK})
		return


func _add(sprite_name: String, ground: Vector2, frame: int = 0, mirrored: bool = false, key: String = "", lift: float = 0.0, shadow: bool = false, lines: Array[String] = [], id: String = "") -> void:
	var name_id := id if id != "" else "%s@%s" % [sprite_name, ground]
	_things.append({"id": name_id, "sprite": sprite_name, "ground": ground, "frame": frame, "mirrored": mirrored, "key": key, "lift": lift, "shadow": shadow, "lines": lines, "depth": Iso.depth(ground)})


static func _sort(things: Array[Dictionary]) -> void:
	for index in things.size():
		things[index]["order"] = index
	things.sort_custom(_drawn_before)


static func _drawn_before(a: Dictionary, b: Dictionary) -> bool:
	if a["depth"] != b["depth"]:
		return a["depth"] < b["depth"]
	return a["order"] < b["order"]


func _draw_ground(canvas: CanvasItem) -> void:
	var tiles: IsoSprite = _sprites["tiles"]
	var cols := ceili(layout.size.x / float(TILE)) + GROUND_BLEED
	var rows := ceili(layout.size.y / float(TILE)) + GROUND_BLEED
	for row in range(-GROUND_BLEED, rows):
		for col in range(-GROUND_BLEED, cols):
			var cell := Vector2i(col, row)
			var centre := Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0
			var kind := _tile_kind(cell)
			tiles.draw(canvas, _screen(centre), Tiles[kind], _tile_colour(kind))
	if _markings.texture != null:
		_markings.draw(canvas, layout, _lettering, _offset)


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
		_pending_labels.append({"lines": [view.tower_sign], "anchor": Rect2(_screen(tower_ground) + TOWER_TOP, Vector2.ZERO), "ink": Palette.RED})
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
	if not layout.hangars.is_empty():
		var first := layout.hangars[0]
		_add("drums", Vector2(first.position.x - 6, first.position.y + 12))
		_things[-1]["scenery"] = true
		_add("pump", Vector2(layout.tower.position.x + 8, layout.tower.end.y + 12))
		_things[-1]["scenery"] = true


func _collect_windsock() -> void:
	_add("windsock", Vector2(layout.size.x - TILE, layout.taxiway.position.y - 6), int(elapsed * 3.0) % 4, false, "", 0.0, false, [], "windsock")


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
	_add(shadow, ground, 0, mirrored, "", 0.0, true, [], stand.key + ":shadow")
	var lines: Array[String] = [stand.label]
	_add(sprite, ground, spinning, mirrored, stand.key, 0.0, false, lines, stand.key + ":plane")
	_things[-1]["text"] = Lettering.short_branch(stand.label)
	if stand.warning and layout.stands.has(stand.key):
		_add("cone", Vector2(layout.stands[stand.key]) + Vector2(6, 26), 0, false, "", 0.0, false, [], stand.key + ":cone")
	elif stand.warning and stand.is_main:
		_add("cone", _stand_top_left(stand) + Vector2(-6, AirfieldLayout.PLANE_SIZE.y), 0, false, "", 0.0, false, [], stand.key + ":cone")


func _collect_take_off(stand: AirfieldView.StandView) -> void:
	var t: float = _take_offs.get(stand.key, TAKE_OFF_SECONDS)
	if t >= TAKE_OFF_SECONDS:
		return
	var progress := t / TAKE_OFF_SECONDS
	var start := Vector2(layout.runway.end.x - AirfieldLayout.MARGIN - AirfieldLayout.RUNWAY_LEAD - AirfieldLayout.PLANE_SIZE.x / 2.0, layout.runway.position.y + AirfieldLayout.RUNWAY_HEIGHT / 2.0)
	var ground := start - Vector2(progress * progress * (layout.size.x + AirfieldLayout.PLANE_SIZE.x), 0)
	var lift := maxf(0.0, progress - 0.4) * TAKE_OFF_CLIMB
	_add("plane_ne_shadow", ground, 0, true, "", 0.0, true, [], stand.key + ":shadow")
	_add("plane_ne", ground, int(elapsed * 16.0) % 2, true, stand.key, lift, false, [], stand.key + ":plane")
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
		_collect_mechanic(stand.mechanics[index], ground, index, faces_left, stand)


func _collect_mechanic(look: Look, ground: Vector2, offset: int, faces_left: bool, stand: AirfieldView.StandView) -> void:
	var key := stand.key
	var id := "%s:mechanic:%d" % [key, offset]
	var lines: Array[String] = [stand.label]
	match look:
		Look.WORKING:
			_add("mechanic_working", ground, int(elapsed * 8.0 + offset) % 4, faces_left, key, 0.0, false, lines, id)
		Look.WAITING:
			_add("mechanic_waiting", ground, int(elapsed * 4.0 + offset) % 2, false, key, 0.0, false, lines, id)
		Look.RESTING:
			_add("mechanic_resting", ground, int(elapsed * 0.8 + offset) % 2, faces_left, key, 0.0, false, lines, id)
