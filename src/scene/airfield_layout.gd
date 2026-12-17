class_name AirfieldLayout
extends RefCounted

const TILE := 16
const MARGIN := 16
const TOWER_SIZE := Vector2i(48, 64)
const HANGAR_SIZE := Vector2i(96, 64)
const SHED_SIZE := Vector2i(32, 32)
const SHED_PITCH := Vector2i(72, 48)
const SHED_CLEARANCE := 48
const PLANE_SIZE := Vector2i(48, 32)
const STAND_SIZE := Vector2i(64, 80)
const STANDS_PER_ROW := 4
const PARKING_PITCH := Vector2i(24, 36)
const GAP := 16
const APRON_GAP := 48
const TAXIWAY_HEIGHT := 48
const RUNWAY_HEIGHT := 80
const RUNWAY_LEAD := 72
const ENTRY_WIDTH := 48
const RUNWAY_INSET := 48
const HOLDING_SPACING := 56
const RUNWAY_SPACING := 64
const MAX_SCALE := 3
const SCALE_STEPS := 2
const MAX_BAND_WIDTH := 960

var size := Vector2i.ZERO
var tower := Rect2i()
var hangars: Array[Rect2i] = []
var sheds: Array[Rect2i] = []
var stands := {}
var planes := {}
var hangar_stands: Array[Array] = []
var hangar_parking: Array[Array] = []
var lanes: Array[int] = []
var apron := Rect2i()
var taxiway := Rect2i()
var runway := Rect2i()
var holding: Array[Vector2i] = []
var runway_slots: Array[Vector2i] = []


static func build(view: AirfieldView) -> AirfieldLayout:
	var layout := AirfieldLayout.new()
	var widths: Array[int] = []
	for hangar in view.hangars:
		widths.append(maxi(HANGAR_SIZE.x, clampi(_others(hangar).size(), 1, STANDS_PER_ROW) * STAND_SIZE.x))
	var bands := _bands(widths)
	var width_needed := MARGIN * 2 + PLANE_SIZE.x
	for band in bands:
		var band_width := MARGIN + TOWER_SIZE.x + GAP
		for index in band:
			band_width += widths[index] + GAP
		width_needed = maxi(width_needed, band_width - GAP + MARGIN)
	width_needed = maxi(width_needed, RUNWAY_INSET + MARGIN * 2 + view.holding.size() * HOLDING_SPACING + PLANE_SIZE.x)
	width_needed = maxi(width_needed, RUNWAY_INSET + MARGIN * 2 + view.runway.size() * RUNWAY_SPACING + PLANE_SIZE.x + RUNWAY_LEAD)
	width_needed = maxi(width_needed, MARGIN * 2 + mini(view.sheds.size(), 8) * SHED_PITCH.x)
	width_needed = snap_up(width_needed)
	var sheds_per_row := maxi(1, (width_needed - MARGIN * 2) / SHED_PITCH.x)
	for index in view.sheds.size():
		var cell := Vector2i(index % sheds_per_row, index / sheds_per_row)
		layout.sheds.append(Rect2i(Vector2i(MARGIN, MARGIN) + cell * SHED_PITCH, SHED_SIZE))
	var top := MARGIN if view.sheds.is_empty() else snap_up(MARGIN + (ceili(view.sheds.size() / float(sheds_per_row)) - 1) * SHED_PITCH.y + SHED_SIZE.y + SHED_CLEARANCE)
	layout.tower = Rect2i(Vector2i(MARGIN, top + HANGAR_SIZE.y), TOWER_SIZE)
	var apron_bottom := top + HANGAR_SIZE.y + GAP
	var taxiway_top := 0
	for band in bands:
		var stands_top := top + HANGAR_SIZE.y + APRON_GAP
		apron_bottom = stands_top
		var x := MARGIN + TOWER_SIZE.x + GAP
		for index in band:
			var bottom := layout._place_hangar(view.hangars[index], x, top, widths[index], stands_top)
			apron_bottom = maxi(apron_bottom, bottom)
			x += widths[index] + GAP
		top = snap_up(apron_bottom + GAP)
		taxiway_top = snap_up(apron_bottom + GAP / 2)
		for index in band:
			layout.lanes.append(top - GAP / 2)
	for index in bands[-1]:
		layout.lanes[index] = taxiway_top + TAXIWAY_HEIGHT / 2
	layout.apron = Rect2i(0, 0, width_needed, taxiway_top)
	var paved := width_needed - RUNWAY_INSET
	layout.taxiway = Rect2i(0, taxiway_top, paved, TAXIWAY_HEIGHT)
	layout.runway = Rect2i(0, taxiway_top + TAXIWAY_HEIGHT + GAP, paved, RUNWAY_HEIGHT)
	var east := paved - MARGIN - PLANE_SIZE.x
	for index in view.holding.size():
		layout.holding.append(Vector2i(east - index * HOLDING_SPACING, taxiway_top + (TAXIWAY_HEIGHT - PLANE_SIZE.y) / 2))
	for index in view.runway.size():
		layout.runway_slots.append(Vector2i(east - RUNWAY_LEAD - index * RUNWAY_SPACING, layout.runway.position.y + (RUNWAY_HEIGHT - PLANE_SIZE.y) / 2))
	layout.size = Vector2i(width_needed, layout.runway.end.y + MARGIN)
	return layout


