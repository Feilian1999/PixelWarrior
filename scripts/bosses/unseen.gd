extends Titan
## The first descent cannot reach FRACTURE. The second uses the same palms
## and the same rings as the mirror pools, with moving attacks in between.
signal exiled

const LIFT := &"raise"
const DIVE := &"strike"
const PRESS := &"press"
const WIND := &"wind"
const SWEEP := &"sweep"
const DRAW := &"inhale"
const TIDE := &"undertow"
const HOLD := &"grip"
const RECOVER := &"recede"
const SIPHON := &"siphon"
const BORROW := &"borrow"
const DROP := &"drop"
const RINGS := UnseenRig.RINGS
const REST := UnseenRig.REST
const FACE := UnseenRig.FACE
const RADIUS := 33.0

var echo: ColorEcho
var first := false
var caught := [false, false]
var side := 0
var aim := Vector2.ZERO
var palm := Vector2.ZERO
var crest := -180.0
var rig := UnseenRig.new()
var _arm := 0
# Ground x/y and height of each wrist at the end of its last movement.
var _pose: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _last_core := Vector2.ZERO
var _cycle := 0
var _wind_y := 0.0
var _notes := 0
var _wave_hit := false
var _grabbed := false
var _reached := false
var _lost := -1
var _source := Vector2.ZERO
var _element := -1
var _axis := Vector2.DOWN
var _spell := RelicLayer.new()
var _missiles: Array[Vector2] = []
var _stone_target := Vector2.ZERO
var _stone_hit := false
var _swung := false
var _fused := false


func _ready() -> void:
	add_to_group("titans")
	hue = Crystals.UNSEEN
	pigment = WHITE
	first = Run.chapter == Run.Chapter.THEFT
	side = 1 if Run.faded else 0
	body = FACE
	sprite = rig.face
	add_child(rig)
	rig.current.setup(VesperArt.RELICS, "vesper", _draw_current)
	ground_art.setup(VesperArt.RELICS, "vesper", draw_ground)
	add_child(ground_art)
	_spell.configure(0, _draw_spell)
	add_child(_spell)
	front_art.setup(VesperArt.RELICS, "vesper", _foreground)
	add_child(front_art)
	hero.siphoned.connect(_siphon)
	enter(INTRO, 1.75 if first else 1.05)
	_pose_rig()
	Fx.sound(self, "awaken")


func camera_focus() -> Vector2:
	return Vector2.ZERO


func enter(state: StringName, length: float, frame := -1) -> void:
	_from.assign(_pose)
	_last_core = core
	super.enter(state, length, frame)


