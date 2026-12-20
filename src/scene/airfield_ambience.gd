class_name AirfieldAmbience
extends RefCounted

const CLOUD_SECONDS := 120.0
const CLOUD_FADE := 8.0
const CLOUD_OPACITY := 0.45
const CLOUD_MARGIN := 260.0
const CAT_PACE := 12.0
const CAT_STRIDE := 3.0
const CAT_SPOTS: Array[float] = [0.45, 0.58, 0.7, 0.82]
const CAT_OFF_APRON := 14.0
const BEACON_SECONDS := 2.4
const BEACON_LIT := 0.4
const BREEZE := 1.5
const GUST := 3.0

var _sky := RandomNumberGenerator.new()
var _cat := RandomNumberGenerator.new()
var _wind := RandomNumberGenerator.new()
var _elapsed := 0.0
var _cloud_from := 0.0
var _cloud_offset := 0.0
var _cat_walks_at := 0.0
var _cat_spot := 0
var _cat_next := 1
var _wind_from := 0.0
var _wind_until := 0.0
var _wind_turns := 0.0
var _wind_pace := BREEZE


func _init(seed_number: int) -> void:
	_sky.seed = seed_number
	_cat.seed = seed_number + 1
	_wind.seed = seed_number + 2
	_cloud_from = _sky.randf_range(4.0, 12.0)
	_cloud_offset = _sky.randf_range(-0.25, 0.25)
	_cat_spot = _cat.randi_range(0, CAT_SPOTS.size() - 1)
	_cat_walks_at = _cat.randf_range(15.0, 40.0)
	_plan_cat()
	_wind_until = _wind.randf_range(6.0, 14.0)


func advance(elapsed: float, layout: AirfieldLayout) -> void:
	_elapsed = elapsed
	while _elapsed >= _cloud_from + CLOUD_SECONDS:
		_cloud_from += CLOUD_SECONDS + _sky.randf_range(60.0, 180.0)
		_cloud_offset = _sky.randf_range(-0.25, 0.25)
	while _elapsed >= _cat_walks_at + _cat_walk_seconds(layout):
		_cat_walks_at += _cat_walk_seconds(layout) + _cat.randf_range(150.0, 270.0)
		_cat_spot = _cat_next
		_plan_cat()
	while _elapsed >= _wind_until:
		_wind_turns += (_wind_until - _wind_from) * _wind_pace
		_wind_from = _wind_until
		_wind_pace = BREEZE if _wind_pace == GUST else GUST
		_wind_until += _wind.randf_range(6.0, 18.0)


func windsock_frame() -> int:
	return int(_wind_turns + (_elapsed - _wind_from) * _wind_pace) % 4


func beacon_frame() -> int:
	return 1 if fmod(_elapsed, BEACON_SECONDS) < BEACON_LIT else 0


func cloud_is_out() -> bool:
	return _elapsed >= _cloud_from


func cloud_ground(layout: AirfieldLayout) -> Vector2:
	var centre := Vector2(layout.size) / 2.0
	var reach := (layout.size.x + layout.size.y) / 4.0 + CLOUD_MARGIN
	var across := lerpf(-reach, reach, (_elapsed - _cloud_from) / CLOUD_SECONDS)
	var down := _cloud_offset * (layout.size.x + layout.size.y) / 2.0
	return centre + Vector2(across, -across) + Vector2(down, down)


func cloud_opacity() -> float:
	var since := _elapsed - _cloud_from
	return CLOUD_OPACITY * clampf(minf(since, CLOUD_SECONDS - since) / CLOUD_FADE, 0.0, 1.0)


func cat_is_walking() -> bool:
	return _elapsed >= _cat_walks_at


func cat_goes_up() -> bool:
	return CAT_SPOTS[_cat_next] < CAT_SPOTS[_cat_spot]


func cat_frame() -> int:
	return int((_elapsed - _cat_walks_at) * CAT_PACE / CAT_STRIDE) % 4


func cat_ground(layout: AirfieldLayout) -> Vector2:
	var from := _spot(_cat_spot, layout)
	if not cat_is_walking():
		return from
	return from.move_toward(_spot(_cat_next, layout), (_elapsed - _cat_walks_at) * CAT_PACE)


func _plan_cat() -> void:
	_cat_next = (_cat_spot + _cat.randi_range(1, CAT_SPOTS.size() - 1)) % CAT_SPOTS.size()


func _cat_walk_seconds(layout: AirfieldLayout) -> float:
	return _spot(_cat_spot, layout).distance_to(_spot(_cat_next, layout)) / CAT_PACE


static func _spot(index: int, layout: AirfieldLayout) -> Vector2:
	return Vector2(layout.apron.end.x + CAT_OFF_APRON, layout.apron.size.y * CAT_SPOTS[index])
