class_name Hud
extends CanvasLayer
## Top bar (hearts, color levels, 熾閃 indicator, wave) + centered messages.

const FONT := preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_tw.ttf")
const BAR_H := 14
const HEART := [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]

var hp := 6
var max_hp := 6
var wave_text := ""
var message := ""
var sub_message := ""
var _message_t := 0.0
var _canvas: Control


func _ready() -> void:
	layer = 10
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	Run.colors_changed.connect(_canvas.queue_redraw)


func bind(player: Player, room: Room) -> void:
	player.hp_changed.connect(func(h: int, m: int) -> void:
		hp = h
		max_hp = m
		_canvas.queue_redraw())
	room.wave_started.connect(func(w: int, total: int) -> void:
		wave_text = "第 %d/%d 波" % [w, total]
		show_message("第 %d 波" % w, "", 1.2))


## duration <= 0 keeps the message until replaced.
func show_message(text: String, sub := "", duration := 0.0) -> void:
	message = text
	sub_message = sub
	_message_t = duration
	_canvas.queue_redraw()


func _process(delta: float) -> void:
	if _message_t > 0.0:
		_message_t -= delta
		if _message_t <= 0.0:
			message = ""
			sub_message = ""
			_canvas.queue_redraw()


func _draw_hud() -> void:
	var c := _canvas
	c.draw_rect(Rect2(0, 0, 480, BAR_H), PaletteLib.INK)

	# hearts
	for i in max_hp / 2:
		var fill := clampi(hp - i * 2, 0, 2)   # 0 empty, 1 half, 2 full
		_draw_heart(Vector2(4 + i * 9, 4), fill)

	# colors
	_draw_color_gauge(Vector2(40, 0), "紅", "red")
	_draw_color_gauge(Vector2(84, 0), "黃", "yellow")
	var mix_col := PaletteLib.FIRE if Run.has_mix() else PaletteLib.DIM
	c.draw_string(FONT, Vector2(130, 11), "熾閃", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, mix_col)

	c.draw_string(FONT, Vector2(0, 11), wave_text, HORIZONTAL_ALIGNMENT_RIGHT, 476, 12, PaletteLib.WHITE)

	if message != "":
		_draw_centered(message, 118, 24, PaletteLib.WHITE)
	if sub_message != "":
		_draw_centered(sub_message, 140, 12, PaletteLib.STONE_LIGHT)


func _draw_heart(pos: Vector2, fill: int) -> void:
	for y in HEART.size():
		for x in HEART[y].length():
			if HEART[y][x] != "X":
				continue
			var full: bool = fill == 2 or (fill == 1 and x < 4)
			_canvas.draw_rect(Rect2(pos + Vector2(x, y), Vector2.ONE),
				PaletteLib.RED if full else PaletteLib.RED_DARK)


func _draw_color_gauge(pos: Vector2, label: String, key: String) -> void:
	var cols: Array = PaletteLib.THEME[key]
	var lv := Run.level(key)
	_canvas.draw_string(FONT, pos + Vector2(0, 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cols[1])
	for i in Run.THRESHOLDS.size():
		var r := Rect2(pos + Vector2(14 + i * 6, 3), Vector2(5, 5))
		_canvas.draw_rect(r, cols[1] if i < lv else PaletteLib.SHADOW)
	var w := roundf(17.0 * Run.progress(key))
	_canvas.draw_rect(Rect2(pos + Vector2(14, 10), Vector2(17, 1)), PaletteLib.SHADOW)
	_canvas.draw_rect(Rect2(pos + Vector2(14, 10), Vector2(w, 1)), cols[0])


func _draw_centered(text: String, y: float, size: int, col: Color) -> void:
	# 1px drop shadow keeps text readable on any background
	_canvas.draw_string(FONT, Vector2(1, y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, 480, size, PaletteLib.INK)
	_canvas.draw_string(FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 480, size, col)
