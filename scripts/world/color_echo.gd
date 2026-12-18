class_name ColorEcho
extends Node2D
## One imprint per traveller. Its silhouette belongs to the world just left.
const LIFETIME := 2.1
var remaining := 0.0
var gray := false
var _figure := Sprite2D.new()
var _ink := PaletteLib.make("dream")


func _ready() -> void:
	_figure.texture = Player.SHEET
	_figure.material = _ink
	_figure.region_enabled = true
	_figure.offset = Vector2(0, -16)
	add_child(_figure)
	erase()


func capture(hero: Player) -> void:
	position = hero.position
	gray = Run.faded
	remaining = LIFETIME
	_figure.region_rect = hero.sprite.region_rect
	_figure.flip_h = hero.sprite.flip_h
	_ink.set_shader_parameter("flash", 0.82)
	_ink.set_shader_parameter("flash_color", PaletteLib.INK if gray else PaletteLib.WHITE)
	visible = true
	Fx.sound(self, "ebb" if not gray else "flow")
	queue_redraw()


func erase() -> void:
	remaining = 0
	visible = false


func matches(want_gray: bool, at: Vector2, radius: float) -> bool:
	return remaining > 0 and gray == want_gray and position.distance_to(at) <= radius


func _physics_process(delta: float) -> void:
	if remaining <= 0:
		return
	remaining -= delta
	if remaining <= 0:
		erase()
	queue_redraw()


func _draw() -> void:
	var col := PaletteLib.WHITE if gray else PaletteLib.JADE
	var age := LIFETIME - remaining
	var width := 5 + roundi(10 * remaining / LIFETIME)
	for i in 3:
		var offset := fmod(age * 14 + i * 4, 12.0)
		var w := roundi(width * (1.0 - offset / 19.0))
		draw_rect(Rect2(-w, roundf(offset) - 4, w * 2, 1), col)
	for i in 8:
		var y := -fmod(age * 15 + i * 11, 33.0)
		var x := (9 + i % 3) * (1 if i % 2 else -1)
		draw_rect(Rect2(x, roundf(y), 2, 2), col)
	if not gray:
		for i in 4:
			draw_rect(Rect2(-9 + 5*i, -3, 4, 2), PaletteLib.tint(i))
