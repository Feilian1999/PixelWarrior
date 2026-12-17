class_name Explosion
extends Node2D
## 熾閃 (red + yellow): small blast that damages and ignites enemies.

const LIFE := 0.3
const RADIUS := 14.0

var _t := 0.0
var _hit: Hitbox


func _ready() -> void:
	_hit = Hitbox.new()
	_hit.collision_mask = Layers.ENEMY_HURT
	_hit.damage = 2
	_hit.burn = true
	_hit.knockback = 90.0
	_hit.position = Vector2(0, -6)
	_hit.add_child(Shapes.circle(RADIUS))
	add_child(_hit)
	_hit.active = true


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.1:
		_hit.active = false
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var p := _t / LIFE
	var c := Vector2(0, -6)
	var r := 4.0 + RADIUS * p
	if p < 0.35:
		draw_circle(c, r, PaletteLib.FIRE)
		draw_circle(c, r * 0.5, PaletteLib.WHITE)
	else:
		draw_arc(c, r, 0.0, TAU, 16, PaletteLib.RED_HOT, 2.0, false)
