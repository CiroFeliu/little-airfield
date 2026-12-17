class_name MechanicMotion
extends RefCounted

const PACE := 22.0
const LONGEST_WALK := 8.0
const STRIDE := 4.0

var look := AirfieldView.Look.RESTING
var key := ""
var project := ""
var place := Vector2.ZERO
var leaving := false
var left_behind := false
var riding := false
var from_door := false
var trip: Trip


func walk(along: PackedVector2Array) -> void:
	from_door = from_door and (trip == null or opacity() < 1.0)
	trip = Trip.new(along, PACE, LONGEST_WALK)


func is_walking() -> bool:
	return trip != null


func position() -> Vector2:
	return trip.position() if trip != null else place


func heading() -> String:
	return trip.heading("south") if trip != null else "south"


func step() -> int:
	return int(trip.travelled() / STRIDE) % 4


func opacity() -> float:
	if not leaving and not from_door:
		return 1.0
	var shown := trip.length - trip.travelled() if leaving else trip.travelled()
	return clampf(shown / PlaneMotion.DOOR_FADE, 0.0, 1.0)
