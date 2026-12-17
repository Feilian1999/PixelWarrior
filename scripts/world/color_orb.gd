class_name ColorOrb
extends Node2D
## Dropped color. Pops out, then is pulled into the player and feeds the Run.

const MAGNET_RANGE := 56.0
const PICKUP_RANGE := 7.0
const ARM_TIME := 0.35

var color_key := "red"
var _vel := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	_vel = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(40.0, 70.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Player
	var pulled := false
	if player and player.state != Player.State.DEAD and _t > ARM_TIME:
		var d := player.global_position + Vector2(0, -8) - global_position
		if d.length() < PICKUP_RANGE:
			Run.add_orb(color_key)
			queue_free()
			return
		if d.length() < MAGNET_RANGE or _t > 2.5:
			_vel = _vel.move_toward(d.normalized() * 220.0, 900.0 * delta)
			pulled = true
	if not pulled:
		_vel = _vel.move_toward(Vector2.ZERO, 200.0 * delta)
	position += _vel * delta
	queue_redraw()


func _draw() -> void:
	var cols: Array = PaletteLib.THEME[color_key]
	var y := roundf(sin(_t * 6.0))
	draw_rect(Rect2(-1, -3 + y, 2, 6), cols[0])
	draw_rect(Rect2(-2, -2 + y, 4, 4), cols[0])
	draw_rect(Rect2(-1, -2 + y, 2, 3), cols[1])
	draw_rect(Rect2(-1, -2 + y, 1, 1), PaletteLib.WHITE)
