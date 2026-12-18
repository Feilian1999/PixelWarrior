class_name RelicLayer
extends Node2D
## Palette-indexed effects, drawn in encounter space. Reuse the same canvas
## for a whole crest or volley instead of spawning nodes every physics tick.
const ATLAS := [
	preload("res://assets/sprites/titans/relic_ember_index.png"),
	preload("res://assets/sprites/titans/relic_bronze_index.png"),
	preload("res://assets/sprites/titans/relic_tide_index.png"),
	preload("res://assets/sprites/titans/relic_dream_index.png"),
]
var texture: Texture2D


func configure(hue: int, paint: Callable) -> void:
	setup(ATLAS[hue], Crystals.PALETTES[hue], paint)


func setup(sheet: Texture2D, theme: String, paint: Callable) -> void:
	texture = sheet
	material = PaletteLib.make(theme)
	draw.connect(paint)


func stamp(frame: int, at: Vector2, angle := 0.0, size := 1.0) -> void:
	var source := Rect2((frame % 8) * 64 + 1, (frame / 8) * 64 + 1, 62, 62)
	draw_set_transform(at.round(), angle, Vector2.ONE * size)
	draw_texture_rect_region(texture, Rect2(-31, -31, 62, 62), source)
	draw_set_transform(Vector2.ZERO)
