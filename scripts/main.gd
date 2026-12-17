extends Node2D
## Vertical-slice sandbox. For now: shows the palette-swap / color-restore mechanic.
## Press attack (J / Space) to toggle between 褪色 and full color.

@onready var player: Sprite2D = $Player
var _restored := true


func _ready() -> void:
	player.position = get_viewport_rect().size / 2.0
	if "--faded" in OS.get_cmdline_user_args():  # debug: start in 褪色 state
		_restored = false
		(player.material as ShaderMaterial).set_shader_parameter("color_restore", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		_restored = not _restored
		var mat := player.material as ShaderMaterial
		create_tween().tween_method(
			func(v: float) -> void: mat.set_shader_parameter("color_restore", v),
			mat.get_shader_parameter("color_restore"), 1.0 if _restored else 0.0, 0.8)
