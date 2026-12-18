extends Titan
## Bell strikes fold the armor backwards. The ram skids away, exposing
## its rear plate. An attack that travels through the head hits bronze.
const AIM := &"aim"
const LOCK := &"lock"
const RUSH := &"rush"
const STOMP := &"stomp"
const REST := &"rest"
const BELL_R := 24.0
const HIT_R := 22.0
const HORN := Vector2(0, 17)
var bells := [Vector2(-162, 10), Vector2(162, 10)]
var intact := [true, true]
var start := Vector2.ZERO
var end := Vector2.ZERO
var target := -1
var stomp_radius := 0.0
var _struck := [-10.0, -10.0]
var _recoil := Vector2.ZERO
var _side := 1.0
var _last_bell := -1


func _init() -> void:
	hue = Crystals.Hue.BRONZE
	body = Vector2(0, -53)


func configure_trial() -> void:
	bells = [Vector2(-157, 53), Vector2(157, -53)]


func animation_frame() -> int:
	if phase == RUSH:
		return 8 + int(time * 15) % 4
	return super.animation_frame()


func begin_pattern() -> void:
	start = body + HORN
	enter(AIM, 1.7 if broken == 0 else 1.55)
	_aim()


func _aim() -> void:
	var dir := start.direction_to(feet())
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	sprite.flip_h = dir.x < 0
	var inset := Vector2(216, 106)
	var v := dir / inset
	var q := start / inset
	var b := v.dot(q)
	var d := (sqrt(maxf(0, b*b - v.length_squared() * (q.length_squared() - 1))) - b) / v.length_squared()
	end = start + dir * maxf(0, d)
	target = -1
	for i in 2:
		if not intact[i] or not touches(start, end, bells[i], BELL_R):
			continue
		var along: float = (bells[i] - start).dot(dir)
		if along >= 0:
			end = start + dir * minf(d, along)
			target = i


func advance(delta: float) -> void:
	match phase:
		AIM:
			_aim()
			if time >= duration:
				Fx.sound(self, "hoof")
				enter(LOCK, 0.52 if broken == 0 else 0.44, 4)
		LOCK:
			body = start - HORN - start.direction_to(end) * 7 * sin(PI*progress())
			if time >= duration:
				Fx.sound(self, "dash")
				enter(RUSH, maxf(0.18, start.distance_to(end) / 440.0), 5)
		RUSH:
			if int(time * 9) != int((time - delta) * 9):
				Fx.sound(self, "hoof")
			var last := body + HORN
			var here := start.lerp(end, progress())
			body = here - HORN
			if touches(last, here, feet(), HIT_R):
				harm(last)
			if time >= duration:
				_impact()
		STOMP:
			stomp_radius = 10 + 251 * progress()
			if absf(feet().distance_to(end) - stomp_radius) < 8:
				harm(end)
			if time >= duration:
				enter(REST, 0.55)
		REST:
			# Step back from the rim so the next rush cannot get stuck there.
			body = end.lerp(end * 0.73, smoothstep(0.1, 0.9, progress())) - HORN
			if time >= duration:
				begin_pattern()


func _impact() -> void:
	Fx.shake(0.5)
	if target >= 0:
		_last_bell = target
		intact[target] = false
		_struck[target] = clock
		success(bells[target])
		Fx.sound(self, "gong")
	if broken == required:
		_recoil = body
		_side = -1.0 if sprite.flip_h else 1.0
		fracture(body - Vector2(_side * 31, 2), 1.36, 1.40)
	elif target >= 0 and not trial:
		enter(REST, 1.13, 6)
	else:
		Fx.sound(self, "blast")
		stomp_radius = 10
		enter(STOMP, 1.28 if trial else 1.18, 6)


func move_heart(delta: float) -> void:
	if phase == FRACTURE:
		var t := smoothstep(0.08, 0.96, progress())
		body = _recoil.lerp(Vector2(-_side * 74, -15), t)
		body.y -= roundf(19 * sin(PI * t))
	else:
		body.x -= _side * delta * 19.0
	core = body - Vector2(_side * 31, 2)


func can_pierce(origin: Vector2) -> bool:
	return (origin.x - body.x) * _side < -19.0


func recover() -> void:
	broken = required - 1
	intact[_last_bell] = true
	Fx.burst(self, bells[_last_bell], pigment)
	begin_pattern()


func draw_motion() -> void:
	for i in 2:
		var t: float = (clock - _struck[i]) * 1.8
		if t < 1:
			for k in 19:
				var v := Vector2.RIGHT.rotated(k * TAU / 19.0)
				var p: Vector2 = bells[i] + v * (20 + (k*31%57)*t)
				p.y += 19*t - 47*sin(PI*t)
				draw_line(p.round(), (p - v*6).round(), pigment if k%3 else WHITE, 2)
	if phase == RUSH:
		var dir := start.direction_to(end)
		for i in 15:
			var p := body - dir * (12 + fmod(clock * 420 + i * 39, 83.0))
			p += dir.orthogonal() * (i % 2 * 2 - 1) * (17 + i%4 * 5)
			draw_line(p.round(), (p - dir * (8 + i%5 * 5)).round(), pigment if i % 4 else WHITE)
	if phase == STOMP:
		# Irregular seams in the ground travel with the rock fronts.
		var step := TAU / 68.0
		for j in 68:
			var n := Vector2.RIGHT.rotated(j * step)
			var p := end + n * (stomp_radius + (j*13%7)-3)
			var b := end + n.rotated(step) * (stomp_radius + ((j+1)*13%7)-3)
			draw_line(p.round(), b.round(), PaletteLib.shade(hue), 7)
			draw_line(p.round(), b.round(), pigment, 3)
			if j % 3:
				draw_line(p.round(), (b - n * 3).round(), WHITE)
			else:
				draw_line(p.round(), (p - n * 22).round(), PaletteLib.YELLOW_DEEP, 2)


func draw_ground() -> void:
	for i in 2:
		var frame := int(clock * 4 + i) % 4
		if not intact[i]:
			frame = 4 + mini(3, int((clock - _struck[i]) * 10))
		ground_art.stamp(8 + frame, bells[i] - Vector2(0, 15))
	if phase == STOMP:
		var count := maxi(4, int(stomp_radius * 0.16))
		for j in count:
			var p := end + Vector2.RIGHT.rotated(j * TAU / count) * stomp_radius
			ground_art.stamp(16 + (j + int(clock * 10)) % 4, p)
	if phase in [RUSH, LOCK, FRACTURE]:
		for i in 2:
			var p := body + Vector2(-31 if i == 0 else 26, 40)
			ground_art.stamp(20 + (int(clock * 13) + i * 2) % 4, p)
