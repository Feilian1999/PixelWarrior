class_name Player
extends CharacterBody2D
## The color warrior. 8-direction movement, 4-direction sprites (left = mirrored side).
## Run colors (Run autoload) modify stats: red = damage + burn, yellow = speed,
## red + yellow = 熾閃 (explosions along the dash path).

signal hp_changed(hp: int, max_hp: int)
signal died

enum State { MOVE, ATTACK, DASH, HURT, DEAD }

const TEXTURES := {
	"down": "res://assets/sprites/player/player_idle_index.png",
	"up": "res://assets/sprites/player/player_up_index.png",
	"side": "res://assets/sprites/player/player_side_index.png",
}

const BASE_SPEED := 95.0
const ACCEL := 900.0
const DASH_SPEED := 270.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.65
const ATK_STARTUP := 0.06   # frame data, in seconds at attack-speed 1.0
const ATK_ACTIVE := 0.08
const ATK_RECOVERY := 0.14
const ATK_DAMAGE := 2
const MAX_HP := 6          # 3 hearts, 2 halves each
const HURT_TIME := 0.25
const INVULN_TIME := 0.9
const INPUT_BUFFER := 0.12

var hp := MAX_HP
var state := State.MOVE
var facing := Vector2.DOWN

var sprite: Sprite2D
var hurtbox: Hurtbox
var attack_box: Hitbox

var _mat: ShaderMaterial
var _textures := {}
var _t := 0.0          # time in current state
var _anim_t := 0.0
var _dash_cd := 0.0
var _invuln := 0.0
var _flash := 0.0
var _dash_dir := Vector2.ZERO
var _fx_t := 0.0
var _buffer := {"attack": 0.0, "dash": 0.0}


func _ready() -> void:
	add_to_group("player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD
	motion_mode = MOTION_MODE_FLOATING
	add_child(Shapes.circle(4, Vector2(0, -3)))
	add_child(Shadow.new(6))

	for k in TEXTURES:
		_textures[k] = load(TEXTURES[k]) if ResourceLoader.exists(TEXTURES[k]) else null
	sprite = Sprite2D.new()
	sprite.offset = Vector2(0, -16)
	_mat = PaletteLib.make(Run.dominant())
	sprite.material = _mat
	add_child(sprite)

	hurtbox = Hurtbox.new()
	hurtbox.collision_layer = Layers.PLAYER_HURT
	hurtbox.add_child(Shapes.circle(6, Vector2(0, -9)))
	hurtbox.hurt.connect(_on_hurt)
	add_child(hurtbox)

	attack_box = Hitbox.new()
	attack_box.collision_mask = Layers.ENEMY_HURT
	attack_box.origin = self
	attack_box.add_child(Shapes.rect(Vector2(20, 18)))
	add_child(attack_box)

	Run.colors_changed.connect(_on_colors_changed)
	_update_sprite()


# ---- stats from run colors ----

func move_speed() -> float:
	return BASE_SPEED * (1.0 + 0.12 * Run.level("yellow"))


func attack_speed() -> float:
	return 1.0 + 0.15 * Run.level("yellow")


func dash_cooldown() -> float:
	return DASH_COOLDOWN * (1.0 - 0.15 * Run.level("yellow"))


# ---- main loop ----

func _physics_process(delta: float) -> void:
	_anim_t += delta
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	for a in _buffer:
		_buffer[a] = INPUT_BUFFER if Input.is_action_just_pressed(a) else maxf(_buffer[a] - delta, 0.0)
	hurtbox.invulnerable = _invuln > 0.0 or state == State.DASH or state == State.DEAD

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	match state:
		State.MOVE:
			_state_move(delta, input)
		State.ATTACK:
			_state_attack(delta, input)
		State.DASH:
			_state_dash(delta)
		State.HURT:
			_t += delta
			velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
			if _t >= HURT_TIME:
				state = State.MOVE
		State.DEAD:
			velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
	move_and_slide()
	_animate(delta)


func _consume(action: String) -> bool:
	if _buffer[action] > 0.0:
		_buffer[action] = 0.0
		return true
	return false


func _state_move(delta: float, input: Vector2) -> void:
	if input != Vector2.ZERO:
		facing = _snap8(input)
	velocity = velocity.move_toward(input * move_speed(), ACCEL * delta)
	if _buffer.dash > 0.0 and _dash_cd <= 0.0:
		_consume("dash")
		_start_dash(input)
	elif _consume("attack"):
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	_t = 0.0
	velocity *= 0.3
	attack_box.position = facing * 13.0 + Vector2(0, -9)
	attack_box.rotation = facing.angle()
	attack_box.damage = ATK_DAMAGE + Run.level("red")
	attack_box.burn = Run.level("red") >= 1
	attack_box.knockback = 140.0
	var slash := Slash.new()
	slash.dir = facing
	slash.color = PaletteLib.THEME[Run.dominant()][1]
	add_child(slash)


func _state_attack(delta: float, input: Vector2) -> void:
	_t += delta * attack_speed()
	var hit_end := ATK_STARTUP + ATK_ACTIVE
	var lunge := facing * 40.0 if _t < hit_end else Vector2.ZERO
	velocity = velocity.move_toward(lunge, ACCEL * delta)
	attack_box.active = _t >= ATK_STARTUP and _t < hit_end
	# dash-cancel the recovery
	if _t >= hit_end and _buffer.dash > 0.0 and _dash_cd <= 0.0:
		_consume("dash")
		attack_box.active = false
		_start_dash(input)
	elif _t >= hit_end + ATK_RECOVERY:
		attack_box.active = false
		state = State.MOVE


func _start_dash(input: Vector2) -> void:
	_dash_dir = (input if input != Vector2.ZERO else facing).normalized()
	facing = _snap8(_dash_dir)
	state = State.DASH
	_t = 0.0
	_fx_t = 0.0
	_dash_cd = dash_cooldown()
	velocity = _dash_dir * DASH_SPEED
	if Run.has_mix():
		_spawn_explosion()


func _state_dash(delta: float) -> void:
	_t += delta
	_fx_t += delta
	velocity = _dash_dir * DASH_SPEED
	if _fx_t >= 0.04:
		_fx_t = 0.0
		_spawn_afterimage()
		if Run.has_mix() and int(_t / 0.04) % 2 == 0:
			_spawn_explosion()
	if _t >= DASH_TIME:
		state = State.MOVE
		velocity = _dash_dir * move_speed()


func _on_hurt(info: HitInfo) -> void:
	if state == State.DEAD:
		return
	hp = maxi(hp - info.damage, 0)
	hp_changed.emit(hp, MAX_HP)
	attack_box.active = false
	_flash = 1.0
	Fx.shake(0.45)
	Fx.hitstop(0.07)
	if hp == 0:
		_die()
		return
	state = State.HURT
	_t = 0.0
	velocity = info.knockback * 1.2
	_invuln = INVULN_TIME


func _die() -> void:
	state = State.DEAD
	died.emit()
	# the warrior loses their color too
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("color_restore", v), 1.0, 0.0, 0.8)
	tw.tween_property(sprite, "modulate:a", 0.35, 0.6)


