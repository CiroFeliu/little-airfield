class_name AirfieldLayout
extends RefCounted

const TILE := 16
const MARGIN := 16
const TOWER_SIZE := Vector2i(32, 64)
const HANGAR_SIZE := Vector2i(96, 64)
const PLANE_SIZE := Vector2i(48, 32)
const STAND_SIZE := Vector2i(64, 80)
const STANDS_PER_ROW := 4
const GAP := 16
const TAXIWAY_HEIGHT := 32
const RUNWAY_HEIGHT := 48
const HOLDING_SPACING := 56
const RUNWAY_SPACING := 64
const MAX_SCALE := 3

var size := Vector2i.ZERO
var tower := Rect2i()
var hangars: Array[Rect2i] = []
var stands := {}
var taxiway := Rect2i()
var runway := Rect2i()
var holding: Array[Vector2i] = []
var runway_slots: Array[Vector2i] = []


static func build(view: AirfieldView) -> AirfieldLayout:
	var layout := AirfieldLayout.new()
	layout.tower = Rect2i(Vector2i(MARGIN, MARGIN), TOWER_SIZE)
	var x := MARGIN + TOWER_SIZE.x + GAP
	var apron_top := MARGIN + HANGAR_SIZE.y + GAP
	var apron_bottom := apron_top
	for hangar in view.hangars:
		var others: Array[AirfieldView.StandView] = []
		for stand in hangar.stands:
			if not stand.is_main:
				others.append(stand)
		var columns := clampi(others.size(), 1, STANDS_PER_ROW)
		var width := maxi(HANGAR_SIZE.x, columns * STAND_SIZE.x)
		var hangar_rect := Rect2i(Vector2i(x + (width - HANGAR_SIZE.x) / 2, MARGIN), HANGAR_SIZE)
		layout.hangars.append(hangar_rect)
		for stand in hangar.stands:
			if stand.is_main:
				layout.stands[stand.key] = hangar_rect.position + Vector2i((HANGAR_SIZE.x - PLANE_SIZE.x) / 2, HANGAR_SIZE.y - PLANE_SIZE.y)
		for index in others.size():
			var cell := Vector2i(index % STANDS_PER_ROW, index / STANDS_PER_ROW)
			layout.stands[others[index].key] = Vector2i(x, apron_top) + cell * STAND_SIZE
		var rows := ceili(others.size() / float(STANDS_PER_ROW))
		apron_bottom = maxi(apron_bottom, apron_top + rows * STAND_SIZE.y)
		x += width + GAP
	var width_needed := maxi(x - GAP + MARGIN, MARGIN * 2 + PLANE_SIZE.x)
	width_needed = maxi(width_needed, MARGIN * 2 + view.holding.size() * HOLDING_SPACING + PLANE_SIZE.x)
	width_needed = maxi(width_needed, MARGIN * 2 + view.runway.size() * RUNWAY_SPACING + PLANE_SIZE.x)
	var taxiway_top := apron_bottom + GAP / 2
	layout.taxiway = Rect2i(0, taxiway_top, width_needed, TAXIWAY_HEIGHT)
	layout.runway = Rect2i(0, taxiway_top + TAXIWAY_HEIGHT + GAP / 2, width_needed, RUNWAY_HEIGHT)
	for index in view.holding.size():
		layout.holding.append(Vector2i(MARGIN + index * HOLDING_SPACING, taxiway_top))
	for index in view.runway.size():
		layout.runway_slots.append(Vector2i(MARGIN + index * RUNWAY_SPACING, layout.runway.position.y + (RUNWAY_HEIGHT - PLANE_SIZE.y) / 2))
	layout.size = Vector2i(width_needed, layout.runway.end.y + MARGIN)
	return layout


static func scale_for(airfield_size: Vector2i, window: Vector2i, screen_scale: float = 1.0) -> int:
	var largest := maxi(1, roundi(MAX_SCALE * maxf(screen_scale, 1.0)))
	for candidate in range(largest, 1, -1):
		if airfield_size.x * candidate <= window.x and airfield_size.y * candidate <= window.y:
			return candidate
	return 1
