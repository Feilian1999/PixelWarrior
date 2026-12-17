extends Titan
## The crown marks a trail, burns it in order and throws one white blade.
## Hitting the blade with any weapon sends it back along its actual path.
const TRACE := &"trace"
const BURN := &"burn"
const DRAW := &"draw"
const THROW := &"throw"
const REBOUND := &"rebound"
const RECOVER := &"recover"
const MARK_PERIOD := 0.39
var marks: Array[Vector2] = []
var blade := Vector2.ZERO
var previous := Vector2.ZERO
var direction := Vector2.DOWN
var _round := 0
var _last_burn := -1
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _blade_start := Vector2.ZERO
var _armed := false
var _wings: Array[float] = []


func _init() -> void:
	hue = Crystals.Hue.EMBER
	body = Vector2(0, -30)
	required = 3


func begin_pattern() -> void:
	_round += 1
	_wings.clear()
	if broken >= 1 or trial:
		_wings = [-1.0, 1.0]
	if trial and broken > 0:
		_wings.append_array([-2.0, 2.0])
	_from = body
	_to = Vector2((-86 if _round % 2 else 86) if broken else 0, -30)
	marks.clear()
	_last_burn = -1
	enter(TRACE, (3 + broken) * MARK_PERIOD, "保持移動　引開火痕")


func advance(delta: float) -> void:
	match phase:
		TRACE:
			body = _from.lerp(_to, minf(1, progress() * 2))
			if marks.size() < 3 + broken and time >= marks.size() * MARK_PERIOD:
				marks.append(feet())
				Fx.sound(self, "lock")
			if time >= duration:
				enter(BURN, 0.34 + marks.size() * 0.15, "火痕即將爆開", 5)
		BURN:
			for i in marks.size():
				var age := time - i * 0.15
				if age < 0 or age > 0.34:
					continue
				if i != _last_burn and age <= delta:
					_last_burn = i
					Fx.sound(self, "blast")
					Fx.burst(self, marks[i], pigment)
				if marks[i].distance_to(feet()) <= 28:
					harm(marks[i])
			if time >= duration:
				_armed = false
				blade = body + Vector2(0, 2)
				previous = blade
				enter(DRAW, 1.1, "白刃出鞘時　揮擊反彈", 4)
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
				enter(THROW, 2.2, "攻擊白刃！", 5)
		THROW:
			for angle in _wings:
				var p := body + direction.rotated(angle * 0.54) * time * 156
				if p.distance_to(feet() - Vector2(0, 8)) < 10:
					harm(body)
			previous = blade
			blade += direction * delta * (123 + broken * 22)
			if touches(previous, blade, feet() - Vector2(0, 8), 11):
				harm(body)
				enter(RECOVER, 0.75, "刀鋒發白時用攻擊迎擊")
			elif absf(blade.x) >= 228 or absf(blade.y) >= 123 or time >= duration:
				enter(RECOVER, 0.58, "靠近飛刃路徑再迎擊")
		REBOUND:
			blade = _blade_start.lerp(body, progress())
			if time >= duration:
				success(body)
				if broken == required:
					expose(body, 3.0)
				else:
					enter(RECOVER, 0.64, "王冠裂開", 6)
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
	enter(REBOUND, 0.34, "白刃反彈", 5)
	return true


func recover() -> void:
	broken = required - 1
	begin_pattern()


func draw_attack() -> void:
	if phase in [TRACE, BURN]:
		for i in marks.size():
			var age := time - i * 0.15 if phase == BURN else -1.0
			if age < 0:
				warning(marks[i], 28, progress() if phase == TRACE else 0.98)
			elif age < 0.34:
				surface.draw_circle(marks[i], 28, PaletteLib.shade(hue))
				surface.draw_arc(marks[i], 28, 0, TAU, 24, pigment, 3)
				for j in 5:
					diamond(marks[i] + Vector2(j * 9 - 18, -age * 42), 5, PaletteLib.RED_HOT)
	if phase in [DRAW, THROW, REBOUND]:
		if phase == DRAW:
			surface.draw_dashed_line(body, body + direction * 290, WHITE, 1, 6)
		for angle in _wings:
			var v := direction.rotated(angle * 0.54)
			if phase == DRAW:
				surface.draw_dashed_line(body, body + v * 220, DANGER, 1, 5)
			elif phase == THROW:
				var p := body + v * time * 156
				surface.draw_line(p, p - v * 16, PaletteLib.RED_HOT, 3)
				diamond(p, 6, DANGER)
		var n := direction if phase != REBOUND else -direction
		var s := n.orthogonal()
		var col := WHITE if _armed else pigment
		surface.draw_line(blade - n*14, blade + n*10, INK, 7)
		surface.draw_line(blade - n*12, blade + n*11, col, 4)
		surface.draw_line(blade - n*7 - s*7, blade - n*7 + s*7, PaletteLib.YELLOW, 3)
		diamond(blade + n*9, 5, col)
		if _armed:
			surface.draw_arc(blade, 17, 0, TAU, 8, WHITE)