# ---- visuals ----

func _animate(delta: float) -> void:
	_update_sprite()
	_flash = move_toward(_flash, 0.0, delta * 6.0)
	_mat.set_shader_parameter("flash", _flash)
	var bob := 0.0
	match state:
		State.MOVE:
			if velocity.length() > 10.0:
				bob = -1.0 if fmod(_anim_t * 8.0, 2.0) < 1.0 else 0.0
			else:
				bob = -1.0 if fmod(_anim_t * 1.5, 2.0) < 1.0 else 0.0
		State.ATTACK:
			if _t >= ATK_STARTUP and _t < ATK_STARTUP + ATK_ACTIVE:
				sprite.position = (facing * 2.0).round()
				return
	sprite.position = Vector2(0, bob)
	sprite.visible = state == State.DEAD or _invuln <= 0.0 or fmod(_anim_t, 0.12) < 0.08


func _update_sprite() -> void:
	var key := "down"
	if absf(facing.x) > absf(facing.y) + 0.01:
		key = "side"
	elif facing.y < 0.0:
		key = "up"
	sprite.texture = _textures[key] if _textures[key] else _textures.down
	sprite.flip_h = key == "side" and facing.x < 0.0


func _spawn_afterimage() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.flip_h = sprite.flip_h
	ghost.offset = sprite.offset
	ghost.position = position + sprite.position   # same parent as the player
	var m := PaletteLib.make(Run.dominant())
	m.set_shader_parameter("flash", 1.0)
	m.set_shader_parameter("flash_color", PaletteLib.THEME[Run.dominant()][1])
	ghost.material = m
	ghost.modulate.a = 0.55
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


func _spawn_explosion() -> void:
	var e := Explosion.new()
	e.position = position
	get_parent().add_child(e)


func _on_colors_changed() -> void:
	_mat.set_shader_parameter("palette", PaletteLib.PALETTES[Run.dominant()])


static func _snap8(v: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(v.angle(), PI / 4.0))
