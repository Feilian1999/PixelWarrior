class_name Projectile
extends Area2D
## Slow ink orb. Passes through the player while they are invulnerable (dash).

var dir := Vector2.RIGHT
var speed := 105.0
var damage := 1
var _life := 3.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER_HURT | Layers.WORLD
	monitorable = false
	add_child(Shapes.circle(3))
	area_entered.connect(_on_area)
	body_entered.connect(func(_b: Node) -> void: queue_free())


func _physics_process(delta: float) -> void:
	_t += delta
	position += dir * speed * delta
	if _t >= _life:
		queue_free()
	queue_redraw()


func _on_area(a: Area2D) -> void:
	if a is Hurtbox:
		var info := HitInfo.new()
		info.damage = damage
		info.knockback = dir * 100.0
		info.source = self
		if (a as Hurtbox).receive(info):
			queue_free()


func _draw() -> void:
	var pulse := 1.0 if fmod(_t * 10.0, 2.0) < 1.0 else 0.0
	draw_circle(Vector2.ZERO, 3.0 + pulse, PaletteLib.ENEMY_DARK)
	draw_circle(Vector2.ZERO, 2.0, PaletteLib.ENEMY_GLOW)
	draw_rect(Rect2(-1, -1, 1, 1), PaletteLib.STONE_LIGHT)
