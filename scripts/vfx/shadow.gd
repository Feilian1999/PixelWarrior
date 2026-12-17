class_name Shadow
extends Node2D
## Flat pixel ellipse under a character's feet.

var half_width := 6


func _init(w := 6) -> void:
	half_width = w
	show_behind_parent = true


func _draw() -> void:
	var w := half_width
	draw_rect(Rect2(-w + 1, -2, w * 2 - 2, 3), PaletteLib.SHADOW)
	draw_rect(Rect2(-w, -1, w * 2, 1), PaletteLib.SHADOW)
