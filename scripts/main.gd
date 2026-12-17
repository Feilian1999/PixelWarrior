extends Node2D
## Vertical slice: one room, three waves. R restarts.

var room: Room
var player: Player
var hud: Hud


func _ready() -> void:
	Run.reset()
	var cam := ShakeCamera.new()
	cam.position = Vector2(240, 135)
	add_child(cam)

	room = Room.new()
	room.position = Vector2(0, Hud.BAR_H)
	add_child(room)

	player = Player.new()
	player.position = room.cell_center(Vector2i(15, 9))
	room.entities.add_child(player)

	hud = Hud.new()
	add_child(hud)
	hud.bind(player, room)

	player.died.connect(func() -> void: hud.show_message("你褪色了……", "按 R 重新開始"))
	room.cleared.connect(func() -> void: hud.show_message("色彩回來了", "房間已淨化／按 R 再玩一次"))
	room.start()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
