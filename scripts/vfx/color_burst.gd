class_name ColorBurst
extends Node2D
## Pixels of released color flying out of a defeated enemy.

const LIFE := 0.45

var color := PaletteLib.RED_HOT
var _t := 0.0
var _dirs: Array[Vector2] = []


func _ready() -> void:
	for i in 10:
		_dirs.append(Vector2.RIGHT.rotated(TAU * i / 10.0 + randf_range(-0.2, 0.2)) * randf_range(40.0, 70.0))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var size := 2.0 if _t < LIFE * 0.5 else 1.0
	for d in _dirs:
		var p := (d * _t).round()
		draw_rect(Rect2(p, Vector2(size, size)), color)
