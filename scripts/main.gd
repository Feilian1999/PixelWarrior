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
	room.shifted.connect(cam.snap)
	_install_veil()
	hud = Hud.new()
	hud.world = room
	hud.travelled.connect(cam.snap)
	add_child(hud)
	var touch := TouchControls.new()
	touch.hud = hud
	add_child(touch)


func _install_veil() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/veil.gdshader")
	veil.material = ink
	layer.add_child(veil)
	veil.visible = Run.faded
	Run.veil_changed.connect(veil.set_visible)
