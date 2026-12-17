class_name Titan
extends Node2D
## Origin is the middle of the clearing. Patterns, warnings and collision use
## this same coordinate system. The only lethal target is an exposed core.
signal felled

const ART := [
	preload("res://assets/sprites/titans/crown_index.png"),
	preload("res://assets/sprites/titans/chimer_index.png"),
	preload("res://assets/sprites/titans/ray_index.png"),
	preload("res://assets/sprites/titans/moth_index.png"),
]
const INTRO := &"intro"
const OPEN := &"open"
const FALL := &"fall"
const DANGER := PaletteLib.ENEMY_GLOW
const WHITE := PaletteLib.WHITE
const INK := PaletteLib.INK

var hue: int
var trial := false
var hero: Player
var phase := INTRO
var time := 0.0
var duration := 1.25
var clock := 0.0
var hint := ""
var body := Vector2(0, -22)
var core := Vector2.ZERO
var pigment: Color
var broken := 0
var required := 2
var pose := -1
var sprite := Sprite2D.new()
var surface := Node2D.new()
var material_swap: ShaderMaterial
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
	sprite.texture = ART[hue]
	material_swap = PaletteLib.make(Crystals.PALETTES[hue], false, 0.0)
	sprite.material = material_swap
	set_frame(sprite, 7)
	add_child(sprite)
	add_child(surface)
	surface.draw.connect(_foreground)
	sprite.position = body
	hint = "無傷試煉　一次受擊即失敗" if trial else Crystals.CLUES[hue]
	Fx.sound(self, "awaken")


func feet() -> Vector2:
	return hero.position - position


func progress() -> float:
	return clampf(time / duration, 0.0, 1.0)


func enter(state: StringName, length: float, cue: String, frame := -1) -> void:
	phase = state
	time = 0.0
	duration = length
	hint = cue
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
		OPEN:
			if time >= duration:
				recover()
		FALL:
			material_swap.set_shader_parameter("color_restore", 1.0 - progress())
			sprite.position = body + Vector2(0, roundf(24 * progress() * progress()))
			if time >= duration:
				set_physics_process(false)
				felled.emit()
				return
		_:
			advance(delta)
	if phase != FALL:
		sprite.position = body.round() + Vector2(0, roundf(1.5 * sin(clock * 4.0)) if pose == -1 else 0.0)
	set_frame(sprite, pose if pose >= 0 else int(clock * 6) % 4)
	queue_redraw()
	surface.queue_redraw()


func configure_trial() -> void:
	pass


func begin_pattern() -> void:
	pass


func advance(_delta: float) -> void:
	pass


func recover() -> void:
	begin_pattern()


func expose(at: Vector2, seconds := 2.8) -> void:
	core = at
	broken = required
	_flash = 0.65
	Fx.sound(self, "gong")
	Fx.shake(0.26)
	Fx.burst(self, core, pigment)
	enter(OPEN, seconds * (0.73 if trial else 1.0), "核心顯現　攻擊白色菱晶", 6)


func receive_sweep(a: Vector2, b: Vector2, radius: float, id: int) -> void:
	if _spent.has(id) or not hero.in_duel or hero.hp <= 0 or phase in [INTRO, FALL]:
		return
	a -= position
	b -= position
	if phase == OPEN:
		if touches(a, b, core, radius + 10):
			_spent[id] = true
			_flash = 1.0
			Fx.hitstop(0.14)
			Fx.shake(0.82)
			Fx.sound(self, "blast")
			for i in 5:
				Fx.burst(self, core + Vector2.RIGHT.rotated(i * TAU / 5) * 15, pigment if i % 2 else WHITE)
			enter(FALL, 0.82, "封印破碎", 6)
	elif intercept(a, b, radius):
		_spent[id] = true
	elif _clang <= 0 and touches(a, b, body, radius + 24):
		# An armored hit gives feedback without spending a spell that can
		# still reach the correct target farther along its path.
		_clang = 0.27
		Fx.burst(self, body + body.direction_to(a) * 21, PaletteLib.STONE_LIGHT)
		Fx.sound(self, "block")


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
	for j in 48:
		var angle := j * TAU / 48
		var pos := Vector2(cos(angle), sin(angle)) * Player.ARENA_RADIUS
		draw_rect(Rect2(pos.round() - Vector2.ONE, Vector2(3, 2)), pigment if j % 3 == 0 else PaletteLib.DUSK)
	for i in range(-6, 7):
		var w := roundi(sqrt(36 - i * i) * 6)
		draw_rect(Rect2(body.x - w, body.y + 34 + i, w * 2, 1), PaletteLib.SOOT)
	if phase != FALL:
		draw_ground()


func draw_ground() -> void:
	pass


func _foreground() -> void:
	if phase == OPEN:
		var r := 15 + roundi(sin(clock * 10) * 2)
		diamond(core, r, INK)
		diamond(core, r - 2, pigment)
		diamond(core, 9, WHITE)
		surface.draw_arc(core, 21, -PI/2, -PI/2 + TAU * (1 - progress()), 36, WHITE, 2)
	elif phase != FALL:
		if _clang > 0.12:
			surface.draw_arc(body, 31, 0, TAU, 9, WHITE, 2)
		draw_attack()


func draw_attack() -> void:
	pass


func diamond(at: Vector2, size: float, color: Color) -> void:
	var x := Vector2.RIGHT * size
	var y := Vector2.DOWN * size
	surface.draw_colored_polygon(PackedVector2Array([at-x, at-y, at+x, at+y]), color)


func warning(at: Vector2, radius: float, ratio: float) -> void:
	surface.draw_arc(at, radius, 0, TAU, 32, DANGER, 1)
	surface.draw_arc(at, radius * (1.0 - ratio), 0, TAU, 24, WHITE, 1)
	for i in 4:
		var n := Vector2.RIGHT.rotated(PI * 0.5 * i)
		surface.draw_line(at + n * (radius - 4), at + n * (radius + 3), DANGER, 2)


func beam(a: Vector2, b: Vector2, radius: float, live: bool) -> void:
	if live:
		surface.draw_line(a, b, DANGER, radius * 2)
		surface.draw_line(a, b, WHITE, radius)
	else:
		var offset := a.direction_to(b).orthogonal() * radius
		surface.draw_line(a + offset, b + offset, DANGER)
		surface.draw_line(a - offset, b - offset, DANGER)
		surface.draw_dashed_line(a, b, WHITE, 1, 5)
