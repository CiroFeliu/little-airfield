class_name PlaneMotion
extends RefCounted

enum Phase { RESTING, TAXIING, TAKING_OFF, PASSING, LANDING, GONE }
enum Errand { NONE, CIRCUIT, DEPARTURE }

const PACE := 40.0
const LONGEST_TAXI := 12.0
const ROLL_SECONDS := 5.0
const TAKE_OFF_SECONDS := 6.5
const CLIMB := 90.0
const LIFT_OFF := 0.4
const PASS_SECONDS := 10.0
const PASS_LIFT := 110.0
const PASS_MARGIN := 420.0
const LANDING_SECONDS := 6.5
const APPROACH := 320.0
const APPROACH_LIFT := 70.0
const TOUCHDOWN := 0.45
const ROLL_OUT := 0.45
const FADE_SECONDS := 1.0
const DOOR_FADE := 24.0
const TURN_SECONDS := 0.2
const HIGH := 14.0
const AROUND: Array[String] = ["north", "east", "south", "west"]

var key := ""
var label := ""
var project := ""
var phase := Phase.RESTING
var errand := Errand.NONE
var position := Vector2.ZERO
var heading := "south"
var lift := 0.0
var opacity := 1.0
var place := Vector2.ZERO
var returning := false
var duty: Array = []
var trip: Trip
var _clock := 0.0
var _turned := TURN_SECONDS


func rest(at: Vector2, facing: String) -> void:
	phase = Phase.RESTING
	errand = Errand.NONE
	returning = false
	trip = null
	place = at
	position = at
	heading = facing
	lift = 0.0
	opacity = 1.0


func taxi(along: PackedVector2Array) -> void:
	phase = Phase.TAXIING
	trip = Trip.new(along, PACE, LONGEST_TAXI)
	lift = 0.0


func begin(next: Phase) -> void:
	phase = next
	trip = null
	_clock = 0.0


func is_flying() -> bool:
	return phase in [Phase.TAKING_OFF, Phase.PASSING, Phase.LANDING]


func is_high() -> bool:
	return lift > HIGH


func is_on_an_errand() -> bool:
	return errand != Errand.NONE or returning


func advance(delta: float, routes: TaxiRoutes) -> bool:
	_clock += delta
	match phase:
		Phase.TAXIING:
			trip.advance(delta)
			position = trip.position()
			_turn_to(trip.heading(heading), delta)
			opacity = _door_opacity()
			return trip.is_over()
		Phase.TAKING_OFF:
			_take_off(routes)
			return _clock >= TAKE_OFF_SECONDS
		Phase.PASSING:
			_pass(routes)
			return _clock >= PASS_SECONDS
		Phase.LANDING:
			_land(routes)
			return _clock >= LANDING_SECONDS
	return false


func face(facing: String, delta: float) -> void:
	_turn_to(facing, delta)


func _take_off(routes: TaxiRoutes) -> void:
	var progress := _clock / ROLL_SECONDS
	position = routes.take_off_start() - Vector2(progress * progress * (routes.layout.size.x + AirfieldLayout.PLANE_SIZE.x), 0.0)
	lift = maxf(0.0, progress - LIFT_OFF) * CLIMB
	heading = "west"
	opacity = clampf((TAKE_OFF_SECONDS - _clock) / FADE_SECONDS, 0.0, 1.0)


func _pass(routes: TaxiRoutes) -> void:
	var across := routes.layout.size.x + PASS_MARGIN * 2.0
	position = Vector2(-PASS_MARGIN + across * _clock / PASS_SECONDS, routes.layout.size.y * 0.5)
	lift = PASS_LIFT
	heading = "east"
	opacity = clampf(minf(_clock, PASS_SECONDS - _clock) / FADE_SECONDS, 0.0, 1.0)


func _land(routes: TaxiRoutes) -> void:
	var progress := minf(_clock / LANDING_SECONDS, 1.0)
	var start := routes.layout.runway.end.x + APPROACH
	var stop := routes.layout.runway.end.x * ROLL_OUT
	position = Vector2(lerpf(start, stop, 1.0 - (1.0 - progress) * (1.0 - progress)), routes.runway_line())
	lift = APPROACH_LIFT * maxf(0.0, 1.0 - progress / TOUCHDOWN)
	heading = "west"
	opacity = clampf(_clock / FADE_SECONDS, 0.0, 1.0)


func _door_opacity() -> float:
	var shown := 1.0
	if trip.from_door:
		shown = minf(shown, trip.travelled() / DOOR_FADE)
	if trip.to_door:
		shown = minf(shown, (trip.length - trip.travelled()) / DOOR_FADE)
	return clampf(shown, 0.0, 1.0)


func _turn_to(wanted: String, delta: float) -> void:
	_turned += delta
	if wanted == heading or _turned < TURN_SECONDS:
		return
	_turned = 0.0
	var from := AROUND.find(heading)
	var quarter_turns := posmod(AROUND.find(wanted) - from, AROUND.size())
	heading = AROUND[(from + 1) % AROUND.size()] if quarter_turns == 2 else wanted
