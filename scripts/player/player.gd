class_name Player
extends CharacterBody2D

signal died
signal siphoned(hue: int)
signal cast_created(cast: WeaponCast)
signal perfect_dodge

enum State { MOVE, ATTACK, DASH, HURT, DEAD, VAULT }
enum Strike { CUT, RETURN, HEAVY, RUSH, COUNTER, CHARGE }

const SHEET := preload("res://assets/sprites/player/weaver_index.png")
const MAX_HP := 3
const SPEED := 144.0
const ACCEL := 1340.0
const DASH_TIME := 0.17
const COOLDOWN := 0.64
const CHARGE_TIME := 0.44
const ARENA_RADIUS := Vector2(268, 139)
const STRIKE_HEIGHT := Vector2(0, 9)

var hp := MAX_HP
var state := State.MOVE
var strike := Strike.CUT
var facing := Vector2.UP
var in_duel := false
var arena := Vector2.ZERO
var shield := false
var counter := 0.0
var empowered := 0.0
var dash_cd := 0.0
var spare := false
var rewind := 0.0
var held := 0.0
var invulnerable := 0.0
var sprite := Sprite2D.new()
var scarf := Line2D.new()
var blade := Line2D.new()
var _mat: ShaderMaterial
var _time := 0.0
var _fired := false
var _anim := 0.0
var _combo := 0
var _chain := 0.0
var _rush := 0.0
var _step_time := 0.0
var _flash := 0.0
var _attack_buffer := 0.0
var _dash_buffer := 0.0
var _startup := 0.0
var _recovery := 0.0
var _pigment := Crystals.EMPTY
var _dash_hue := Crystals.EMPTY
var _dash_dir := Vector2.ZERO
var _anchor := Vector2.ZERO
var _vault_to := Vector2.ZERO
var _altitude := 0.0
var _ignore_input := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD
	motion_mode = MOTION_MODE_FLOATING
	add_child(Shapes.circle(4, Vector2(0, -3)))
	add_child(Shadow.new(7))
	scarf.width = 3
	add_child(scarf)
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.offset = Vector2(0, -16)
	_mat = PaletteLib.make("ember", false, 0.0)
	sprite.material = _mat
	add_child(sprite)
	blade.width = 2
	add_child(blade)
	Run.colors_changed.connect(_on_colors_changed)
	_on_colors_changed()
	_animate(0)


func _on_colors_changed() -> void:
	var palette := str(Crystals.PALETTES[Run.weapon]) if Crystals.ALL.has(Run.weapon) else "ember"
	_mat.set_shader_parameter("palette", PaletteLib.strip(palette))
	_mat.set_shader_parameter("color_restore", 1.0 if Crystals.ALL.has(Run.weapon) else 0.0)
	spare = false
	rewind = 0.0
	empowered = 0.0
	held = 0.0


func place(at: Vector2, dueling: bool = false, center := Vector2.ZERO) -> void:
	position = at
	velocity = Vector2.ZERO
	facing = Vector2.UP
	arena = center
	in_duel = dueling
	hp = MAX_HP
	shield = Run.echoes.size() == 3 and Run.chapter in [Run.Chapter.VALLEY, Run.Chapter.ROOTS, Run.Chapter.DAWN]
	state = State.MOVE
	dash_cd = 0.0
	counter = 0.0
	_chain = 0.0
	_rush = 0.0
	_flash = 0.0
	_time = 0.0
	_altitude = 0.0
	invulnerable = 0.0
	_on_colors_changed()
	disarm()
	_animate(0)


func disarm() -> void:
	_attack_buffer = 0.0
	_dash_buffer = 0.0
	held = 0.0
	_ignore_input = 0.055


func vault(dest: Vector2) -> void:
	if state != State.MOVE or in_duel:
		return
	state = State.VAULT
	_time = 0.0
	_anchor = position
	_vault_to = dest
	facing = _snap8(position.direction_to(dest))
	velocity = Vector2.ZERO
	rewind = 0.0
	disarm()
	Fx.sound(self, "lift")