static func snap_up(length: int) -> int:
	return ceili(length / float(TILE)) * TILE


func entry() -> Rect2i:
	return Rect2i(taxiway.end.x - ENTRY_WIDTH, taxiway.end.y, ENTRY_WIDTH, runway.position.y - taxiway.end.y)


func _place_hangar(hangar: AirfieldView.HangarView, x: int, top: int, width: int, stands_top: int) -> int:
	var hangar_rect := Rect2i(Vector2i(x + (width - HANGAR_SIZE.x) / 2, top), HANGAR_SIZE)
	hangars.append(hangar_rect)
	var others := _others(hangar)
	var origins: Array[Vector2i] = []
	hangar_stands.append(origins)
	var spots: Array[Vector2i] = []
	hangar_parking.append(spots)
	for stand in hangar.stands:
		if stand.is_main:
			planes[stand.key] = hangar_rect.position + Vector2i((HANGAR_SIZE.x - PLANE_SIZE.x) / 2, HANGAR_SIZE.y - PLANE_SIZE.y)
	for stand_index in others.size():
		var cell := Vector2i(stand_index % STANDS_PER_ROW, stand_index / STANDS_PER_ROW)
		var origin := Vector2i(x, stands_top) + cell * STAND_SIZE
		stands[others[stand_index].key] = origin
		origins.append(origin)
		planes[others[stand_index].key] = origin + Vector2i((STAND_SIZE.x - PLANE_SIZE.x) / 2, 0)
	var parking_top := stands_top + ceili(others.size() / float(STANDS_PER_ROW)) * STAND_SIZE.y
	var per_row := maxi(1, (width - PLANE_SIZE.x) / PARKING_PITCH.x + 1)
	for parked_index in hangar.parked.size():
		var cell := Vector2i(parked_index % per_row, parked_index / per_row)
		spots.append(Vector2i(x, parking_top) + cell * PARKING_PITCH)
		planes[hangar.parked[parked_index].key] = spots[-1]
	var parking_rows := ceili(hangar.parked.size() / float(per_row))
	if parking_rows == 0:
		return parking_top
	return parking_top + (parking_rows - 1) * PARKING_PITCH.y + PLANE_SIZE.y


static func _bands(widths: Array[int]) -> Array:
	var bands: Array = []
	var current: Array[int] = []
	var used := MARGIN + TOWER_SIZE.x + GAP
	for index in widths.size():
		if not current.is_empty() and used + widths[index] > MAX_BAND_WIDTH:
			bands.append(current)
			current = []
			used = MARGIN + TOWER_SIZE.x + GAP
		current.append(index)
		used += widths[index] + GAP
	bands.append(current)
	return bands


static func scale_for(airfield_size: Vector2i, window: Vector2i, screen_scale: float = 1.0) -> float:
	var largest := maxi(1, roundi(MAX_SCALE * maxf(screen_scale, 1.0)))
	for step in range(largest * SCALE_STEPS, SCALE_STEPS, -1):
		var candidate := step / float(SCALE_STEPS)
		if airfield_size.x * candidate <= window.x and airfield_size.y * candidate <= window.y:
			return candidate
	return 1.0


static func _others(hangar: AirfieldView.HangarView) -> Array[AirfieldView.StandView]:
	var others: Array[AirfieldView.StandView] = []
	for stand in hangar.stands:
		if not stand.is_main:
			others.append(stand)
	return others
