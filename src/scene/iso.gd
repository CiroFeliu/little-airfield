class_name Iso
extends RefCounted

const TOP_PADDING := 112


static func project(point: Vector2) -> Vector2:
	return Vector2(point.x - point.y, (point.x + point.y) * 0.5)


static func depth(point: Vector2) -> float:
	return point.x + point.y


static func origin(flat_size: Vector2i) -> Vector2:
	return Vector2(flat_size.y, TOP_PADDING)


static func size(flat_size: Vector2i) -> Vector2i:
	return Vector2i(flat_size.x + flat_size.y, (flat_size.x + flat_size.y) / 2 + TOP_PADDING)


static func anchor_offset(frame: Vector2i, footprint: Vector2i) -> Vector2:
	return Vector2(-frame.x / 2.0, -(frame.y - (footprint.x + footprint.y) / 4.0)).round()
