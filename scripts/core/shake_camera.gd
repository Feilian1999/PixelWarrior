class_name ShakeCamera
extends Camera2D
## Keep the traveller in the safe part of the viewport and share focus with the action.

var trauma := 0.0
var room: Room
var _focus := Vector2.ZERO
var _noise := RandomNumberGenerator.new()


func _ready() -> void:
	_noise.seed = 513
	snap()


func snap() -> void:
	_focus = _target()
	position = _focus.round()
	reset_smoothing()


func _target() -> Vector2:
	if room.mirrors:
		return room.mirrors.position + room.mirrors.camera_focus()
	if room.boss:
		var duel := room.boss
		return duel.position + duel.camera_focus()
	var follow := room.player.position - Vector2(0, 24)
	var d := room.player.position.distance_to(Basin.SEED)
	var weight := smoothstep(66, 158, d)
	return (Basin.SEED - Vector2(0, 24)).lerp(follow, weight)


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	if room.process_mode != Node.PROCESS_MODE_DISABLED:
		_focus = _focus.lerp(_target(), 1.0 - exp(-delta * 10.0))
		position = _focus.round()
	trauma = maxf(trauma - delta * 2.5, 0.0)
	var s := trauma * trauma * 5.0
	offset = Vector2(_noise.randf_range(-s, s), _noise.randf_range(-s, s)).round()
