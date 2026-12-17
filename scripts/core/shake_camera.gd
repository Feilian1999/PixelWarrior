class_name ShakeCamera
extends Camera2D
## Fixed room camera with trauma-based shake, snapped to whole pixels.

var trauma := 0.0


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	trauma = maxf(trauma - delta * 2.5, 0.0)
	var s := trauma * trauma * 5.0
	offset = Vector2(roundf(randf_range(-s, s)), roundf(randf_range(-s, s)))
