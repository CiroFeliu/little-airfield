class_name Trip
extends RefCounted

const RAMP := 0.8

var points: PackedVector2Array
var length := 0.0
var seconds := 0.0
var clock := 0.0
var from_door := false
var to_door := false
var _reach: PackedFloat32Array


func _init(along: PackedVector2Array, pace: float, longest: float) -> void:
	points = along
	_reach = PackedFloat32Array([0.0])
	for index in range(1, points.size()):
		length += points[index - 1].distance_to(points[index])
		_reach.append(length)
	seconds = minf(length / pace + RAMP, longest) if length > 0.0 else 0.0


func advance(delta: float) -> void:
	clock = minf(clock + delta, seconds)


func is_over() -> bool:
	return clock >= seconds


func travelled() -> float:
	if is_over():
		return length
	var ramp := minf(RAMP, seconds / 2.0)
	var cruise := length / (seconds - ramp)
	if clock < ramp:
		return cruise * clock * clock / (2.0 * ramp)
	if clock > seconds - ramp:
		return length - cruise * (seconds - clock) * (seconds - clock) / (2.0 * ramp)
	return cruise * (clock - ramp / 2.0)


func position() -> Vector2:
	var done := travelled()
	var index := _segment(done)
	if index >= points.size() - 1:
		return points[-1]
	return points[index].move_toward(points[index + 1], done - _reach[index])


func heading(otherwise: String) -> String:
	var index := mini(_segment(travelled()), points.size() - 2)
	if index < 0:
		return otherwise
	var step := points[index + 1] - points[index]
	return otherwise if step.is_zero_approx() else heading_of(step)


func move(by: Vector2) -> void:
	for index in points.size():
		points[index] += by


func _segment(done: float) -> int:
	return clampi(_reach.bsearch(done, false) - 1, 0, maxi(points.size() - 1, 0))


static func heading_of(step: Vector2) -> String:
	if absf(step.x) >= absf(step.y):
		return "east" if step.x > 0.0 else "west"
	return "south" if step.y > 0.0 else "north"
