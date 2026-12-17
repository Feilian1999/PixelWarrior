class_name Enemy
extends CharacterBody2D
## Base for hollow (color-drained) enemies. Subclasses set stats in _init()
## and implement _ai(delta) -> desired velocity.

signal died(enemy: Enemy)

const HOLLOW_RESTORE := 0.15   # enemies show only a hint of color until they die

var max_hp := 4
var hp := 4
var speed := 40.0
var texture_path := ""
var orb_color := "red"
var orb_count := 2

var sprite: Sprite2D
var hurtbox: Hurtbox
var mat: ShaderMaterial
var player: Player
var dead := false

var _t := 0.0
var _knock := Vector2.ZERO
var _flash := 0.0
var _burn_t := 0.0
var _burn_tick := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.ENEMY
	motion_mode = MOTION_MODE_FLOATING
	hp = max_hp
	add_child(Shapes.circle(5, Vector2(0, -3)))
	add_child(Shadow.new(7))

	sprite = Sprite2D.new()
	sprite.texture = load(texture_path)
	sprite.offset = Vector2(0, -16)
	mat = PaletteLib.make("ruins", false, HOLLOW_RESTORE)
	sprite.material = mat
	add_child(sprite)

	hurtbox = Hurtbox.new()
	hurtbox.collision_layer = Layers.ENEMY_HURT
	hurtbox.add_child(Shapes.circle(8, Vector2(0, -11)))
	hurtbox.hurt.connect(_on_hurt)
	add_child(hurtbox)

	player = get_tree().get_first_node_in_group("player") as Player
	_setup()


func _setup() -> void:
	pass


func _ai(_delta: float) -> Vector2:
	return Vector2.ZERO


func _on_interrupted() -> void:
	pass


func _on_die() -> void:
	pass


func _physics_process(delta: float) -> void:
	if dead:
		return
	_t += delta
	_tick_burn(delta)
	_flash = move_toward(_flash, 0.0, delta * 6.0)
	mat.set_shader_parameter("flash", _flash)
	var desired := Vector2.ZERO
	if player and player.state != Player.State.DEAD:
		desired = _ai(delta)
		sprite.flip_h = player.global_position.x < global_position.x
	_knock = _knock.move_toward(Vector2.ZERO, 600.0 * delta)
	velocity = desired + _knock
	move_and_slide()


func glow(color: Color, amount: float) -> void:
	_flash = maxf(_flash, amount)
	mat.set_shader_parameter("flash_color", color)


func _on_hurt(info: HitInfo) -> void:
	if dead:
		return
	_knock = info.knockback
	if info.burn:
		_burn_t = 2.0
	Fx.hitstop(0.04)
	Fx.shake(0.15)
	_on_interrupted()
	_damage(info.damage, PaletteLib.WHITE)


func _damage(n: int, flash_color: Color) -> void:
	hp -= n
	_flash = 1.0
	mat.set_shader_parameter("flash_color", flash_color)
	if hp <= 0:
		_die()


func _tick_burn(delta: float) -> void:
	if _burn_t <= 0.0:
		return
	_burn_t -= delta
	_burn_tick += delta
	if _burn_tick >= 0.5:
		_burn_tick = 0.0
		_damage(1, PaletteLib.RED_HOT)


func _die() -> void:
	if dead:
		return
	dead = true
	hurtbox.invulnerable = true
	collision_layer = 0
	_on_die()
	var world := get_parent()
	for i in orb_count:
		var orb := ColorOrb.new()
		orb.color_key = orb_color
		orb.position = position + Vector2(0, -8)
		world.add_child.call_deferred(orb)
	var burst := ColorBurst.new()
	burst.color = PaletteLib.THEME[orb_color][1]
	burst.position = position + Vector2(0, -12)
	world.add_child.call_deferred(burst)
	died.emit(self)
	# the color it was holding floods back for a moment, then it crumbles
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("color_restore", v), HOLLOW_RESTORE, 1.0, 0.15)
	tw.tween_property(sprite, "scale", Vector2(1.3, 0.4), 0.2)
	tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2)
	tw.tween_callback(queue_free)