func _physics_process(delta: float) -> void:
	if hero.hp <= 0:
		return
	time += delta
	clock += delta
	_clang -= delta
	_flash = move_toward(_flash, 0, delta * 3)
	if not heart_active() and phase not in [FALL, DROP]:
		hero.separate_from(position + body, 54, delta)
	match phase:
		INTRO:
			if time >= duration:
				_round()
		BORROW:
			_magic()
		LIFT:
			if progress() < 0.75:
				aim = feet()
			if time >= duration:
				enter(DIVE, 0.22)
		DIVE:
			if time >= duration:
				_pose[_arm] = Vector3(aim.x, aim.y, 15)
				enter(PRESS, 0.4)
				Fx.shake(0.76)
				Fx.sound(self, "palm")
				Fx.burst(self, aim, PaletteLib.DUSK)
				if feet().distance_to(aim) < 53:
					harm(aim)
		PRESS:
			if time >= duration:
				if broken == 0:
					_arm = 1 - _arm
					_wind_y = feet().y
					enter(WIND, 0.74)
					Fx.sound(self, "draw")
				else:
					_inhale()
		WIND:
			if progress() < 0.6:
				_wind_y = feet().y
			if time >= duration:
				_swung = false
				palm = Vector2(-272 if _arm == 0 else 272, _wind_y)
				enter(SWEEP, 0.83)
				Fx.sound(self, "wing")
		SWEEP:
			_sweep()
		DRAW:
			if side == 0 and _notes < Run.stolen.size() and progress() > 0.21 + 0.19 * _notes:
				Fx.sound(self, "note%d" % Run.stolen[_notes])
				_notes += 1
			if time >= duration:
				_wave_hit = false
				_grabbed = false
				_reached = false
				crest = -180
				enter(TIDE, 1.22 if broken==0 else 1.06)
				Fx.sound(self, "surf" if first or side==0 else "umbra")
		TIDE:
			_undertow()
		HOLD:
			if time >= duration:
				if broken == 2:
					_stone_target = feet()
					_stone_hit = false
					fracture(body, 1.32, 1.38)
					Fx.sound(self, "tear")
				else:
					if not first:
						side = 1 - side if broken == 0 else (1 if caught[0] else 0)
					enter(RECOVER, 0.63)
		RECOVER:
			if time >= duration:
				_round()
		SIPHON:
			if time >= duration:
				_lost = -1
				if Run.crystals.is_empty():
					hero.set_physics_process(false)
					_source = feet()
					enter(DROP, 1.65)
					Fx.sound(self, "tear")
				else:
					_round()
		DROP:
			var t := progress()
			rig.open_rift(t)
			hero.position = position + _source.lerp(Vector2(0, 38), smoothstep(0, 0.49, t))
			hero.position.y += 42 * pow(smoothstep(0.52, 0.86, t), 2)
			hero.visible = t < 0.82
			if time >= duration:
				set_physics_process(false)
				exiled.emit()
				return
		FRACTURE, OPEN:
			_exposure(delta)
		SEAL:
			if time >= duration:
				# Only the last chain slips. The first arm stays occupied.
				caught[side] = false
				broken = 1
				core = Vector2.ZERO
				body = FACE
				enter(RECOVER, 0.63)
		FALL:
			if not _fused and progress() >= 0.68:
				_fused = true
				Fx.burst(self, Vector2(0,-12), WHITE)
				Fx.sound(get_parent(), "fuse")
			if time >= duration:
				set_physics_process(false)
				felled.emit()
				return
	_pose_rig()
	rig.current.queue_redraw()
	ground_art.queue_redraw()
	front_art.queue_redraw()
	_spell.queue_redraw()


func _round() -> void:
	_cycle += 1
	_arm = (_cycle-1)%2 if first else side
	if not Run.stolen.is_empty() and (first or broken > 0 or _cycle > 1):
		_element = Run.stolen.back() if first else Run.stolen[(_cycle+2)%4]
		_spell.texture = RelicLayer.ATLAS[_element]
		_spell.material = PaletteLib.make(Crystals.PALETTES[_element])
		_axis = body.direction_to(feet())
		_missiles.clear()
		enter(BORROW, 1.96)
		Fx.sound(self, "note%d" % _element)
	else:
		_raise()


func _raise() -> void:
	aim = feet()
	enter(LIFT, 1.03 if broken==0 else 0.86)
	Fx.sound(self, "awaken")


func _magic() -> void:
	# One borrowed move for each missing crystal. The drawing and collision
	# both consume these points. No projected paths are shown.
	_missiles.clear()
	if time < 0.52:
		_axis = body.direction_to(feet())
		return
	var t := (time-0.52) / (duration-0.52)
	var reach := 385.0 * t
	match _element:
		Crystals.Hue.EMBER:
			for j in range(-2,3):
				_missiles.append(body + _axis.rotated(j*0.32) * reach)
		Crystals.Hue.BRONZE:
			for j in range(-1,2):
				_missiles.append(body + _axis*reach*1.42 + _axis.orthogonal()*j*48)
		Crystals.Hue.TIDE:
			for j in range(-1,2):
				_missiles.append(body + _axis.rotated(j*0.28)*sin(PI*t)*270)
		Crystals.Hue.DREAM:
			for j in range(9):
				_missiles.append(body + _axis.rotated(j*TAU/9 + t*1.35)*reach*0.82)
	for point in _missiles:
		if point.distance_to(feet() - Player.STRIKE_HEIGHT) < (12 if _element == Crystals.Hue.DREAM else 16):
			harm(point)
			break
	if phase == BORROW and time >= duration:
		_missiles.clear()
		_raise()


