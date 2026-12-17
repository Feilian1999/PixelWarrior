class_name ShakeCamera
extends Camera2D
## Follow the traveller on the open paths and frame the entire dueling ground.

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
	if room.active >= 0:
		return Basin.SITES[room.active] - Vector2(0, 10)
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
