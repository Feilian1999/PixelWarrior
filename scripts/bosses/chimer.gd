extends Titan
## Aim is fixed before the rush. The lit prediction intersects the same
## bronze bells as the swept horns. A missed core can be reopened at a wall.
var bells := [Vector2(-114, 7), Vector2(114, 7)]
const AIM := &"aim"
const LOCK := &"lock"
const RUSH := &"rush"
const STOMP := &"stomp"
const REST := &"rest"
const BELL_R := 20.0
const HIT_R := 18.0
var intact := [true, true]
var start := Vector2.ZERO
var end := Vector2.ZERO
var target := -1
var stomp_radius := 0.0


func _init() -> void:
	hue = Crystals.Hue.BRONZE
	body = Vector2(0, -45)


func configure_trial() -> void:
	bells = [Vector2(-107, 35), Vector2(107, -35)]


func begin_pattern() -> void:
	var cue := "躲過衝撞，讓牠撞牆" if broken == 2 else "引牠衝撞金鐘　低頭時閃開"
	start = body + Vector2(0, 17)
	enter(AIM, 1.65 if broken == 0 else 1.2, cue)
	_aim()


func _aim() -> void:
	var dir := start.direction_to(feet())
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	sprite.flip_h = dir.x < 0
	# Ray against an ellipse inset from the edge. This leaves room to get behind it.
	var inset := Vector2(149, 64)
	var v := dir / inset
	var q := start / inset
	var b := v.dot(q)
	var dist := (sqrt(maxf(0, b*b - v.length_squared() * (q.length_squared() - 1))) - b) / v.length_squared()
	end = start + dir * maxf(0, dist)
	target = -1
	for i in 2:
		if not intact[i] or not touches(start, end, bells[i], BELL_R):
			continue
		var along: float = (bells[i] - start).dot(dir)
		if along >= 0:
			end = start + dir * minf(dist, along)
			target = i


func advance(_delta: float) -> void:
	match phase:
		AIM:
			_aim()
			if time >= duration:
				Fx.sound(self, "lock")
				enter(LOCK, 0.56 if broken == 0 else 0.44, "方向已鎖定　閃開！", 4)
		LOCK:
			if time >= duration:
				Fx.sound(self, "dash")
				enter(RUSH, maxf(0.18, start.distance_to(end) / 392.0), "衝撞", 5)
		RUSH:
			var last := body + Vector2(0, 17)
			var here := start.lerp(end, progress())
			body = here - Vector2(0, 17)
			if touches(last, here, feet(), HIT_R):
				harm(last)
			if time >= duration:
				_impact()
		STOMP:
			stomp_radius = 12 + 164 * progress()
			if absf(feet().distance_to(end) - stomp_radius) < 6:
				harm(end)
			if time >= duration:
				enter(REST, 0.42, "繞到金鐘的另一側")
		REST:
			if time >= duration:
				begin_pattern()


func _impact() -> void:
	Fx.shake(0.5)
	if target >= 0:
		intact[target] = false
		success(bells[target])
		Fx.sound(self, "gong")
	if broken == required:
		body = end * 0.76 - Vector2(0, 13)
		expose(body + Vector2(0, 2))
	elif target >= 0 and not trial:
		enter(REST, 0.97, "一鐘已碎　引牠撞向另一座", 6)
	else:
		Fx.sound(self, "blast")
		stomp_radius = 12
		enter(STOMP, 1.15 if trial else 1.05, "地鳴　穿過震波", 6)


func draw_ground() -> void:
	for i in 2:
		draw_arc(bells[i], BELL_R, 0, TAU, 24, pigment if intact[i] else INK, 2)


func draw_attack() -> void:
	for i in 2:
		var b: Vector2 = bells[i]
		if not intact[i]:
			surface.draw_line(b + Vector2(-9, 0), b + Vector2(9, 0), INK, 3)
			continue
		surface.draw_rect(Rect2(b - Vector2(10, 23), Vector2(20, 22)), INK)
		surface.draw_rect(Rect2(b - Vector2(8, 21), Vector2(16, 17)), PaletteLib.YELLOW_DEEP)
		surface.draw_line(b + Vector2(-11, -4), b + Vector2(11, -4), pigment, 3)
		diamond(b + Vector2(0, -23), 5, pigment)
		diamond(b + Vector2(0, -13), 4, WHITE)
		if i == target and phase in [AIM, LOCK]:
			surface.draw_arc(b, 23, 0, TAU, 16, WHITE, 2)
	if phase in [AIM, LOCK]:
		beam(start, end, HIT_R, false)
		if phase == LOCK:
			surface.draw_line(start, start.lerp(end, progress()), pigment, 3)
	elif phase == STOMP:
		surface.draw_arc(end, stomp_radius, 0, TAU, 56, DANGER, 5)
		surface.draw_arc(end, stomp_radius, 0, TAU, 56, WHITE, 1)
