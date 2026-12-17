class_name Husk
extends Enemy
## 空殼: walks at the player, telegraphs, then lunges. Hitting it during the windup cancels the lunge.

enum Phase { CHASE, WINDUP, LUNGE, RECOVER }

const LUNGE_RANGE := 46.0
const WINDUP_TIME := 0.5
const LUNGE_TIME := 0.24
const LUNGE_SPEED := 190.0
const RECOVER_TIME := 0.7

var phase := Phase.CHASE
var _pt := 0.0
var _lunge_dir := Vector2.ZERO
var _hit: Hitbox


func _init() -> void:
	max_hp = 6
	speed = 42.0
	texture_path = "res://assets/sprites/enemies/husk_index.png"
	orb_color = "red"
	orb_count = 2


func _setup() -> void:
	_hit = Hitbox.new()
	_hit.collision_mask = Layers.PLAYER_HURT
	_hit.damage = 1
	_hit.knockback = 160.0
	_hit.origin = self
	_hit.add_child(Shapes.circle(8, Vector2(0, -9)))
	add_child(_hit)


func _ai(delta: float) -> Vector2:
	_pt += delta
	var to := player.global_position - global_position
	match phase:
		Phase.CHASE:
			if to.length() < LUNGE_RANGE and _pt > 0.3:
				_enter(Phase.WINDUP)
				_lunge_dir = to.normalized()
				return Vector2.ZERO
			return to.normalized() * speed
		Phase.WINDUP:
			glow(PaletteLib.ENEMY_GLOW, 0.5)
			sprite.position.x = float(randi_range(-1, 1))
			if _pt >= WINDUP_TIME:
				sprite.position.x = 0.0
				_hit.active = true
				_enter(Phase.LUNGE)
		Phase.LUNGE:
			if _pt >= LUNGE_TIME:
				_hit.active = false
				_enter(Phase.RECOVER)
			else:
				return _lunge_dir * LUNGE_SPEED * (1.0 - 0.5 * _pt / LUNGE_TIME)
		Phase.RECOVER:
			if _pt >= RECOVER_TIME:
				_enter(Phase.CHASE)
	return Vector2.ZERO


func _enter(p: Phase) -> void:
	phase = p
	_pt = 0.0


func _on_interrupted() -> void:
	if phase == Phase.WINDUP:
		sprite.position.x = 0.0
		_enter(Phase.RECOVER)
		_pt = 0.2


func _on_die() -> void:
	_hit.active = false