func _physics_process(delta: float) -> void:
	_time += delta
	_anim += delta
	_step_time -= delta
	_chain -= delta
	_rush -= delta
	counter = maxf(0.0, counter - delta)
	empowered = maxf(0.0, empowered - delta)
	rewind = maxf(0.0, rewind - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	_ignore_input -= delta
	if state == State.VAULT:
		var t := minf(1, _time / 0.57)
		position = _anchor.lerp(_vault_to, t)
		_altitude = roundf(-51 * sin(t * PI))
		if t >= 1:
			state = State.MOVE
			Fx.burst(get_parent(), position, PaletteLib.JADE)
			disarm()
		_animate(delta)
		return
	if state == State.DEAD:
		_animate(delta)
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _ignore_input <= 0:
		_buffer_input(delta)
	match state:
		State.MOVE:
			if input != Vector2.ZERO:
				facing = _snap8(input)
			velocity = velocity.move_toward(input * (SPEED if in_duel else 174.0), ACCEL * delta)
			if not _try_dash(input) and _attack_buffer > 0:
				if counter > 0:
					_start_attack(Strike.COUNTER)
				elif empowered > 0:
					_start_attack(Strike.CHARGE)
				elif _rush > 0:
					_start_attack(Strike.RUSH)
				else:
					_start_attack(_combo if _chain > 0 else Strike.CUT)
		State.ATTACK:
			_attack(delta, input)
		State.DASH:
			_dash(delta)
		State.HURT:
			velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
			if _time >= 0.20:
				state = State.MOVE
	move_and_slide()
	if in_duel:
		var q := (position - arena) / ARENA_RADIUS
		if q.length_squared() > 1:
			position = arena + q.normalized() * ARENA_RADIUS
	if state == State.MOVE and velocity.length() > 38 and _step_time <= 0:
		_step_time = 0.20
		Fx.sound(self, "step")
	_animate(delta)


func _buffer_input(delta: float) -> void:
	_attack_buffer -= delta
	_dash_buffer -= delta
	if Input.is_action_just_pressed("dash"):
		_dash_buffer = 0.13
	if Run.weapon < 0:
		return
	if Input.is_action_just_pressed("attack"):
		_attack_buffer = 0.24 if state == State.DASH else 0.14
	if Input.is_action_pressed("attack") and state in [State.MOVE, State.ATTACK]:
		if held < CHARGE_TIME and held + delta >= CHARGE_TIME:
			Fx.sound(self, "charge")
		held += delta
	else:
		if held >= CHARGE_TIME and state in [State.MOVE, State.ATTACK]:
			empowered = 0.24
			_attack_buffer = 0.24
		held = 0.0


func _start_attack(kind: int) -> void:
	_attack_buffer = 0.0
	strike = kind as Strike
	_fired = false
	_pigment = Run.weapon
	_combo = (kind + 1) % 3 if kind < 3 else 0
	_chain = 0.77
	_rush = 0.0
	counter = 0.0
	empowered = 0.0
	state = State.ATTACK
	_time = 0.0
	velocity *= 0.3
	_startup = 0.12 if strike == Strike.HEAVY else 0.05
	_recovery = 0.24 if _heavy() else 0.12
	if _pigment == Crystals.Hue.DREAM:
		_recovery += 0.085
	if strike == Strike.COUNTER:
		invulnerable = 0.29
	if strike == Strike.RUSH:
		velocity = facing * 188.0


func _heavy() -> bool:
	return strike in [Strike.HEAVY, Strike.COUNTER, Strike.CHARGE]


func _attack(delta: float, input: Vector2) -> void:
	if _time >= _startup and not _fired:
		_fired = true
		var cast := WeaponCast.new(_pigment, facing, strike in [Strike.CHARGE, Strike.COUNTER],
				strike == Strike.RETURN, strike == Strike.HEAVY)
		cast.position = position - STRIKE_HEIGHT
		get_parent().add_child(cast)
		cast_created.emit(cast)
		Fx.sound(self, "cut" if _pigment in [Crystals.Hue.EMBER, Crystals.MONO] else "throw")
	var end := _startup + 0.08
	var lunge := 105.0 if strike in [Strike.RETURN, Strike.RUSH] else 32.0
	if _pigment in [Crystals.Hue.TIDE, Crystals.Hue.DREAM]:
		lunge = 0.0
	velocity = velocity.move_toward(facing * lunge if _time < end else Vector2.ZERO, ACCEL * delta)
	if _time >= end and not _try_dash(input) and _time >= end + _recovery:
		state = State.MOVE


func _try_dash(input: Vector2) -> bool:
	if _dash_buffer <= 0:
		return false
	if rewind > 0:
		rewind = 0
		_dash_buffer = 0.0
		Fx.burst(get_parent(), position, PaletteLib.LILAC)
		position = _anchor
		velocity = Vector2.ZERO
		invulnerable = 0.20
		_rush = 0.18
		state = State.MOVE
		Fx.sound(self, "lift")
		return true
	if dash_cd > 0 and not spare:
		return false
	_dash_buffer = 0.0
	_dash_hue = Run.step
	_dash_dir = (input if input != Vector2.ZERO else facing).normalized()
	facing = _snap8(_dash_dir)
	state = State.DASH
	_time = 0.0
	_anchor = position
	held = 0.0
	spare = _dash_hue == Crystals.Hue.BRONZE and dash_cd <= 0
	dash_cd = COOLDOWN
	velocity = _dash_dir * 324
	_chain = 0.0
	Fx.sound(self, "dash")
	_ghost()
	return true


func _dash(delta: float) -> void:
	if int(_time * 24) != int((_time - delta) * 24):
		_ghost()
	if _time < DASH_TIME:
		return
	state = State.MOVE
	velocity = _dash_dir * SPEED
	_rush = 0.19
	if _dash_hue != Run.step:
		return
	match _dash_hue:
		Crystals.Hue.EMBER:
			empowered = 1.0
		Crystals.Hue.TIDE:
			invulnerable = maxf(invulnerable, 0.21)
		Crystals.Hue.DREAM:
			rewind = 1.0


func separate_from(point: Vector2, distance: float, delta: float) -> void:
	if not in_duel or state in [State.DASH, State.DEAD]:
		return
	var separation := position - STRIKE_HEIGHT - point
	var gap := distance - separation.length()
	if gap <= 0:
		return
	var normal := separation.normalized() if separation != Vector2.ZERO else -facing
	# Ease back into contact after dashing through a shell. The exposed
	# heart remains in reach of the starting sword even at full separation.
	position += normal * minf(gap, 335.0 * delta)


func danger(origin: Vector2, engulfing := false) -> void:
	if hp <= 0 or not in_duel:
		return
	if state == State.DASH and not engulfing:
		if _time <= 0.115 and counter <= 0:
			counter = 0.62
			Fx.sound(self, "parry")
			Fx.hitstop(0.045)
			perfect_dodge.emit()
		return
	if invulnerable > 0:
		return
	invulnerable = 0.95
	if shield:
		shield = false
		Fx.sound(self, "parry")
		Fx.burst(get_parent(), position, PaletteLib.JADE)
		return
	var lost := Run.steal() if Run.chapter == Run.Chapter.THEFT else Crystals.EMPTY
	if lost == Crystals.EMPTY:
		hp -= 1
	_flash = 1.0
	_time = 0.0
	velocity = origin.direction_to(position) * 155
	Fx.shake(0.48)
	Fx.hitstop(0.07)
	Fx.sound(self, "hurt")
	disarm()
	if hp == 0:
		state = State.DEAD
		Fx.burst(get_parent(), position, PaletteLib.tint(Run.weapon))
		died.emit()
	else:
		state = State.HURT
		if lost != Crystals.EMPTY:
			siphoned.emit(lost)


func _animate(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 6.0)
	var pulse := 0.4 if invulnerable > 0 and fmod(_anim, 0.15) < 0.07 else 0.0
	_mat.set_shader_parameter("flash", maxf(_flash, pulse))
	if state == State.DEAD:
		_mat.set_shader_parameter("color_restore", maxf(0.0, 1.0 - _time * 2))
	scarf.visible = hp > 0
	blade.visible = scarf.visible and Run.weapon >= 0
	var row := 1 if absf(facing.x) > absf(facing.y) + 0.01 else (2 if facing.y < 0 else 0)
	var frame := int(_anim * 5) % 4
	var angle := 0.85 if facing.x >= 0 else 2.29
	if velocity.length() > 12:
		frame = 4 + int(_anim * 14) % 6
	if state == State.ATTACK:
		var phase := _time / _startup * 2 if _time < _startup else 2 + minf(1, (_time - _startup) / 0.08) * 2
		if _time > _startup + 0.08:
			phase = 4 + (_time - _startup - 0.08) / _recovery * (4 if _heavy() else 2)
		frame = (22 if _heavy() else (16 if strike == Strike.RETURN else 10)) + mini(int(phase), 7 if _heavy() else 5)
		angle = facing.angle() + (-1 if strike == Strike.RETURN else 1) * clampf(phase - 3, -1.3, 1.3)
		if _pigment == Crystals.Hue.BRONZE:
			angle = facing.angle()
	elif state in [State.DASH, State.VAULT]:
		frame = 30 + mini(3, int(_time * 25))
	elif state in [State.HURT, State.DEAD]:
		frame = 34
	sprite.region_rect = Rect2(frame * 32 + 1, row * 32 + 1, 30, 30)
	sprite.flip_h = row == 1 and facing.x < 0
	sprite.position.y = _altitude
	var tail := -facing if velocity.length() > 12 else Vector2(-1, 0.35)
	if absf(tail.x) < 0.2:
		tail.x = -0.56
	var neck := Vector2(0, _altitude - 16)
	scarf.default_color = PaletteLib.tint(Run.step if Run.step >= 0 else Run.weapon)
	scarf.points = PackedVector2Array([neck, (neck + tail * 9 + Vector2(0, 2)).round(),
		(neck + tail * (24 if state == State.DASH else 17) + Vector2(0, sin(_anim * 11) * 2)).round()])
	var hand := Vector2(0, _altitude - 10) + Vector2.RIGHT.rotated(angle) * 6
	blade.default_color = PaletteLib.tint(Run.weapon)
	var length := 20 if Run.weapon == Crystals.Hue.BRONZE else 12
	blade.points = PackedVector2Array([hand.round(), (hand + Vector2.RIGHT.rotated(angle) * length).round()])
	blade.visible = blade.visible and Run.weapon in [Crystals.Hue.EMBER, Crystals.Hue.BRONZE, Crystals.MONO]
	queue_redraw()


func _draw() -> void:
	if hp <= 0:
		return
	if invulnerable > 0 and Run.step == Crystals.Hue.TIDE:
		draw_arc(Vector2(0, -12), 17, 0, TAU, 20, PaletteLib.JADE)
	if Run.weapon in [Crystals.Hue.DREAM, Crystals.Hue.TIDE]:
		var u := Vector2(10 if facing.x >= 0 else -10, _altitude - 10)
		var sides := 5 if Run.weapon == Crystals.Hue.DREAM else 12
		draw_arc(u, 5, 0, TAU, sides, PaletteLib.tint(Run.weapon), 2)
	if rewind > 0:
		draw_arc(_anchor - position, 12, 0, TAU, 6, PaletteLib.LILAC)
		draw_line(_anchor - position, Vector2.ZERO, PaletteLib.shade(Run.step))
	if held >= CHARGE_TIME or counter > 0 or empowered > 0:
		draw_arc(Vector2(0, -10), 17, 0, TAU, 8, PaletteLib.YELLOW)
	if dash_cd > 0:
		draw_rect(Rect2(-7, 2, 14, 2), PaletteLib.INK)
		draw_rect(Rect2(-7, 2, roundf(14 * (1 - dash_cd / COOLDOWN)), 1), PaletteLib.tint(Run.step))


func _ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.region_enabled = true
	ghost.region_rect = sprite.region_rect
	ghost.texture = sprite.texture
	ghost.flip_h = sprite.flip_h
	ghost.offset = sprite.offset
	ghost.position = position
	var m := PaletteLib.make("ember")
	m.set_shader_parameter("flash", 1.0)
	m.set_shader_parameter("flash_color", PaletteLib.tint(_dash_hue))
	ghost.material = m
	ghost.modulate.a = 0.48
	ghost.z_index = 0
	get_parent().add_child(ghost)
	get_parent().move_child(ghost, get_index())
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


static func _snap8(v: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(v.angle(), PI / 4.0))