func _sweep() -> void:
	var start := -272.0 if _arm==0 else 272.0
	palm = Vector2(lerpf(start, -start, smoothstep(0,1,progress())), _wind_y)
	if not _swung and absf(feet().x-palm.x)<40 and absf(feet().y-_wind_y)<30:
		_swung = true
		harm(palm)
	if phase == SWEEP and time >= duration:
		_inhale()


func _inhale() -> void:
	if first:
		side = 0
	_notes = 0
	enter(DRAW, 1.23 if broken == 0 else 1.04)
	Fx.sound(self, "charge" if side==0 else "umbra")


func _undertow() -> void:
	var t := progress()
	# A crest travels from the idol across the floor. A hand shadow instead
	# travels back toward it. Switching worlds does not dodge solid impacts.
	crest = lerpf(-173, 173, minf(1.0, t/0.90)) * (1 if side == 0 else -1)
	var passed := feet().y <= crest+8 if side == 0 else feet().y >= crest-8
	if passed and not _wave_hit:
		_wave_hit = true
		if first or Run.faded != (side==0):
			hero.danger(position + Vector2(0,crest), true)
			if phase != TIDE:
				return
	if first:
		# The first tide fills the whole chamber and outlasts any dodge.
		if t >= 1:
			hero.danger(position + FACE, true)
		return
	if not _reached and t >= 0.65:
		_reached = true
		_grabbed = echo.remaining > 0 and echo.gray == (side==1)
		aim = echo.position - position if _grabbed else feet()
	if time < duration:
		return
	var decoy := _grabbed and echo.matches(side==1, position + aim, 3.0)
	var clear := feet().distance_to(aim) >= 38 or hero.state == Player.State.DASH
	if not clear:
		harm(aim)
	if clear and decoy and not caught[side] and aim.distance_to(RINGS[side]) <= RADIUS:
		caught[side] = true
		echo.erase()
		success(RINGS[side])
		Fx.sound(self, "clasp")
	else:
		Fx.sound(self, "palm")
		Fx.shake(0.32)
	enter(HOLD, 0.49)


func _siphon(hue_id: int) -> void:
	_lost = hue_id
	_source = feet() - Vector2(0,14)
	_missiles.clear()
	Fx.sound(self, "rob")
	Fx.burst(self, _source, PaletteLib.tint(hue_id))
	enter(SIPHON, 1.64)


func _exposure(delta: float) -> void:
	var cracking := phase == FRACTURE
	var t := progress()
	var across := 1 if side == 1 else -1
	if cracking:
		body = FACE.lerp(Vector2(0,-21),smoothstep(0.33,0.77,t))
		core = body + Vector2(across*73*smoothstep(0.4,1.0,t), 44*smoothstep(0.33,0.92,t))
		if not _stone_hit and t > 0.72:
			_stone_hit = true
			Fx.sound(self, "palm")
			Fx.shake(0.72)
			Fx.burst(self,_stone_target,PaletteLib.DUSK)
			if feet().distance_to(_stone_target) < 33:
				harm(_stone_target)
	else:
		core = Vector2(across*73*cos(t*PI),23+31*sin(t*TAU))
	var spread := smoothstep(0.65,0.98,t) if cracking else 1.0
	hero.separate_from(position+core, 28*spread, delta)
	if time >= duration:
		if cracking:
			enter(OPEN, _window, 6)
			Fx.burst(self,core,WHITE)
			Fx.sound(self,"bloom")
		else:
			enter(SEAL,0.67,6)
			Fx.sound(self,"close")


func can_pierce(origin: Vector2) -> bool:
	return not first and broken == 2 and origin.distance_to(core) < 54


func intercept(a: Vector2, b: Vector2, radius: float) -> bool:
	for i in 2:
		var at := rig.hands[i].position
		if touches(a, b, at, radius + 38):
			block(at + at.direction_to(a)*29)
			return true
	if touches(a,b,body,radius+51):
		block(body+body.direction_to(a)*46)
		return true
	return false


