extends Titan
## Flowers are instruments. Every note has its own key and moves one petal.
## The wing scales become a travelling fan. The last note scatters three cocoons.
const DISPLAY := &"display"
const PLAY := &"play"
const WRONG := &"wrong"
const FLOWERS := [Vector2(-156, -57), Vector2(156, -57), Vector2(132, 83), Vector2(-132, 83)]
const RELEASE := 0.98
const PERIOD := 2.31
const SILK_SPEED := 284.0
const ARC := 0.48
var note_time := 0.9
var melody: Array[int] = [0, 1, 2, 3]
var note := 0
var volley_time := 0.0
var pairs := 0
var aim := Vector2.RIGHT
var last := -1
var grace := 0.0
var shells: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _first := 0
var _angle := 0.0
var _drift := 1.0
var _intact := [true, true, true]


func _init() -> void:
	hue = Crystals.Hue.DREAM
	body = Vector2(0, -29)
	required = 3


func configure_trial() -> void:
	required = 4
	note_time = 0.72


func camera_focus() -> Vector2:
	# Frame the whole chord, including the first flash after a wrong note.
	if phase in [INTRO, DISPLAY, WRONG, SEAL]:
		var limit := Vector2(212, 116)
		var player := feet() - Vector2(0, 13)
		return Vector2.ZERO.clamp(player - limit, player + limit).clamp(Vector2(-56, -33), Vector2(56, 24))
	return super.camera_focus()


func begin_pattern() -> void:
	melody.shuffle()
	_replay()


func _replay(first := 0) -> void:
	_first = first
	broken = first
	note = -1
	last = -1
	enter(DISPLAY, (required - first) * note_time + 0.26, 4)


func advance(delta: float) -> void:
	match phase:
		DISPLAY:
			var next := _first + int(time / note_time)
			if next != note and next < required:
				note = next
				Fx.sound(self, "note%d" % melody[note])
				Fx.burst(self, FLOWERS[melody[note]], pigment)
			if time >= duration:
				volley_time = -0.65
				grace = 0
				enter(PLAY, 18.0)
		PLAY:
			grace = maxf(0, grace - delta)
			volley_time += delta
			if volley_time >= PERIOD:
				volley_time = 0
			if volley_time < 0.49:
				pairs = mini(broken + int(trial), 2)
				aim = body.direction_to(feet())
				if aim == Vector2.ZERO:
					aim = Vector2.DOWN
			pose = 4 if volley_time >= 0.35 and volley_time < RELEASE else -1
			if volley_time >= RELEASE:
				if volley_time - delta < RELEASE:
					Fx.sound(self, "wing")
				for i in range(-pairs, pairs + 1):
					var head := silk_head(i)
					var tail := head - aim.rotated(i * ARC) * 38
					if touches(tail, head, feet() - Vector2(0, 7), 10):
						harm(body)
			if time >= duration:
				_replay()
		WRONG:
			if time >= duration:
				_replay()


func silk_head(i: int) -> Vector2:
	return body + aim.rotated(i * ARC) * (20 + maxf(0, volley_time - RELEASE) * SILK_SPEED)


func intercept(a: Vector2, b: Vector2, radius: float) -> bool:
	if phase != PLAY or grace > 0:
		return false
	var pick := -1
	var distance := INF
	for i in FLOWERS.size():
		if melody.find(i) < broken:
			continue
		var at: Vector2 = FLOWERS[i] - Vector2(0, 7)
		if touches(a, b, at, radius + 14) and a.distance_to(at) < distance:
			pick = i
			distance = a.distance_to(at)
	if pick < 0:
		return false
	last = pick
	grace = 0.24
	if pick == melody[broken]:
		Fx.sound(self, "note%d" % pick)
		success(FLOWERS[pick])
		if broken >= required:
			var opposite: Vector2 = -FLOWERS[last]
			_angle = (opposite / Vector2(137, 73)).angle()
			_drift = -1.0 if last % 2 else 1.0
			_intact.fill(true)
			shells.fill(body)
			fracture(body, 1.78, 1.65)
	else:
		Fx.sound(self, "blast")
		enter(WRONG, 0.86, 5)
	return true


func move_heart(delta: float) -> void:
	var spread := 1.0
	if phase == FRACTURE:
		spread = smoothstep(0, 0.95, progress())
		pose = 4
	else:
		_angle += delta * (1.0 if trial else 0.79) * _drift
	for i in 3:
		var a := _angle + i * TAU / 3.0 - _drift * (1.0-spread) * 1.3
		var at := Vector2(cos(a)*137, sin(a)*73)
		shells[i] = body.lerp(at, spread)
	core = shells[0]


func intercept_decoy(a: Vector2, b: Vector2, radius: float) -> bool:
	for i in range(1, 3):
		if _intact[i] and touches(a, b, shells[i], radius + 11):
			_intact[i] = false
			Fx.burst(self, shells[i], pigment)
			Fx.sound(self, "wing")
			if feet().distance_to(shells[i]) <= 34:
				harm(shells[i])
			return true
	return false


func recover() -> void:
	_replay(required - 1)


func draw_ground() -> void:
	for i in FLOWERS.size():
		var frame := 0
		if phase == DISPLAY and note >= 0 and i == melody[note] and time < duration - 0.26:
			var t := fmod(time, note_time) / note_time
			frame = clampi(int(1 + minf(t * 18, (1 - t) * 18)), 1, 5)
			if frame == 5:
				frame = 3 + int(time * 9) % 3
		elif phase == WRONG and i == last:
			frame = 7
		elif melody.find(i) < broken:
			frame = 6
		ground_art.stamp(8 + frame, FLOWERS[i] - Vector2(0, 7))


func draw_motion() -> void:
	if phase == PLAY and volley_time >= RELEASE:
		for i in range(-pairs, pairs + 1):
			var v := aim.rotated(i * ARC)
			var p := silk_head(i)
			var normal := v.orthogonal()
			for j in 13:
				var q := p - v*j*3
				var r := q - v * 3
				var spin := sin(j * 0.62 - clock * 19)
				draw_line(q.round(), r.round(), PaletteLib.shade(hue), 9)
				draw_line(q.round(), r.round(), pigment, 3)
				for sign_y in [-1, 1]:
					var at: Vector2 = q + normal * sign_y * spin * 5
					draw_rect(Rect2(at.round(), Vector2(2, 2)), WHITE)


func draw_attack() -> void:
	if heart_active():
		for i in range(1, 3):
			if _intact[i]:
				front_art.stamp(1, shells[i])
		# Only the true cocoon carries pollen from the moth's chest.
		front_art.stamp(20 + int(clock * 10) % 4, core)
	if phase != PLAY:
		return
	if volley_time >= 0.35 and volley_time < RELEASE:
		for side in [-1, 1]:
			front_art.stamp(20 + int(clock * 12) % 4, body + Vector2(side * 26, -24))
	elif volley_time >= RELEASE:
		for i in range(-pairs, pairs + 1):
			front_art.stamp(16 + int(clock * 16) % 4, silk_head(i), aim.angle() + i*ARC + PI/2)
