class_name TaxiRoutes
extends RefCounted

const SIDE_LANE := 40
const LATERAL := 62
const TURN := 18.0
const HALF_PLANE := Vector2(AirfieldLayout.PLANE_SIZE) / 2.0
const MAIN_PLANE_OUT := 44
const CLOSE := 0.5

var layout: AirfieldLayout
var _trunks: Array[PackedVector2Array] = []
var _vacated := {}


func _init(for_layout: AirfieldLayout, vacated: Dictionary = {}) -> void:
	layout = for_layout
	_vacated = vacated
	for index in layout.hangars.size():
		_trunks.append(_trunk(index))


static func taxi_line(of: AirfieldLayout) -> float:
	return of.taxiway.position.y + of.taxiway.size.y / 2.0


static func door(of: AirfieldLayout, hangar: int) -> Vector2:
	var rect := of.hangars[hangar]
	return Vector2(rect.position.x + rect.size.x / 2.0, rect.end.y)


static func door_to_taxiway(of: AirfieldLayout, hangar: int) -> PackedVector2Array:
	var start := door(of, hangar)
	var lane: float = of.lanes[hangar]
	var taxi := taxi_line(of)
	if lane < taxi:
		return PackedVector2Array([start, Vector2(start.x, lane), Vector2(SIDE_LANE, lane), Vector2(SIDE_LANE, taxi)])
	return PackedVector2Array([start, Vector2(start.x, taxi)])


static func stand_to_column(of: AirfieldLayout, hangar: int, origin: Vector2, from_y: float) -> PackedVector2Array:
	var x := origin.x + AirfieldLayout.STAND_SIZE.x / 2.0
	var lateral := minf(origin.y + LATERAL, of.lanes[hangar])
	return PackedVector2Array([Vector2(x, from_y), Vector2(x, lateral), Vector2(door(of, hangar).x, lateral)])


func runway_line() -> float:
	return layout.runway.position.y + layout.runway.size.y / 2.0


func entry_line() -> float:
	return layout.entry().position.x + layout.entry().size.x / 2.0


func take_off_start() -> Vector2:
	return Vector2(layout.runway.end.x - AirfieldLayout.MARGIN - AirfieldLayout.RUNWAY_LEAD - HALF_PLANE.x, runway_line())


func place_of(stand: AirfieldView.StandView, view: AirfieldView) -> Vector2:
	match stand.plane:
		AirfieldView.PlaneState.ON_RUNWAY:
			return Vector2(layout.runway_slots[view.runway.find(stand)]) + HALF_PLANE
		AirfieldView.PlaneState.HOLDING:
			return Vector2(layout.holding[stand.holding_position]) + HALF_PLANE
		AirfieldView.PlaneState.TAKING_OFF:
			return take_off_start()
	return stand_place_of(stand)


func stand_place_of(stand: AirfieldView.StandView) -> Vector2:
	var centre := Vector2(layout.planes.get(stand.key, Vector2i.ZERO)) + HALF_PLANE
	if stand.is_main and stand.plane != AirfieldView.PlaneState.PANELS_OPEN:
		centre.y += MAIN_PLANE_OUT
	return centre


func between(from: Vector2, to: Vector2, hangar: int) -> PackedVector2Array:
	var trunk := _trunks[hangar]
	var out := _spur(from, hangar)
	var back := _spur(to, hangar)
	var leaves := _segment_of(trunk, out[-1])
	var joins := _segment_of(trunk, back[-1])
	var corners := out.duplicate()
	if leaves < joins:
		corners.append_array(trunk.slice(leaves + 1, joins + 1))
	elif leaves > joins:
		var passed := trunk.slice(joins + 1, leaves + 1)
		passed.reverse()
		corners.append_array(passed)
	back.reverse()
	corners.append_array(back)
	return rounded(_without_detours(corners))


func out_of_the_taxiway(from: Vector2) -> PackedVector2Array:
	var corners := PackedVector2Array([from])
	if from.y < layout.entry().position.y:
		corners.append_array([Vector2(from.x, taxi_line(layout)), Vector2(entry_line(), taxi_line(layout))])
	if not _is_on_the_runway(from):
		corners.append(Vector2(entry_line(), runway_line()))
	corners.append(take_off_start())
	return rounded(_without_detours(corners))


