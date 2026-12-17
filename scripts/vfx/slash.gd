class_name Slash
extends Node2D
## Code-drawn sword arc that sweeps across the attack direction.

const LIFE := 0.14
const RADIUS := 15.0

var dir := Vector2.RIGHT
var color := PaletteLib.RED_HOT
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var p := _t / LIFE
	var a0 := dir.angle() - 1.1
	var a1 := a0 + 2.2 * minf(p * 1.6, 1.0)
	var c := Vector2(0, -9)
	var w := 3.0 if p < 0.6 else 1.0
	draw_arc(c, RADIUS, a0, a1, 12, color, w, false)
	draw_arc(c, RADIUS - 3.0, a0 + 0.3, a1, 10, PaletteLib.WHITE, 1.0, false)
