extends Node2D
## A moving layer above the static shoreline, below projectiles.
var time := 0.0
var active := -1
var _wind := 0.0

const FALLS := [Vector2(533, 296), Vector2(687, 329), Vector2(1212, 337), Vector2(1550, 1036),
	Vector2(1434, 534), Vector2(426, 797), Vector2(1112, 1222)]


func _process(delta: float) -> void:
	time += delta
	_wind += delta * 9
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	var center := cam.get_screen_center_position()
	var size := get_viewport_rect().size
	var view := Rect2(center - size / 2 - Vector2(70, 80), size + Vector2(140, 160))
	var wrap := size + Vector2(32, 30)
	for f in FALLS:
		if view.has_point(f * 1.5):
			_waterfall((f * 1.5).round())
	for i in 36:
		var p := Vector2(i * 127 + sin(time + i) * 7, i * 37 - time * (4 + i % 8))
		p = center + (p - center + wrap / 2).posmodv(wrap) - wrap / 2
		var col := PaletteLib.DUSK
		if Run.defeated.size() > 0 and Run.stolen.is_empty() and i % 2 == 0:
			col = PaletteLib.tint(Run.defeated[i % Run.defeated.size()])
		draw_rect(Rect2(p.round(), Vector2(1 + i % 2, 1)), col)
	for i in Crystals.ALL:
		var o: Vector2 = Basin.SITES[i]
		if not view.has_point(o):
			continue
		if Run.defeated.has(i) and not Run.stolen.has(i):
			_bloom(o, i)
		if i != active:
			_altar(o, i)
			if i == 0:
				_petals(o)
	if active >= 0:
		return
	for i in Basin.SPRINGS.size():
		var p: Vector2 = Basin.SPRINGS[i]
		if not view.has_point(p):
			continue
		# A column of airborne petals over the lift. Both shores look alike.
		for j in 14:
			var t := fposmod(time * 0.75 + j * 0.31, 1.0)
			var spin := t * TAU + 2.0 * j
			var at := (p + Vector2(cos(spin) * (8 + 9 * t), sin(spin) * 5 - t * 27)).round()
			var col := PaletteLib.JADE if t < 0.76 else PaletteLib.DUSK
			draw_rect(Rect2(at, Vector2(2 + roundf(cos(spin) * 1.5), 1)), col)
			if j % 3 == 1:
				draw_rect(Rect2(at + Vector2(0,-1), Vector2(1, 1)), PaletteLib.WHITE)
	for i in Basin.MEMORIES.size():
		var pos: Vector2 = Basin.MEMORIES[i]
		if view.has_point(pos):
			var col := PaletteLib.JADE if Run.echoes.has(i) else PaletteLib.WHITE
			draw_rect(Rect2(pos - Vector2(6, 22), Vector2(13, 23)), PaletteLib.INK)
			draw_rect(Rect2(pos - Vector2(5, 21), Vector2(11, 20)), PaletteLib.SLATE)
			draw_line(pos + Vector2(0, -16), pos - Vector2(0, 6), col, 2)
			if not Run.echoes.has(i):
				draw_arc(pos + Vector2(0, -28 + sin(time * 3) * 2), 4, 0, TAU, 5, col)


func _petals(o: Vector2) -> void:
	for j in 46:
		var t := fposmod(j * 39.1 + _wind * 1.6, 116.0)
		var p := o + Vector2(j * 83 % 278 - 139 + 14 * sin(t * 0.06 + j), t - 129)
		var hue := 1 if p.x < o.x - 37 else (2 if p.x > o.x + 37 else 3)
		var color := PaletteLib.tint(hue) if Run.defeated.has(hue) and not Run.stolen.has(hue) else PaletteLib.DUSK
		if Run.complete() and j % 2:
			color = PaletteLib.RED
		draw_rect(Rect2(p.round(), Vector2(1 if t < 35 else 3, 1)), color)


func _altar(o: Vector2, i: int) -> void:
	if i == 0 and Run.chapter in [Run.Chapter.ROOTS, Run.Chapter.RETURN]:
		return
	var col := PaletteLib.DUSK if Run.stolen.has(i) else PaletteLib.tint(i)
	if i == 0 and not Run.crystals.is_empty() and not Run.can_challenge(i):
		for j in range(1, 4):
			var at := o + Vector2((j - 2) * 22, 0)
			draw_arc(at, 8, 0, TAU, 5, PaletteLib.tint(j) if Run.defeated.has(j) else PaletteLib.DUSK, 2)
		return
	if Run.defeated.has(i):
		draw_arc(o, 14, 0, TAU, 8, col, 2)
		return
	if i == 0 and Run.weapon == Crystals.EMPTY:
		draw_arc(o, 23, 0, TAU, 24, col)
		draw_line(o - Vector2(0, 55), o, PaletteLib.shade(i), 2)
	var p := o + Vector2(0, -20 + roundf(sin(time * 3) * 3))
	for j in 5:
		var dot := o + Vector2(roundf(14 * sin(j * 5 + time)), -fposmod(j * 11 + _wind, 44.0))
		draw_rect(Rect2(dot.round(), Vector2(2, 2)), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -13), p + Vector2(7, 0),
		p + Vector2(0, 12), p + Vector2(-7, 0)]), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 0), p, p + Vector2(0, 11)]), PaletteLib.shade(i))
	draw_line(p + Vector2(0, -11), p + Vector2(-5, 0), PaletteLib.WHITE, 2)


func _bloom(o: Vector2, i: int) -> void:
	for j in 78:
		var a := j * TAU / 78
		var p := (Vector2(cos(a), sin(a)) * Vector2(280, 146) + o).round()
		draw_rect(Rect2(p, Vector2(4, 1)), PaletteLib.tint(i))
		for k in 4:
			var pos := (p + Vector2(cos(j*k+3.0)*10, sin(j+k*5.0)*6)).round()
			draw_rect(Rect2(pos, Vector2(4, 2)), PaletteLib.shade(i))
			draw_rect(Rect2(pos - Vector2(0, 2), Vector2(2, 3)), PaletteLib.tint(i))
			if j % 4 == 0:
				draw_rect(Rect2(pos - Vector2(1, 3), Vector2(2, 1)), PaletteLib.WHITE)
	if i == Crystals.Hue.TIDE:
		for j in 35:
			var p := Vector2(fposmod(j * 41 + _wind, 397) - 199, j * 13 % 202 - 101)
			draw_rect(Rect2(o + p.round(), Vector2(3 + j % 7, 1)), PaletteLib.JADE)


func _waterfall(at: Vector2) -> void:
	for j in 10:
		var p := at + Vector2(j * 2, int(sin(j * 4.1) * 3))
		draw_rect(Rect2(p, Vector2(2, 62)), Color("215778") if j % 3 else Color("35819a"))
		var drop := p + Vector2(0, int(fposmod(j*117 + time * 69, 49.0)))
		draw_rect(Rect2(drop, Vector2(1, 12)), Color("70cfc9"))
		var froth := p + Vector2(0, 60 + int(sin(time*3+j)*2))
		draw_rect(Rect2(froth, Vector2(4, 2)), PaletteLib.JADE)