func _finish() -> void:
	super._finish()
	duration = 2.78
	hero.set_physics_process(false)
	echo.erase()
	Run.set_faded(false)


func _draw() -> void:
	# This duel has its own multi-piece rig and moving shadows.
	pass


func _pose_rig() -> void:
	var t := progress()
	var face_frame := 2 + int(clock*1.6)%2
	var split := 0.0
	match phase:
		INTRO:
			face_frame = mini(3, int(t*4))
		LIFT, WIND, SIPHON:
			face_frame = 4
		PRESS, SWEEP, BORROW, DROP:
			face_frame = 3
		DRAW, TIDE:
			face_frame = 6
		FRACTURE:
			face_frame = 5
			split = smoothstep(0.20,0.79,t)
		OPEN:
			split = 1.0
		SEAL:
			split = 1.0-smoothstep(0.05,0.96,t)
			body = Vector2(0,-21).lerp(FACE,1.0-split)
			core = _last_core.lerp(FACE, 1.0 - split)
		FALL:
			split = 1.0
			body = Vector2(0,-21+56*smoothstep(0,0.65,t))
	rig.set_face(face_frame, body, split, _flash)
	rig.invoking = side if phase == DRAW else -1
	rig.breath = t
	for i in 2:
		var sign_x := -1 if i==0 else 1
		var at: Vector2 = REST[i] + Vector2(0, 65)
		var height := 60.0 + 4*sin(clock*2.2+i*PI)
		var grip := 0
		var raised := clampf(aim.y + 136, 44, 105)
		var origin := Vector2(_from[i].x, _from[i].y)
		if phase == INTRO:
			height = lerpf(-179,60, smoothstep(0.05,0.82,t))
			grip = 2 if t<0.55 else 0
		elif phase == FALL:
			at = RINGS[i]+Vector2(sign_x*(70 + 46*t),66*t)
			height = 35-34*t
			grip = 5-roundi(smoothstep(0.04,0.62,t)*3)
		elif caught[i]:
			at = RINGS[i] + Vector2(sign_x*70*split, -16*split)
			if phase == HOLD and side == i:
				at = aim.lerp(at, smoothstep(0, 0.36, t))
			height = 18
			grip = 5
		elif phase == LIFT and _arm==i:
			palm = at.lerp(aim, smoothstep(0.01,0.83,t))
			at = palm
			height = lerpf(60, raised, smoothstep(0, 0.83, t))
			grip = 1+mini(4,int(t*5))
		elif phase in [DIVE,PRESS] and _arm==i:
			at = aim
			height = lerpf(raised, 15, t*t) if phase == DIVE else 15+8*t
			grip = 5 if phase == DIVE else 6
		elif phase == WIND:
			if _arm == i:
				at = at.lerp(Vector2(sign_x*272,_wind_y),smoothstep(0,1,t))
				height = lerpf(60,31,t)
				grip = 2
			else:
				at = aim.lerp(at, smoothstep(0,1,t))
				height = lerpf(23,60,t)
				grip = 6-int(6*t)
		elif phase == SWEEP and _arm==i:
			at = palm
			height = 30.0
			grip = 3
		elif phase == DRAW:
			# The sweeping palm returns in an arc above the floor. The other
			# hand opens at the chin, then reaches down to collect the echo.
			var pull := smoothstep(0.0, 0.83, t)
			if side == i or first:
				at = Vector2(sign_x * (56 if first else 114), -36)
				height = 35
				grip = 2 if t > 0.44 else 1
				if i == 1 and not first:
					grip = roundi(lerpf(5, 2, smoothstep(0.12, 0.76, t)))
					height += 18 * sin(t*PI)
			at = origin.lerp(at, pull)
			height = lerpf(_from[i].z, height, pull) + sin(pull*PI)*38
		elif phase in [TIDE, HOLD] and (side == i or first):
			var reach := Vector2(sign_x * (56 if first else 114), -36)
			if first:
				at = reach
				height = 35
				grip = 2 + int(t*3)
			elif phase==TIDE:
				var swing := smoothstep(0.65,1.0,t)
				at = reach.lerp(aim,swing)
				height = lerpf(35,18,swing)
				grip = 2+roundi(3*swing)
			else:
				at = aim.lerp(at,smoothstep(0,1,t))
				height = lerpf(18,60,t)
				grip = 5-int(t*4)
		elif phase == SIPHON:
			var pull := smoothstep(0.09, 0.62, t)
			at = origin.lerp(at, pull)
			height = lerpf(_from[i].z, height, pull) + sin(pull*PI)*32
			grip = 6 - roundi(pull*4) if _from[i].z <= 31 else 2
			grip += roundi(3*smoothstep(0.64, 0.94, t))
		elif phase == DROP:
			var pull := smoothstep(0, 0.50, t)
			var spread := 46 + 77 * smoothstep(0.41, 0.79, t)
			at = origin.lerp(Vector2(spread*sign_x, 65), pull)
			height = lerpf(_from[i].z, 36, pull)
			grip = 5 - roundi(3*smoothstep(0.41, 0.71, t))
		elif phase == RECOVER:
			var pull := smoothstep(0, 0.9, t)
			at = origin.lerp(at, pull)
			height = lerpf(_from[i].z, height, pull) + sin(pull*PI)*12
			grip = roundi(4*(1-pull)) if _from[i].z < 35 else 0
		_pose[i] = Vector3(at.x, at.y, height)
		rig.set_arm(i, grip, at, height, caught[i])
	rig.update_ink(clock,feet(),_lost,_source,smoothstep(0.08,0.77,t),t if phase == FALL else 0.0)


