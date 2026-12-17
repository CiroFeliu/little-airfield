class_name GroundMarkings
extends RefCounted

const YELLOW := Color("eebd4c")
const WHITE := Color("fff6da")
const CASING := Color("a67c70")
const LINE_WIDTH := 2.5
const CASING_WIDTH := 4.5
const TURN := 18.0
const STOP_BAR := 9.0
const SIDE_LANE := 40
const LATERAL := 62
const KEY_LENGTH := 22.0
const KEY_WIDTH := 6.0
const KEY_PITCH := 10.0
const KEYS_PER_SIDE := 3
const RUNWAY_NUMBER := "27"
const NUMBER_SCALE := 3.0
const WEAR := 7

var texture: ImageTexture
var _drawn_for := 0


static func lead_lines(layout: AirfieldLayout) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var taxi := layout.taxiway.position.y + layout.taxiway.size.y / 2.0
	for index in layout.hangars.size():
		var hangar := layout.hangars[index]
		var door := Vector2(hangar.position.x + hangar.size.x / 2.0, hangar.end.y)
		var lane: float = layout.lanes[index]
		if lane < taxi:
			lines.append(_rounded([door, Vector2(door.x, lane), Vector2(SIDE_LANE, lane), Vector2(SIDE_LANE, taxi), Vector2(SIDE_LANE + TURN * 2.0, taxi)]))
		else:
			var sides: Array[float] = [-1.0]
			if door.x + TURN * 2.0 < layout.entry().position.x:
				sides.append(1.0)
			for side in sides:
				lines.append(_rounded([door, Vector2(door.x, taxi), Vector2(door.x + side * TURN * 2.0, taxi)]))
		for origin: Vector2i in layout.hangar_stands[index]:
			var nose := Vector2(origin) + Vector2(AirfieldLayout.STAND_SIZE.x / 2.0, AirfieldLayout.PLANE_SIZE.y + 4)
			var lateral := origin.y + LATERAL
			lines.append(_rounded([nose, Vector2(nose.x, lateral), Vector2(door.x, lateral), Vector2(door.x, lateral + TURN)]))
			lines.append(PackedVector2Array([nose - Vector2(STOP_BAR, 0), nose + Vector2(STOP_BAR, 0)]))
	var entry := layout.entry()
	var middle := entry.position.x + entry.size.x / 2.0
	lines.append(_rounded([Vector2(entry.position.x - TURN, taxi), Vector2(middle, taxi), Vector2(middle, entry.position.y)]))
	return lines


static func _rounded(corners: Array[Vector2]) -> PackedVector2Array:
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


func update(layout: AirfieldLayout) -> void:
	var lines := lead_lines(layout)
	var wanted := hash([lines, layout.size, layout.runway, layout.taxiway])
	if texture != null and wanted == _drawn_for:
		return
	_drawn_for = wanted
	texture = ImageTexture.create_from_image(paint(layout, lines))


func draw(canvas: CanvasItem, layout: AirfieldLayout, lettering: Lettering, offset: Vector2) -> void:
	canvas.draw_texture(texture, -offset)
	var centre := Vector2(layout.runway.end.x - KEY_LENGTH - 28.0, layout.runway.position.y + layout.runway.size.y / 2.0)
	var across := Iso.project(Vector2.UP) * NUMBER_SCALE
	var along := Iso.project(Vector2.RIGHT) * NUMBER_SCALE
	var width := lettering.measure(RUNWAY_NUMBER)
	var start := Iso.origin(layout.size) + Iso.project(centre) - across * width / 2.0 - along * lettering.height / 2.0
	lettering.write_on(canvas, RUNWAY_NUMBER, Transform2D(across, along, start - offset), WHITE)


static func paint(layout: AirfieldLayout, lines: Array[PackedVector2Array]) -> Image:
	var extent := Iso.size(layout.size)
	var image := Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGBA8)
	var origin := Iso.origin(layout.size)
	for line in lines:
		_stroke(image, origin, line, CASING_WIDTH, CASING, Rect2(layout.apron))
	for line in lines:
		_stroke(image, origin, line, LINE_WIDTH, YELLOW, Rect2())
	_hold_short(image, origin, layout.entry())
	_threshold(image, origin, layout.runway)
	return image


static func _hold_short(image: Image, origin: Vector2, entry: Rect2i) -> void:
	for row in 2:
		_fill(image, origin, Rect2(entry.position.x + 2, entry.position.y + 1 + row * 5, entry.size.x - 4, 2), YELLOW)
	for dash in range(entry.position.x + 2, entry.end.x - 4, 9):
		_fill(image, origin, Rect2(dash, entry.position.y + 11, 6, 2), YELLOW)


static func _threshold(image: Image, origin: Vector2, runway: Rect2i) -> void:
	var middle := runway.position.y + runway.size.y / 2.0
	for index in KEYS_PER_SIDE:
		for side: float in [-1.0, 1.0]:
			var centre := middle + side * (KEY_PITCH * (index + 0.5) + 1.0)
			_fill(image, origin, Rect2(runway.end.x - KEY_LENGTH - 5.0, centre - KEY_WIDTH / 2.0, KEY_LENGTH, KEY_WIDTH), WHITE)


static func _stroke(image: Image, origin: Vector2, line: PackedVector2Array, width: float, colour: Color, clip: Rect2) -> void:
	for index in line.size() - 1:
		var along := line[index + 1] - line[index]
		if along.is_zero_approx():
			continue
		var side := along.normalized().orthogonal()
		for step in ceili(along.length() * 2.0) + 1:
			var point := line[index] + along.normalized() * minf(step / 2.0, along.length())
			for across in int(width * 2.0) + 1:
				var at := point + side * (across / 2.0 - width / 2.0)
				if not clip.has_area() or clip.has_point(at):
					_dot(image, origin, at, colour)


static func _fill(image: Image, origin: Vector2, area: Rect2, colour: Color) -> void:
	for row in int(area.size.y * 2.0):
		for column in int(area.size.x * 2.0):
			_dot(image, origin, area.position + Vector2(column + 0.5, row + 0.5) / 2.0, colour)


static func _dot(image: Image, origin: Vector2, ground: Vector2, colour: Color) -> void:
	var at := Vector2i((origin + Iso.project(ground)).floor())
	if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) and absi(hash(at)) % 100 >= WEAR:
		image.set_pixelv(at, colour)
