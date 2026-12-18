class_name WeaponCast
extends Node2D
## Each weapon draws and tests the same geometry, in the room's local space.
## The identity allows a moving disc to pass over a puzzle without retriggering it.
signal swept(start: Vector2, end: Vector2, radius: float, identity: int)

var hue: int
var aim: Vector2
var strong: bool
var reverse: bool
var finisher: bool
var duration: float
var elapsed := 0.0
var reach: float
var tip := Vector2.ZERO
var radius := 0.0
var color: Color
var _released := false


func _init(pigment: int, direction: Vector2, empowered: bool, backhand: bool, last: bool) -> void:
	hue = pigment
	aim = direction.normalized()
	strong = empowered
	reverse = backhand
	finisher = last
	color = PaletteLib.tint(hue)
	match hue:
		Crystals.MONO:
			duration = 0.17
			reach = 37.0 if strong or finisher else 29.0
		Crystals.Hue.EMBER:
			duration = 0.28 if strong or finisher else 0.14
			reach = 118.0 if strong else (84.0 if finisher else 31.0)
		Crystals.Hue.BRONZE:
			duration = 0.18
			reach = 138.0 if strong else (98.0 if finisher else 79.0)
		Crystals.Hue.TIDE:
			duration = 0.84 if strong else 0.66
			reach = 172.0 if strong else 124.0
		Crystals.Hue.DREAM:
			duration = 0.33
			reach = 99.0 if strong else (78.0 if finisher else 62.0)


func _physics_process(delta: float) -> void:
	var before := tip
	elapsed = minf(duration, elapsed + delta)
	var t := elapsed / duration
	match hue:
		Crystals.MONO:
			tip = aim * lerpf(13, reach, minf(1.0, t * 2.5))
			if t <= 0.52:
				_touch(aim * 6, tip, 9.0)
		Crystals.Hue.EMBER:
			tip = aim * lerpf(12.0, reach, t)
			radius = 18.0 if strong or finisher else 14.0
			if not _released:
				_touch(Vector2.ZERO, aim * 20.0, radius)
			if strong or finisher:
				_touch(before, tip, radius)
		Crystals.Hue.BRONZE:
			tip = aim * reach * minf(1, t * 3.0)
			if t < 0.65:
				_touch(Vector2.ZERO, tip, 10.0 if strong else 7.0)
		Crystals.Hue.TIDE:
			tip = aim * reach * sin(PI * t)
			tip += aim.orthogonal() * sin(TAU * t) * (12.0 if reverse else -12.0)
			_touch(before, tip, 12.0)
		Crystals.Hue.DREAM:
			radius = reach * clampf((t - 0.22) * 1.75, 0.0, 1.0)
			if t >= 0.22 and t <= 0.86:
				_touch(Vector2.ZERO, Vector2.ZERO, radius)
	queue_redraw()
	if elapsed >= duration:
		queue_free()


func _touch(start: Vector2, end: Vector2, width: float) -> void:
	_released = true
	swept.emit(position + start, position + end, width, get_instance_id())


func _draw() -> void:
	var t := elapsed / duration
	var n := aim.orthogonal()
	match hue:
		Crystals.MONO:
			var cross := n * (9 if reverse else -9) * (1.0 - t)
			var point := tip + cross
			var root := aim * (reach * t * 0.8)
			draw_line(root, point, PaletteLib.INK, 6)
			draw_line(root - n * 2, point, PaletteLib.WHITE, 2)
			draw_line(point - aim * 10 + n * 5, point + aim * 4, PaletteLib.WHITE)
		Crystals.Hue.EMBER:
			var a := aim.angle()
			if t < 0.65 or not (strong or finisher):
				var progress := minf(1.0, t * 3.5)
				var lo := a - 1.35 if not reverse else a + 1.35 - progress * 2.7
				draw_arc(Vector2.ZERO, 28, lo, lo + progress * 2.7, 16, color, 4.0)
				draw_arc(Vector2.ZERO, 31, lo, lo + progress * 2.7, 16, PaletteLib.WHITE)
			if strong or finisher:
				draw_arc(tip - aim * 12, 20, a - 1.2, a + 1.2, 12, PaletteLib.RED_HOT, 4)
				draw_arc(tip - aim * 10, 20, a - 1.2, a + 1.2, 12, PaletteLib.WHITE)
		Crystals.Hue.BRONZE:
			var base := tip * clampf((t - 0.55) * 2, 0, 0.92)
			draw_line(base, tip, color, 3.0)
			draw_line(base, tip, PaletteLib.WHITE)
			for side in [-1, 1]:
				draw_line(tip, tip - aim * 18 + n * 6 * side, color, 2)
				draw_line(base + n * 6 * side, tip - aim * 24 + n * 6 * side, PaletteLib.FIRE)
		Crystals.Hue.TIDE:
			for i in 3:
				var a := t * 15 + i * TAU / 3
				draw_arc(tip, 11, a, a + 1.8, 8, color, 3.0)
				draw_arc(tip, 8, a, a + 1.4, 8, PaletteLib.WHITE)
			draw_circle(tip, 4, PaletteLib.JADE)
		Crystals.Hue.DREAM:
			if t < 0.22:
				draw_arc(Vector2.ZERO, reach, 0, TAU, 8, PaletteLib.DUSK)
				return
			draw_arc(Vector2.ZERO, radius, 0, TAU, 32, color, 2)
			for i in 8:
				var p := Vector2.RIGHT.rotated(i * TAU / 8) * radius
				draw_line(p * 0.65, p, color)
				draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(3, 3)), PaletteLib.WHITE)
