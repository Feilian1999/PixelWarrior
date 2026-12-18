class_name Titan
extends Node2D
## All encounter positions are relative to the site. The shell, moving heart,
## weapon sweeps and impact art share these coordinates.
signal felled

const ART := [
	preload("res://assets/sprites/titans/crown_index.png"),
	preload("res://assets/sprites/titans/chimer_index.png"),
	preload("res://assets/sprites/titans/ray_index.png"),
	preload("res://assets/sprites/titans/moth_index.png"),
]
const INTRO := &"intro"
const FRACTURE := &"fracture"
const OPEN := &"open"
const SEAL := &"seal"
const FALL := &"fall"
const WHITE := PaletteLib.WHITE
const INK := PaletteLib.INK
const HEART_RADIUS := 7.0

var hue: int
var trial := false
var hero: Player
var phase := INTRO
var time := 0.0
var duration := 1.25
var clock := 0.0
var body := Vector2(0, -22)
var core := Vector2.ZERO
var pigment: Color
var broken := 0
var required := 2
var pose := -1
var sprite: Sprite2D
var ground_art := RelicLayer.new()
var front_art := RelicLayer.new()
var material_swap: ShaderMaterial
var _window := 0.0
var _flash := 0.0
var _spent := {}
var _clang := 0.0


static func set_frame(image: Sprite2D, frame: int) -> void:
	image.region_enabled = true
	image.region_rect = Rect2((frame % 4) * 128 + 1, (frame / 4) * 128 + 1, 126, 126)


func _ready() -> void:
	add_to_group("titans")
	if trial:
		configure_trial()
	pigment = PaletteLib.tint(hue)
	ground_art.configure(hue, draw_ground)
	add_child(ground_art)
	sprite = Sprite2D.new()
	sprite.texture = ART[hue]
	material_swap = PaletteLib.make(Crystals.PALETTES[hue], false, 0.0)
	sprite.material = material_swap
	set_frame(sprite, 7)
	add_child(sprite)
	front_art.configure(hue, _foreground)
	add_child(front_art)
	sprite.position = body
	Fx.sound(self, "awaken")


func feet() -> Vector2:
	return hero.position - position


func attention() -> Vector2:
	return core if heart_active() else body


func camera_focus() -> Vector2:
	var player := feet() - Vector2(0, 13)
	var focus := player.lerp(attention(), 0.48)
	var margin := Vector2(160, 79)
	focus = focus.clamp(player - margin, player + margin)
	return focus.clamp(Vector2(-117, -76), Vector2(117, 64))


func heart_active() -> bool:
	return phase in [FRACTURE, OPEN, SEAL]


func progress() -> float:
	return clampf(time / duration, 0.0, 1.0)


func enter(state: StringName, length: float, frame := -1) -> void:
	phase = state
	time = 0.0
	duration = length
	pose = frame


func _physics_process(delta: float) -> void:
	if hero.hp <= 0:
		return
	time += delta
	clock += delta
	_clang -= delta
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	material_swap.set_shader_parameter("flash", _flash)
	match phase:
		INTRO:
			material_swap.set_shader_parameter("color_restore", progress())
			pose = 7 if time < 0.40 else -1
			if time >= duration:
				begin_pattern()
		FRACTURE, OPEN:
			move_heart(delta)
			var spread := smoothstep(0.66, 0.96, progress()) if phase == FRACTURE else 1.0
			hero.separate_from(position + core, 30.0 * spread, delta)
			if time >= duration:
				if phase == FRACTURE:
					enter(OPEN, _window, 6)
					Fx.sound(self, "bloom")
					Fx.burst(self, core, WHITE)
				else:
					enter(SEAL, 0.32, 6)
					Fx.sound(self, "close")
		SEAL:
			if time >= duration:
				recover()
		FALL:
			material_swap.set_shader_parameter("color_restore", 1.0 - progress())
			sprite.position = body.round() + Vector2(0, roundf(24 * progress() * progress()))
			if time >= duration:
				set_physics_process(false)
				felled.emit()
				return
		_:
			advance(delta)
	if phase != FALL:
		sprite.position = body.round() + Vector2(0, roundf(1.5 * sin(clock * 4.0)) if pose == -1 else 0.0)
	set_frame(sprite, animation_frame())
	queue_redraw()
	front_art.queue_redraw()
	ground_art.queue_redraw()


