extends Titan
## The four flowers are instruments, never additional enemies. The sequence
## can be heard or read. Each cast may ring only its nearest struck flower.
const DISPLAY := &"display"
const PLAY := &"play"
const WRONG := &"wrong"
const FLOWERS := [Vector2(-108, -37), Vector2(108, -37), Vector2(89, 58), Vector2(-89, 58)]
var note_time := 0.9

var melody: Array[int] = [0, 1, 2, 3]
var note := 0
var laser_time := 0.0
var beams := 0
var laser_dir := Vector2.RIGHT
var last := -1
var grace := 0.0


func _init() -> void:
	hue = Crystals.Hue.DREAM
	body = Vector2(0, -35)
	required = 3


func configure_trial() -> void:
	required = 4
	note_time = 0.72


func begin_pattern() -> void:
	melody.shuffle()
	_replay()


func _replay() -> void:
	broken = 0
	note = -1
	last = -1
	enter(DISPLAY, required * note_time + 0.26, "記住四朵花亮起的順序" if trial else "記住三朵花亮起的順序", 4)


func advance(delta: float) -> void:
	match phase:
		DISPLAY:
			var next := int(time / note_time)
			if next != note and next < required:
				note = next
				Fx.sound(self, "note%d" % melody[note])
				Fx.burst(self, FLOWERS[melody[note]], pigment)
			if time >= duration:
				laser_time = -0.65
				grace = 0
				enter(PLAY, 16.0, "依序擊打花心　避開光束")
		PLAY:
			grace = maxf(0, grace - delta)
			laser_time += delta
			if laser_time >= 2.1:
				laser_time = 0
			if laser_time < 0.48:
				beams = mini(broken + int(trial), 2)
				laser_dir = body.direction_to(feet())
				if laser_dir == Vector2.ZERO:
					laser_dir = Vector2.DOWN
			if laser_time >= 1.16 and laser_time < 1.38:
				if laser_time - delta < 1.16:
					Fx.sound(self, "throw")
				for i in range(-beams, beams + 1):
					if touches(body, body + laser_dir.rotated(i * 0.54) * 260, feet(), 8):
						harm(body)
			if time >= duration:
				_replay()
		WRONG:
			if time >= duration:
				_replay()


func intercept(a: Vector2, b: Vector2, radius: float) -> bool:
	if phase != PLAY or grace > 0:
		return false
	var pick := -1
	var distance := INF
	for i in FLOWERS.size():
		if i in melody.slice(0, broken):
			continue
		var at: Vector2 = FLOWERS[i] + Vector2(0, -7)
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
			expose(body + Vector2(0, 3), 3.0)
	else:
		Fx.sound(self, "blast")
		enter(WRONG, 0.86, "花序有誤　再聽一次", 5)
	return true


func recover() -> void:
	_replay()


func draw_attack() -> void:
	for i in FLOWERS.size():
		var flower: Vector2 = FLOWERS[i] - Vector2(0, 7)
		var lit := phase == DISPLAY and note >= 0 and i == melody[note] and time < required * note_time and fmod(time, note_time) < note_time * 0.8
		var solved := i in melody.slice(0, broken)
		var color := WHITE if lit else (pigment if solved else PaletteLib.DUSK)
		if phase == WRONG and i == last:
			color = DANGER
		for j in 6:
			var p := flower + Vector2.RIGHT.rotated(j * TAU / 6) * (15 if lit else 11)
			diamond(p, 8 if lit else 6, color)
		diamond(flower, 10, INK)
		diamond(flower, 6, color)
		if lit:
			surface.draw_arc(flower, 27, 0, TAU, 24, pigment, 2)
			for k in note + 1:
				diamond(flower + Vector2(k * 8 - note * 4, -31), 3, WHITE)
	if phase == PLAY and laser_time >= 0 and laser_time < 1.38:
		for i in range(-beams, beams + 1):
			var end := body + laser_dir.rotated(i * 0.54) * 260
			beam(body, end, 8, laser_time >= 1.16)
