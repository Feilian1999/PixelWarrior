class_name Hitbox
extends Area2D
## Deals a hit to each overlapping Hurtbox once per activation.

var damage := 1
var knockback := 120.0
var burn := false
## Knockback is pushed away from this node (defaults to the hitbox itself).
var origin: Node2D
var active := false:
	set(v):
		if v == active:
			return
		active = v
		set_deferred("monitoring", v)
		if v:
			_already.clear()

var _already: Array[Area2D] = []


func _init() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0


func _physics_process(_delta: float) -> void:
	if not active or not monitoring:
		return
	for a in get_overlapping_areas():
		if a is Hurtbox and not _already.has(a):
			_already.append(a)
			var info := HitInfo.new()
			info.damage = damage
			info.burn = burn
			info.source = self
			var from := origin.global_position if origin else global_position
			info.knockback = (a.global_position - from).normalized() * knockback
			(a as Hurtbox).receive(info)
