class_name SpawnMarker
extends Node2D
## Telegraph where an enemy is about to appear.

signal finished

const LIFE := 0.8

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		finished.emit()
		queue_free()
	queue_redraw()


func _draw() -> void:
	var r := 10.0 * (1.0 - _t / LIFE) + 2.0
	var col := PaletteLib.ENEMY_GLOW if fmod(_t * 12.0, 2.0) < 1.0 else PaletteLib.ENEMY_DARK
	draw_arc(Vector2(0, -2), r, 0.0, TAU, 16, col, 1.0, false)