func animation_frame() -> int:
	return pose if pose >= 0 else int(clock * 6) % 4


func configure_trial() -> void:
	pass


func begin_pattern() -> void:
	pass


func advance(_delta: float) -> void:
	pass


func recover() -> void:
	begin_pattern()


func fracture(at: Vector2, windup: float, window: float) -> void:
	core = at
	broken = required
	_window = window * (0.78 if trial else 1.0)
	_flash = 0.48
	Fx.sound(self, "gong")
	Fx.shake(0.32)
	Fx.burst(self, core, pigment)
	enter(FRACTURE, windup, 6)


func move_heart(_delta: float) -> void:
	pass


func receive_sweep(a: Vector2, b: Vector2, radius: float, id: int, origin: Vector2) -> void:
	if _spent.has(id) or not hero.in_duel or hero.hp <= 0 or phase in [INTRO, FALL]:
		return
	a -= position
	b -= position
	if heart_active():
		if touches(a, b, core, radius + HEART_RADIUS):
			_spent[id] = true
			if phase == OPEN and can_pierce(origin):
				_finish()
			else:
				block(core + core.direction_to(origin) * 10)
		elif phase == OPEN and intercept_decoy(a, b, radius):
			_spent[id] = true
	elif intercept(a, b, radius):
		_spent[id] = true
	elif touches(a, b, body, radius + 24):
		block(body + body.direction_to(a) * 21)


func _finish() -> void:
	_flash = 1.0
	Fx.hitstop(0.14)
	Fx.shake(0.82)
	Fx.sound(self, "blast")
	for i in 5:
		Fx.burst(self, core + Vector2.RIGHT.rotated(i * TAU / 5) * 15, pigment if i % 2 else WHITE)
	enter(FALL, 0.82, 6)


func block(at: Vector2) -> void:
	if _clang > 0:
		return
	_clang = 0.23
	Fx.burst(self, at, PaletteLib.STONE_LIGHT)
	Fx.sound(self, "block")


func can_pierce(_origin: Vector2) -> bool:
	return true


func intercept_decoy(_a: Vector2, _b: Vector2, _radius: float) -> bool:
	return false


func intercept(_a: Vector2, _b: Vector2, _radius: float) -> bool:
	return false


static func touches(a: Vector2, b: Vector2, at: Vector2, radius: float) -> bool:
	var nearest := a if a == b else Geometry2D.get_closest_point_to_segment(at, a, b)
	return nearest.distance_squared_to(at) <= radius * radius


func harm(origin: Vector2) -> void:
	hero.danger(position + origin)


func success(at: Vector2) -> void:
	broken += 1
	_flash = 0.55
	Fx.burst(self, at, pigment)
	Fx.sound(self, "parry")
	Fx.shake(0.24)


func _draw() -> void:
	for i in range(-6, 7):
		var w := roundi(sqrt(36 - i * i) * 6)
		draw_rect(Rect2(roundf(body.x) - w, roundf(body.y) + 34 + i, w * 2, 1), PaletteLib.SOOT)
	if phase == FALL:
		# Colored splinters land under the collapsing shell.
		for i in 28:
			var angle := TAU * i / 28
			var q := core + Vector2(cos(angle), sin(angle) * 0.62) * (42 + i % 6 * 15) * progress()
			q.y += 28 * progress() - 36 * sin(PI * progress())
			draw_rect(Rect2(q.round(), Vector2(3, 2)), pigment if i % 3 else WHITE)
	else:
		draw_motion()


func draw_motion() -> void:
	pass


func draw_ground() -> void:
	pass


func _foreground() -> void:
	if phase == FALL:
		return
	draw_attack()
	if heart_active():
		var frame := 0
		if phase == FRACTURE:
			frame = clampi(int(3.0 - (duration - time) * 12), 0, 2)
		elif phase == OPEN:
			frame = 3 + int(time * 14) % 5
		elif phase == SEAL:
			frame = 2 - mini(2, int(progress() * 3))
		front_art.stamp(frame, core)


func draw_attack() -> void:
	pass