func _draw_current() -> void:
	if phase == TIDE:
		var edge := 282 * sqrt(maxf(0.0, 1.0 - (crest/152.0)*(crest/152.0)))
		VesperArt.current(rig.current, side, int(clock*10), crest, edge)


func draw_ground() -> void:
	var t := progress()
	if phase == LIFT and t > 0.3:
		for i in 6:
			var drop := fposmod(t * 2 + i * 0.37, 1.0)
			var point := rig.hands[_arm].position
			point.y = lerpf(point.y + 17, aim.y, drop*drop)
			point.x += sin(i * 13.7) * (15 + drop*10)
			ground_art.stamp(20 + i%4, point, 0.0, 0.18)
	elif phase == PRESS:
		for i in 5:
			ground_art.stamp(28 + mini(3,int(t*4)),aim+Vector2(cos(i*TAU/5)*30,sin(i*TAU/5)*14))
	elif phase == SWEEP:
		for i in 3:
			ground_art.stamp(28 + i, palm + Vector2((-1 if _arm==0 else 1)*i*22, 2))
	elif phase == FRACTURE:
		if not _stone_hit:
			var f := clampf(t/0.72,0,1)
			var falling := FACE.lerp(_stone_target,f) - Vector2(0,sin(f*PI)*46)
			for i in 3:
				ground_art.stamp(23-i,falling+Vector2((i-1)*22,-9*(i%2)),roundf(f*6+i)*PI/6)
		elif t < 0.96:
			ground_art.stamp(28+mini(3,int((t-0.72)*16)),_stone_target)
	elif phase == DROP:
		for i in 4:
			ground_art.stamp(28+mini(3,int(4*t)), Vector2((i-1.5)*44,40+12*t))


func _draw_spell() -> void:
	if phase != BORROW:
		return
	if time<0.52:
		_spell.stamp(3 + int(time*11)%5, body + _axis*38)
		return
	for point in _missiles:
		var frame := int(clock*12)%4
		match _element:
			Crystals.Hue.EMBER:
				_spell.stamp(12+frame, point, _axis.angle()-PI/2)
			Crystals.Hue.BRONZE:
				_spell.stamp(16+frame, point, _axis.angle())
			Crystals.Hue.TIDE:
				_spell.stamp(20+frame, point)
			Crystals.Hue.DREAM:
				_spell.stamp(16+frame, point)
