class_name VesperArt
## All three atlases have a one-pixel registration margin around each frame.
const MASK := preload("res://assets/sprites/titans/unseen_index.png")
const HAND := preload("res://assets/sprites/titans/grasp_index.png")
const RELICS := preload("res://assets/sprites/titans/relic_vesper_index.png")
const GEMS := [Vector2(-31, -20), Vector2(-15, -25), Vector2(1, -26), Vector2(17, -23)]


static func piece(texture: Texture2D, frame: int, saturation := 1.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.material = PaletteLib.make("vesper", false, saturation)
	Titan.set_frame(sprite, frame)
	return sprite


static func jewel(layer: Node2D, center: Vector2, hue: int, h: int) -> void:
	var color := PaletteLib.tint(hue)
	var w := roundi(h * 0.64)
	var c := center.round()
	for y in range(-h, h+1):
		var span := roundi(w * (1.0 - absf(float(y) / h)))
		layer.draw_rect(Rect2(c.x-span-1, c.y+y, span*2+3, 1), PaletteLib.INK)
		layer.draw_rect(Rect2(c.x-span, c.y+y, span*2+1, 1), color)
		if span > 0:
			layer.draw_rect(Rect2(c.x-span if y < 0 else c.x, c.y+y, span, 1),
				PaletteLib.WHITE if y < 0 else PaletteLib.shade(hue))


## Clip the repeating artwork to the banks of the bridge or the oval floor.
## The middle 60 pixels of every pose join at the same water level.
static func current(layer: RelicLayer, side: int, tick: int, y: float, extent: float) -> void:
	var edge := roundi(extent)
	var blocks := ceili(edge / 60.0)
	for i in range(-blocks, blocks):
		var x := 60 * i
		var left := maxi(x, -edge)
		var width := mini(x + 60, edge) - left
		var column := 4 * side + posmod(tick + i, 4)
		var tile := Rect2(64 * column + 2 + left - x, 65, width, 62)
		var strip := Rect2(left, roundf(y) - 31, width, 62)
		layer.draw_texture_rect_region(layer.texture, strip, tile)


static func chain(layer: Node2D, start: Vector2, end: Vector2, sag: float) -> void:
	var count := maxi(1, ceili(start.distance_to(end) / 6.0))
	var last := start.round()
	for j in range(1, count+1):
		var f := float(j) / count
		var p := (start.lerp(end, f) + Vector2(0, sag * sin(PI*f))).round()
		layer.draw_line(last, p, PaletteLib.INK, 5)
		layer.draw_line(last, p, PaletteLib.STONE_LIGHT if j%2 else PaletteLib.FIRE, 2)
		layer.draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), PaletteLib.SOOT)
		last = p
