extends Node
## A pilgrimage lasts until an explicit new journey. Death only resets the duel.
signal colors_changed
signal progress_changed

var crystals: Array[int] = []
var defeated: Array[int] = []
var echoes: Array[int] = []
var flawless: Array[int] = []
var weapon := Crystals.EMPTY
var step := Crystals.EMPTY
var world_restore := 0.0


func reset() -> void:
	weapon = Crystals.EMPTY
	step = Crystals.EMPTY
	crystals.clear()
	defeated.clear()
	echoes.clear()
	flawless.clear()
	Engine.time_scale = 1.0
	Fx._hitstops = 0
	_restore()
	colors_changed.emit()


func _restore() -> void:
	world_restore = float(defeated.size()) / Crystals.ALL.size()
	RenderingServer.global_shader_parameter_set("world_restore", world_restore)
	progress_changed.emit()


func take_seed() -> void:
	if not crystals.is_empty():
		return
	weapon = Crystals.Hue.EMBER
	crystals.append(weapon)
	colors_changed.emit()
	_restore()


func can_challenge(hue: int) -> bool:
	if weapon == Crystals.EMPTY or not Crystals.ALL.has(hue):
		return false
	return hue != Crystals.Hue.EMBER or crystals.size() == Crystals.ALL.size()


func victory(hue: int, trial := false) -> void:
	if trial and defeated.has(hue) and not flawless.has(hue):
		flawless.append(hue)
		progress_changed.emit()
	if defeated.has(hue) or not can_challenge(hue):
		return
	defeated.append(hue)
	if not crystals.has(hue):
		crystals.append(hue)
		if step == Crystals.EMPTY:
			step = hue
		colors_changed.emit()
	_restore()


func equip(slot: int, hue: int) -> bool:
	if not crystals.has(hue) or slot not in [0, 1]:
		return false
	if (slot == 0 and step == hue) or (slot == 1 and weapon == hue):
		return swap()
	if slot == 0:
		weapon = hue
	else:
		step = hue
	colors_changed.emit()
	return true


func swap() -> bool:
	if step == Crystals.EMPTY:
		return false
	var old := weapon
	weapon = step
	step = old
	colors_changed.emit()
	return true


func remember(index: int) -> void:
	if index not in [0, 1, 2] or echoes.has(index):
		return
	echoes.append(index)
	progress_changed.emit()


func complete() -> bool:
	return defeated.size() == Crystals.ALL.size()
