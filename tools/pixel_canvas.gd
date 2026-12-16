extends RefCounted

const CLEAR := "."
const PALETTE := {
	"0": "1a1c2c",
	"1": "5d275d",
	"2": "b13e53",
	"3": "ef7d57",
	"4": "ffcd75",
	"5": "a7f070",
	"6": "38b764",
	"7": "257179",
	"8": "29366f",
	"9": "3b5dc9",
	"a": "41a6f6",
	"b": "73eff7",
	"c": "f4f4f4",
	"d": "94b0c2",
	"e": "566c86",
	"f": "333c57",
}

var width: int
var height: int
var _cells: PackedStringArray


func _init(canvas_width: int, canvas_height: int) -> void:
	width = canvas_width
	height = canvas_height
	_cells.resize(width * height)
	_cells.fill(CLEAR)


func copy() -> RefCounted:
	var twin: RefCounted = get_script().new(width, height)
	twin._cells = _cells.duplicate()
	return twin


func at(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= width or y >= height:
		return CLEAR
	return _cells[y * width + x]


func put(x: int, y: int, colour: String) -> void:
	if x < 0 or y < 0 or x >= width or y >= height:
		return
	assert(colour == CLEAR or PALETTE.has(colour), "unknown colour %s" % colour)
	_cells[y * width + x] = colour


func paste(rows: Array, left: int = 0, top: int = 0) -> void:
	for row_index in rows.size():
		var row: String = rows[row_index]
		assert(row.length() == rows[0].length(), "row %d of a matrix has the wrong width" % row_index)
		for column in row.length():
			var colour := row[column]
			if colour != CLEAR:
				put(left + column, top + row_index, colour)


func rect(left: int, top: int, rect_width: int, rect_height: int, colour: String) -> void:
	for y in range(top, top + rect_height):
		for x in range(left, left + rect_width):
			put(x, y, colour)


func mirrored_rect(left: int, top: int, rect_width: int, rect_height: int, colour: String) -> void:
	rect(left, top, rect_width, rect_height, colour)
	rect(width - left - rect_width, top, rect_width, rect_height, colour)


func line(x0: int, y0: int, x1: int, y1: int, colour: String) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var step_x := 1 if x0 < x1 else -1
	var step_y := 1 if y0 < y1 else -1
	var error := dx + dy
	var x := x0
	var y := y0
	while true:
		put(x, y, colour)
		if x == x1 and y == y1:
			return
		var doubled := 2 * error
		if doubled >= dy:
			error += dy
			x += step_x
		if doubled <= dx:
			error += dx
			y += step_y


func disc(centre_x: int, centre_y: int, radius: int, colour: String) -> void:
	for y in range(centre_y - radius, centre_y + radius + 1):
		for x in range(centre_x - radius, centre_x + radius + 1):
			var dx := x - centre_x
			var dy := y - centre_y
			if dx * dx + dy * dy <= radius * radius + radius:
				put(x, y, colour)


func outline(colour: String = "0") -> void:
	var edges: Array[Vector2i] = []
	for y in height:
		for x in width:
			if at(x, y) != CLEAR:
				continue
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if at(x + offset.x, y + offset.y) != CLEAR:
					edges.append(Vector2i(x, y))
					break
	for edge in edges:
		put(edge.x, edge.y, colour)


func silhouette(colour: String) -> RefCounted:
	var shadow: RefCounted = get_script().new(width, height)
	for y in height:
		for x in width:
			if at(x, y) != CLEAR:
				shadow.put(x, y, colour)
	return shadow


func to_image() -> Image:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var colour := at(x, y)
			if colour == CLEAR:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				image.set_pixel(x, y, Color.html(PALETTE[colour]))
	return image


static func strip(frames: Array) -> Image:
	var first: RefCounted = frames[0]
	var image := Image.create_empty(first.width * frames.size(), first.height, false, Image.FORMAT_RGBA8)
	for index in frames.size():
		var frame: RefCounted = frames[index]
		image.blit_rect(frame.to_image(), Rect2i(0, 0, frame.width, frame.height), Vector2i(index * frame.width, 0))
	return image
