extends Titan
## Coals flare in the order they fell. Only the long blade can rebound.
## When the mantle tears, its two swords keep circling the moving heart.
const TRACE := &"trace"
const BURN := &"burn"
const DRAW := &"draw"
const THROW := &"throw"
const REBOUND := &"rebound"
const RECOVER := &"recover"
const MARK_PERIOD := 0.39
const ORBIT := 53.0
var marks: Array[Vector2] = []
var blade := Vector2.ZERO
var previous := Vector2.ZERO
var direction := Vector2.DOWN
var guards: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _round := 0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _blade_start := Vector2.ZERO
var _armed := false
var _wings: Array[float] = []
var _spin := 0.0
var _side := 0.0


func _init() -> void:
	hue = Crystals.Hue.EMBER
	body = Vector2(0, -30)
	required = 3


func animation_frame() -> int:
	if heart_active() or phase == FALL:
		return 8 + int(clock * 8) % 4
	return super.animation_frame()


func begin_pattern() -> void:
	_round += 1
	_wings.clear()
	if broken >= 1 or trial:
		_wings = [-1.0, 1.0]
	if trial and broken > 0:
		_wings.append_array([-2.0, 2.0])
	_from = body
	_to = Vector2((-117 if _round % 2 else 117) if broken else 0, -30)
	marks.clear()
	enter(TRACE, (3 + broken) * MARK_PERIOD)


func advance(delta: float) -> void:
	match phase:
		TRACE:
			body = _from.lerp(_to, smoothstep(0, 0.48, progress()))
			if marks.size() < 3 + broken and time >= marks.size() * MARK_PERIOD:
				marks.append(feet())
				Fx.sound(self, "cinder")
			if time >= duration:
				enter(BURN, 0.38 + marks.size() * 0.15, 5)
		BURN:
			for i in marks.size():
				var age := time - i * 0.15
				if age < 0 or age > 0.34:
					continue
				if age < delta or (i == 0 and age == delta):
					Fx.sound(self, "blast")
					Fx.burst(self, marks[i], pigment)
				if marks[i].distance_to(feet()) <= 28:
					harm(marks[i])
			if time >= duration:
				_armed = false
				blade = body + Vector2(0, 2)
				previous = blade
				Fx.sound(self, "draw")
				enter(DRAW, 1.1, 4)
		DRAW:
			if progress() <= 0.70:
				direction = body.direction_to(feet() - Vector2(0, 8))
				if direction == Vector2.ZERO:
					direction = Vector2.DOWN
			elif not _armed:
				_armed = true
				Fx.sound(self, "charge")
			if time >= duration:
				Fx.sound(self, "throw")
				enter(THROW, 2.65, 5)
		THROW:
			for angle in _wings:
				var p := body + direction.rotated(angle * 0.54) * time * 183
				if p.distance_to(feet() - Vector2(0, 8)) < 11:
					harm(body)
			previous = blade
			blade += direction * delta * (138 + broken * 22)
			if touches(previous, blade, feet() - Vector2(0, 8), 12):
				harm(body)
				enter(RECOVER, 0.75)
			elif absf(blade.x) >= 307 or absf(blade.y) >= 176 or time >= duration:
				enter(RECOVER, 0.58)
		REBOUND:
			blade = _blade_start.lerp(body, progress())
			if time >= duration:
				success(body)
				if broken == required:
					_flare()
				else:
					enter(RECOVER, 0.64, 6)
		RECOVER:
			if time >= duration:
				begin_pattern()


func intercept(a: Vector2, b: Vector2, radius: float) -> bool:
	if phase != THROW and not (phase == DRAW and _armed):
		return false
	if not touches(a, b, blade, radius + 12):
		return false
	_blade_start = blade
	Fx.sound(self, "parry")
	Fx.hitstop(0.08)
	Fx.burst(self, blade, WHITE)
	enter(REBOUND, 0.34, 5)
	return true


func _flare() -> void:
	_from = body
	_side = -1.0 if body.x > 0 else 1.0
	_to = Vector2(_side * 133, 12)
	_spin = 0.0
	guards.fill(body)
	fracture(body, 1.66, 1.82)


func move_heart(delta: float) -> void:
	var distance := ORBIT
	if phase == FRACTURE:
		var t := smoothstep(0.08, 0.88, progress())
		body = _from.lerp(_to, t)
		body.y -= sin(PI*t) * 47
		distance *= smoothstep(0, 0.39, progress())
		pose = 4 if t < 0.79 else 6
	else:
		body = _to - Vector2(_side * time * 35, sin(time * 2.4) * 22)
	core = body
	_spin += delta * (3.45 if trial else 2.55) * _side
	for i in 2:
		guards[i] = core + Vector2.RIGHT.rotated(_spin + i*PI) * distance
		if distance >= ORBIT and guards[i].distance_to(feet() - Vector2(0, 9)) < 17:
			harm(guards[i])


func can_pierce(origin: Vector2) -> bool:
	# Going inside the orbit is risky, but rewards a well timed dash. From
	# outside it, even a wide spell must reach the heart between the swords.
	for guard in guards:
		if touches(origin, core, guard, 20):
			Fx.burst(self, guard, pigment)
			return false
	return true


func recover() -> void:
	broken = required - 1
	begin_pattern()


func draw_ground() -> void:
	if phase not in [TRACE, BURN]:
		return
	for i in marks.size():
		var age := time - i * 0.15 if phase == BURN else -1.0
		if age < 0:
			var load_time := time - i * MARK_PERIOD if phase == TRACE else MARK_PERIOD
			ground_art.stamp(8 + clampi(int(load_time*8),0,3), marks[i] - Vector2(0, 11))
		elif age < 0.34:
			ground_art.stamp(12 + mini(3, int(age * 12)), marks[i] - Vector2(0, 11))


func draw_motion() -> void:
	if heart_active():
		for i in 2:
			var d := guards[i].distance_to(core)
			for j in range(1, 14):
				var a := _spin + i * PI - j * _side * 0.065
				var v := Vector2.RIGHT.rotated(a)
				var p := core + v * (d + sin(j * 2 + clock * 19) * 3)
				var q := core + v.rotated(_side * 0.09) * d
				draw_line(p.round(), q.round(), PaletteLib.RED_DARK, 7)
				draw_line(p.round(), q.round(), pigment, 3)
				if j < 8:
					draw_line(p.round(), q.round(), PaletteLib.FIRE)
	elif phase in [THROW, REBOUND]:
		var v := direction if phase == THROW else -direction
		for j in range(22):
			var at := blade - v * (j * 2.7 + 5) + v.orthogonal() * sin(clock*34+j*1.2) * j * 0.37
			draw_rect(Rect2(at.round(), Vector2(2,2)), WHITE if j < 10 else PaletteLib.FIRE)


func draw_attack() -> void:
	if heart_active():
		for i in 2:
			front_art.stamp(20 + int(clock*13) % 4, guards[i])
			front_art.stamp(16, guards[i], _spin + i * PI + _side * PI * 0.5)
	elif phase in [DRAW, THROW, REBOUND]:
		if phase == THROW:
			for angle in _wings:
				var v := direction.rotated(angle * 0.54)
				front_art.stamp(19, body + v * time * 183, v.angle())
		var n := direction if phase != REBOUND else -direction
		if phase == DRAW:
			front_art.stamp(20 + int(clock*13) % 4, blade)
		front_art.stamp(17 + int(clock*12) % 2 if _armed else 16, blade, n.angle())
