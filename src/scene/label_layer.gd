class_name LabelLayer
extends Node2D

const OUTLINE := 4

var _labels: Array[Dictionary] = []
var _origin := Vector2.ZERO
var _scale := 1.0
var _font: Font


func _ready() -> void:
	top_level = true
	_font = ThemeDB.fallback_font


func show_labels(labels: Array[Dictionary], origin: Vector2, scale_factor: float) -> void:
	if labels == _labels and origin == _origin and scale_factor == _scale:
		return
	_labels = labels
	_origin = origin
	_scale = scale_factor
	queue_redraw()


func shown() -> Array[Dictionary]:
	return _labels


func _draw() -> void:
	for label in _labels:
		var size := int(label["size"] * _scale)
		var max_width: float = label["max_width"] * _scale
		var text := fit(_font, label["text"], size, max_width)
		var at: Vector2 = (_origin + label["at"] * _scale).round()
		draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(OUTLINE * _scale / 3.0) + 2, Palette.INK)
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, label["color"])


static func fit(font: Font, text: String, size: int, max_width: float) -> String:
	if max_width <= 0.0 or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return text
	var cut := text
	while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		cut = cut.left(cut.length() - 1)
	return cut + "…"
