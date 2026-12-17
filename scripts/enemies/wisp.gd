class_name Wisp
extends Enemy
## 墨靈: keeps its distance, strafes, telegraphs and fires slow ink orbs.

const NEAR := 80.0
const FAR := 140.0
const TELEGRAPH := 0.45

var _fire_t := 1.5
var _tele := 0.0
var _strafe := 1.0


func _init() -> void:
	max_hp = 4
	speed = 40.0
	texture_path = "res://assets/sprites/enemies/wisp_index.png"
	orb_color = "yellow"
	orb_count = 2


func _setup() -> void:
	_fire_t = randf_range(1.0, 2.0)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func _ai(delta: float) -> Vector2:
	var to := player.global_position - global_position
	var n := to.normalized()
	var v: Vector2
	if to.length() < NEAR:
		v = -n * speed
	elif to.length() > FAR:
		v = n * speed
	else:
		v = n.orthogonal() * _strafe * speed * 0.6
	if randf() < delta * 0.4:
		_strafe = -_strafe
	sprite.position.y = roundf(sin(_t * 3.0) * 1.5)

	if _tele > 0.0:
		_tele -= delta
		glow(PaletteLib.ENEMY_GLOW, 0.7)
		v *= 0.2
		if _tele <= 0.0:
			_fire()
	else:
		_fire_t -= delta
		if _fire_t <= 0.0:
			_tele = TELEGRAPH
			_fire_t = randf_range(2.2, 2.8)
	return v


func _fire() -> void:
	var p := Projectile.new()
	var muzzle := position + Vector2(0, -12)
	p.position = muzzle
	p.dir = (player.global_position + Vector2(0, -8) - (global_position + Vector2(0, -12))).normalized()
	get_parent().add_child(p)


func _on_interrupted() -> void:
	_tele = 0.0
	_fire_t = maxf(_fire_t, 0.8)
