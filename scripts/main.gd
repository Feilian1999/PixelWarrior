extends Node2D

var room: Room
var player: Player
var hud: Hud
var cam: ShakeCamera


func _ready() -> void:
	Run.reset()
	room = Room.new()
	add_child(room)
	player = room.player
	cam = ShakeCamera.new()
	cam.room = room
	add_child(cam)
	hud = Hud.new()
	hud.world = room
	hud.travelled.connect(cam.snap)
	add_child(hud)
	var touch := TouchControls.new()
	touch.hud = hud
	add_child(touch)