func _is_on_the_runway(at: Vector2) -> bool:
	return absf(at.y - runway_line()) < CLOSE or (at.y >= layout.runway.position.y and absf(at.x - entry_line()) > TURN)


func _trunk(hangar: int) -> PackedVector2Array:
	var corners := door_to_taxiway(layout, hangar)
	corners.append(Vector2(entry_line(), taxi_line(layout)))
	corners.append(Vector2(entry_line(), runway_line()))
	corners.append(Vector2(minf(0.0, entry_line() - 1.0), runway_line()))
	return corners


func _spur(from: Vector2, hangar: int) -> PackedVector2Array:
	var trunk := _trunks[hangar]
	var last := trunk.size() - 1
	if from.y > layout.entry().position.y:
		if _is_on_the_runway(from):
			return _join(from, trunk.slice(last - 1))
		if absf(from.x - entry_line()) <= TURN:
			return _join(from, trunk.slice(last - 2))
		var taxi := taxi_line(layout)
		return PackedVector2Array([from, Vector2(from.x, taxi), Vector2(clampf(from.x, trunk[last - 3].x, entry_line()), taxi)])
	if from.y >= layout.taxiway.position.y:
		return _join(from, trunk.slice(last - 3, last))
	for origin: Vector2i in layout.hangar_stands[hangar] + _vacated_by(hangar, "stands"):
		var above_its_line := from - Vector2(origin) - Vector2(AirfieldLayout.STAND_SIZE.x / 2.0, HALF_PLANE.y)
		if absf(above_its_line.x) < CLOSE and above_its_line.y > -CLOSE and above_its_line.y < LATERAL - HALF_PLANE.y - TURN:
			return stand_to_column(layout, hangar, Vector2(origin), from.y)
	if _is_parked(from, hangar):
		var lane: float = layout.lanes[hangar]
		return PackedVector2Array([from, Vector2(from.x, lane), Vector2(door(layout, hangar).x, lane)])
	return _join(from, trunk.slice(0, last - 2))


func _is_parked(from: Vector2, hangar: int) -> bool:
	var corner := Vector2i((from - HALF_PLANE).round())
	return layout.hangar_parking[hangar].has(corner) or _vacated_by(hangar, "parking").has(corner)


func _vacated_by(hangar: int, kind: String) -> Array:
	return _vacated.get(hangar, {}).get(kind, [])


static func _join(from: Vector2, line: PackedVector2Array) -> PackedVector2Array:
	var nearest := line[0]
	for index in line.size() - 1:
		var point := Geometry2D.get_closest_point_to_segment(from, line[index], line[index + 1])
		if from.distance_squared_to(point) < from.distance_squared_to(nearest):
			nearest = point
	return PackedVector2Array([from, Vector2(nearest.x, from.y), nearest])


static func _segment_of(trunk: PackedVector2Array, point: Vector2) -> int:
	for index in trunk.size() - 1:
		if Geometry2D.get_closest_point_to_segment(point, trunk[index], trunk[index + 1]).distance_to(point) < CLOSE:
			return index
	return trunk.size() - 2


static func _without_detours(corners: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for corner in corners:
		while kept.size() > 0:
			if kept[-1].distance_to(corner) < CLOSE:
				break
			if kept.size() < 2 or not _in_line(kept[-2], kept[-1], corner):
				break
			kept.remove_at(kept.size() - 1)
		if kept.is_empty() or kept[-1].distance_to(corner) >= CLOSE:
			kept.append(corner)
	return kept


static func _in_line(a: Vector2, b: Vector2, c: Vector2) -> bool:
	return (absf(a.x - b.x) < CLOSE and absf(b.x - c.x) < CLOSE) or (absf(a.y - b.y) < CLOSE and absf(b.y - c.y) < CLOSE)


static func rounded(corners: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array([corners[0]])
	for index in range(1, corners.size() - 1):
		var before := corners[index - 1]
		var corner := corners[index]
		var after := corners[index + 1]
		var radius := minf(TURN, minf(before.distance_to(corner), corner.distance_to(after)) / 2.0)
		var start := corner.move_toward(before, radius)
		var end := corner.move_toward(after, radius)
		for step in 13:
			var t := step / 12.0
			points.append(start.lerp(corner, t).lerp(corner.lerp(end, t), t))
	points.append(corners[-1])
	return points
