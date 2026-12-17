class_name Hurtbox
extends Area2D
## Receives hits. Owner listens to `hurt`.

signal avoided
signal hurt(info: HitInfo)

var invulnerable := false


func _init() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0


func receive(info: HitInfo) -> bool:
	if invulnerable:
		avoided.emit()
		return false
	hurt.emit(info)
	return true
