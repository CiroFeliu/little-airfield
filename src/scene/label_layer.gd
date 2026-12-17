class_name LabelLayer
extends Node2D

const WIDEST := 240
const MOST_LINES := 3
const MARGIN := 3
const GAP := 2
const LINE_GAP := 4
const EDGE := 1
const PADDING := Vector2(5, 5)
const HOLE := Vector2(2, 2)
const HOLE_ROOM := 5

var lettering: Lettering
var _labels: Array[Dictionary] = []
var _origin := Vector2.ZERO
var _scale := 1.0
var _window := Vector2.ZERO
var _pixel := 1


func _ready() -> void:
	top_level = true


func show_labels(labels: Array[Dictionary], origin: Vector2, scale_factor: float, window: Vector2, pixel: int) -> void:
	if labels == _labels and origin == _origin and scale_factor == _scale and window == _window and pixel == _pixel:
		return
	_labels = labels
	_origin = origin
	_scale = scale_factor
	_window = window
	_pixel = pixel
	queue_redraw()


func shown() -> Array[Dictionary]:
	return _labels


func tags() -> Array[Dictionary]:
	var tags: Array[Dictionary] = []
	for label in _labels:
		var lines := _wrapped(label["lines"])
		if lines.is_empty():
			continue
		var size := size_of(lines) * _pixel
		var margin := MARGIN * _pixel
		var at := Vector2(margin, maxf(margin, _window.y - size.y - margin))
		if label.has("anchor"):
			var anchor: Rect2 = label["anchor"]
			at = place(Rect2(_origin + anchor.position * _scale, anchor.size * _scale), size, _window, _pixel)
		else:
			at.y = maxf(margin, _clear_of(tags, Rect2(at, size)))
		tags.append({"rect": Rect2(at, size), "lines": lines, "ink": label["ink"]})
	return tags


func _clear_of(tags: Array[Dictionary], rect: Rect2) -> float:
	var from_the_bottom := tags.duplicate()
	from_the_bottom.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rect"].end.y > b["rect"].end.y)
	for other: Dictionary in from_the_bottom:
		if other["rect"].intersects(rect):
			rect.position.y = other["rect"].position.y - rect.size.y - GAP * _pixel
	return rect.position.y


func size_of(lines: Array[String]) -> Vector2:
	var widest := 0
	for line in lines:
		widest = maxi(widest, lettering.measure(line))
	var height := lines.size() * (lettering.height + LINE_GAP) - LINE_GAP
	return Vector2(widest + HOLE_ROOM, height) + PADDING * 2.0


static func place(anchor: Rect2, size: Vector2, window: Vector2, pixel: int) -> Vector2:
	var seen_from := clampf(anchor.position.x, 0.0, window.x)
	var seen_to := clampf(anchor.end.x, 0.0, window.x)
	var at := Vector2((seen_from + seen_to - size.x) / 2.0, anchor.position.y - size.y - GAP * pixel)
	if at.y < MARGIN * pixel:
		var below := anchor.end.y + GAP * pixel
		at.y = below if below + size.y + MARGIN * pixel <= window.y else 0.0
	var nearest := Vector2.ONE * MARGIN * pixel
	return at.min(window - size - nearest).max(nearest).round()


func _wrapped(lines: Array) -> Array[String]:
	var room := mini(WIDEST, int(_window.x / _pixel) - MARGIN * 2 - int(PADDING.x) * 2 - HOLE_ROOM)
	var wrapped: Array[String] = []
	for line: String in lines:
		wrapped.append_array(lettering.wrap(line, room, MOST_LINES))
	return wrapped


func _draw() -> void:
	for tag in tags():
		_draw_tag(tag)


func _draw_tag(tag: Dictionary) -> void:
	var rect: Rect2 = tag["rect"]
	var size := rect.size / _pixel
	draw_set_transform(rect.position, 0.0, Vector2.ONE * _pixel)
	_draw_card(Rect2(Vector2.ZERO, size), Palette.INK)
	_draw_card(Rect2(Vector2.ZERO, size).grow(-EDGE), Palette.CREAM)
	draw_rect(Rect2(Vector2(PADDING.x - 1, floorf((size.y - HOLE.y) / 2.0)), HOLE), Palette.INK)
	var at := PADDING + Vector2(HOLE_ROOM, 0)
	for line: String in tag["lines"]:
		lettering.write_on(self, line, Transform2D(0.0, Vector2.ONE * _pixel, 0.0, rect.position + at * _pixel), tag["ink"])
		at.y += lettering.height + LINE_GAP


func _draw_card(rect: Rect2, colour: Color) -> void:
	draw_rect(rect.grow_individual(-1, 0, -1, 0), colour)
	draw_rect(rect.grow_individual(0, -1, 0, -1), colour)
