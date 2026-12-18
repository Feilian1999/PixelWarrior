extends Titan
## The crest moves through a plane in basin space. During the breach the
## pearl rides the returning ray against one last cross-current.
const BREACH := &"breach"
const SPLASH := &"splash"
const RISE := &"rise"
const SURGE := &"surge"
const RETURN := &"return"
const UNDERTOW_SPEED := 247.0
var axis := Vector2.RIGHT
var crest := -286.0
var span := 286.0
var pools: Array[Vector2] = []
var _round := 0
var _return_from := Vector2.ZERO
var _origin := Vector2.ZERO
var _shore := Vector2.ZERO
var _crossing := false


func _init() -> void:
	hue = Crystals.Hue.TIDE
	body = Vector2(0, -26)


func configure_trial() -> void:
	required = 3


func begin_pattern() -> void:
	_round += 1
	_crossing = false
	axis = [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN][(_round - 1) % 4]
	if trial and broken == 2:
		axis = Vector2(1, 1).normalized()
	span = (axis * Player.ARENA_RADIUS).length() + 18
	crest = -span
	_origin = body
	pools = [feet()]
	if broken > 0:
		pools.append(feet() + axis.orthogonal() * 61)
		pools.append(feet() - axis.orthogonal() * 61)
	Fx.sound(self, "surf")
	enter(BREACH, 0.92, 4)


func attention() -> Vector2:
	if phase == SURGE or phase == RISE:
		return feet() + axis * (crest - feet().dot(axis))
	return super.attention()


func advance(delta: float) -> void:
	match phase:
		BREACH:
			body = _origin.lerp(-axis * span * 0.56 + Vector2(0, -16), smoothstep(0, 1, progress()))
			if time >= duration:
				Fx.sound(self, "blast")
				enter(SPLASH, 0.32, 5)
		SPLASH:
			for p in pools:
				if feet().distance_to(p) <= 28:
					harm(p)
			if time >= duration:
				enter(RISE, 0.86, 4)
				Fx.sound(self, "surf")
		RISE:
			if time >= duration:
				Fx.sound(self, "surf")
				enter(SURGE, 2 * span / (202.0 if broken == 0 else 222.0))
		SURGE:
			var old := crest
			crest = minf(span, old + delta * 2 * span / duration)
			if _crosses(old):
				if hero.state == Player.State.DASH and hero.facing.dot(axis) < -0.45:
					harm(axis * crest)
					_return_from = feet()
					success(_return_from)
					_origin = body
					enter(RETURN, 0.58, 5)
					return
				harm(axis * crest)
			if time >= duration:
				begin_pattern()
		RETURN:
			body = _origin.lerp(Vector2(0, -23), progress())
			if time >= duration:
				if broken >= required:
					_dive()
				else:
					begin_pattern()


func _crosses(old: float) -> bool:
	var distance := feet().dot(axis)
	return distance >= old - 9 and distance <= crest + 9


func _dive() -> void:
	_origin = body
	var sign_x := -1.0 if feet().x > 0 else 1.0
	_shore = Vector2(sign_x * 159, -57 if feet().y > 0 else 39)
	axis = Vector2(-sign_x, 0)
	span = Player.ARENA_RADIUS.x + 18
	crest = -span
	_crossing = true
	fracture(body + Vector2(0, 6), 1.68, 1.56)


func move_heart(delta: float) -> void:
	if phase == FRACTURE:
		var t := smoothstep(0.0, 1.0, progress())
		body = _origin.lerp(_shore, t)
		body.y += sin(t * PI) * 36.0
		pose = 5 if t < 0.67 else 4
		if time - delta < 0.42 and time >= 0.42:
			Fx.sound(self, "surf")
	else:
		body = _shore + axis * time * 43.0
		body.y += sin(time * PI * 1.45) * 13.0
	core = body + Vector2(0, 6)
	if _crossing:
		var old := crest
		crest += delta * UNDERTOW_SPEED
		if _crosses(old):
			harm(axis * crest)
		_crossing = crest < span


func recover() -> void:
	broken = required - 1
	begin_pattern()


func draw_ground() -> void:
	if phase in [BREACH, SPLASH]:
		for p in pools:
			var frame := mini(3, int(progress()*4)) + (4 if phase == SPLASH else 0)
			ground_art.stamp(8 + frame, p - Vector2(0, 11))
	if phase in [BREACH, RETURN, FRACTURE]:
		for j in 3:
			var wake := body + Vector2(sin(clock*3+j)*17, j*4 + 17)
			ground_art.stamp(8 + (j + int(clock*6)) % 3, wake)


func draw_attack() -> void:
	if phase in [RISE, SURGE] or _crossing:
		_wave()
	elif phase == RETURN:
		var p := _return_from.lerp(body, progress())
		front_art.stamp(20 + int(time*12) % 4, p)


func _wave() -> void:
	var side := axis.orthogonal()
	var at := axis * crest
	# Each independent bank of foam flows along the front. Most of the
	# wake stays behind the ray, so the silhouette survives the wave.
	var drift := sin(clock * 2.3) * 6
	for j in range(-6, 7):
		var p := at + side * (j * 54.0 + drift)
		if (p / (Player.ARENA_RADIUS + Vector2(49, 49))).length_squared() > 1.0:
			continue
		var frame := posmod(j * 7 + int(clock * 5.5), 4)
		p += axis * sin(clock*5 + j * 4.8) * 2.0
		front_art.stamp(16 + frame, p, axis.angle())


func draw_motion() -> void:
	if phase not in [RISE, SURGE] and not _crossing:
		return
	var side := axis.orthogonal()
	for j in 112:
		var t := fposmod(clock * 1.74 + j*0.217, 1.0)
		var x := crest - t * (17 + j*3 % 57)
		var y := j * 193 % 605 - 302 + sin(j*7.1+clock*2.0) * 4
		var p := axis * x + side * y
		if (p / Player.ARENA_RADIUS).length_squared() > 1:
			continue
		var tint := PaletteLib.JADE if t < 0.55 else PaletteLib.SURF
		var end := p - axis * (j%9 + 3)
		draw_line(p.round(), end.round(), tint, 1 if j%4 else 2)
		if j % 5 == 0:
			draw_rect(Rect2(p.round(), Vector2(2,2)), WHITE)
