class_name Trail
extends RefCounted
## Navigation is advisory. The actual player is a free-moving physics body.
## Rebuild just the requested path, and only after leaving the current sample.
const MAP := preload("res://assets/terrain/chart_index.png")
const SCALE := 8
const OFFSET := Vector2(4, 4)
const VISITS := [
	Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1),
]
var _graph := AStar2D.new()
var _from := -1
var _to := -1
var _points := PackedVector2Array()


func _init() -> void:
	# The light region of the index chart is the same land mask that produced
	# the collision segments. Keep one sample away from the edge of the coast.
	var art := MAP.get_image()
	var width := art.get_width()
	var land := BitMap.new()
	land.create(art.get_size())
	for y in art.get_height():
		for x in width:
			if art.get_pixel(x, y).r > 0.15:
				land.set_bit(x, y, true)
	land.grow_mask(-1, Rect2i(Vector2i.ZERO, art.get_size()))
	_graph.reserve_space(land.get_true_bit_count())
	for y in range(1, art.get_height() - 1):
		for x in range(1, width - 1):
			if not land.get_bit(x, y):
				continue
			var id := x + y * width
			_graph.add_point(id, Vector2(x, y) * SCALE + OFFSET)
			for v in VISITS:
				if not land.get_bit(x + v.x, y + v.y):
					continue
				if not land.get_bit(x + v.x, y) or not land.get_bit(x, y + v.y):
					continue
				_graph.connect_points(id, id + v.x + v.y * width)
	for i in range(0, Basin.SPRINGS.size(), 2):
		var a := _graph.get_closest_point(Basin.SPRINGS[i])
		var b := _graph.get_closest_point(Basin.SPRINGS[i + 1])
		_graph.connect_points(a, b)


func route(at: Vector2, goal: Vector2) -> PackedVector2Array:
	var start := _graph.get_closest_point(at)
	var finish := _graph.get_closest_point(goal)
	if start != _from or finish != _to:
		_from = start
		_to = finish
		_points = _graph.get_point_path(start, finish)
	return _points
