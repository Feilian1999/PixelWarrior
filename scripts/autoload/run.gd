extends Node
## A pilgrimage lasts until an explicit new journey. Death only resets the duel.
signal colors_changed
signal progress_changed
signal veil_changed(gray: bool)

enum Chapter { VALLEY, ROOTS, THEFT, MIRRORS, ASCENT, RETURN, REMATCH, DAWN }
var chapter := Chapter.VALLEY
var faded := false
var stolen: Array[int] = []
var _kept_build := Vector2i(-1, -1)
var _kept_crystals: Array[int] = []

var crystals: Array[int] = []
var defeated: Array[int] = []
var echoes: Array[int] = []
var flawless: Array[int] = []
var weapon := Crystals.EMPTY
var step := Crystals.EMPTY
var world_restore := 0.0


func reset() -> void:
	chapter = Chapter.VALLEY
	_kept_build = Vector2i(-1, -1)
	_kept_crystals.clear()
	stolen.clear()
	set_faded(false)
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
	var missing := stolen.size() if chapter == Chapter.THEFT else 0
	world_restore = 0.0 if faded else float(defeated.size() - missing) / Crystals.ALL.size()
	RenderingServer.global_shader_parameter_set("world_restore", world_restore)
	progress_changed.emit()


func take_seed() -> void:
	if chapter != Chapter.VALLEY or not crystals.is_empty():
		return
	weapon = Crystals.Hue.EMBER
	crystals.append(weapon)
	colors_changed.emit()
	_restore()


func can_challenge(hue: int) -> bool:
	if chapter not in [Chapter.VALLEY, Chapter.ROOTS, Chapter.DAWN] or weapon == Crystals.EMPTY or not Crystals.ALL.has(hue):
		return false
	return hue != Crystals.Hue.EMBER or complete() or crystals.size() == Crystals.ALL.size()


func victory(hue: int, trial := false) -> void:
	if trial and defeated.has(hue) and not flawless.has(hue):
		flawless.append(hue)
		progress_changed.emit()
	if defeated.has(hue) or not can_challenge(hue):
		return
	defeated.append(hue)
	if guardians_cleared():
		chapter = Chapter.ROOTS
	if not crystals.has(hue):
		crystals.append(hue)
		if step == Crystals.EMPTY:
			step = hue
		colors_changed.emit()
	_restore()


func equip(slot: int, hue: int) -> bool:
	if not owns_style(hue) or slot not in [0, 1]:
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


func guardians_cleared() -> bool:
	return defeated.size() == Crystals.ALL.size()


func complete() -> bool:
	return chapter == Chapter.DAWN


func owns_style(hue: int) -> bool:
	return Crystals.ALL.has(hue) and (complete() or crystals.has(hue))


func knows_fade() -> bool:
	return crystals.has(Crystals.MONO)


func set_faded(value: bool) -> void:
	if faded == value:
		return
	faded = value
	_restore()
	veil_changed.emit(value)


func enter_depths() -> bool:
	if chapter == Chapter.ROOTS:
		_kept_build = Vector2i(weapon, step)
		_kept_crystals.assign(crystals)
		chapter = Chapter.THEFT
	elif chapter == Chapter.RETURN:
		# Carry the world chosen at the tree through the doorway.
		chapter = Chapter.REMATCH
	else:
		return false
	return true


func steal() -> int:
	if chapter != Chapter.THEFT or crystals.is_empty():
		return Crystals.EMPTY
	# Keep the equipped weapon until the last blow, even after a swap.
	var lost := step if step != Crystals.EMPTY else weapon
	for hue in crystals:
		if hue != weapon and hue != step:
			lost = hue
			break
	crystals.erase(lost)
	stolen.append(lost)
	if lost == step:
		step = Crystals.EMPTY
	if lost == weapon:
		weapon = Crystals.EMPTY
	colors_changed.emit()
	_restore()
	return lost


func enter_mirrors() -> void:
	if chapter != Chapter.THEFT or not crystals.is_empty():
		return
	_kept_crystals.clear()
	chapter = Chapter.MIRRORS
	_restore()


func learn_fade() -> void:
	if chapter != Chapter.MIRRORS:
		return
	chapter = Chapter.ASCENT
	crystals.append(Crystals.MONO)
	weapon = Crystals.MONO
	set_faded(false)
	colors_changed.emit()
	_restore()


func return_from_mirrors() -> void:
	if chapter != Chapter.ASCENT:
		return
	chapter = Chapter.RETURN
	set_faded(false)
	_restore()


func leave_depths() -> void:
	if chapter == Chapter.THEFT and not crystals.is_empty():
		# Retreat restores the order in which the reserves were collected.
		crystals.assign(_kept_crystals)
		_kept_crystals.clear()
		stolen.clear()
		weapon = _kept_build.x
		step = _kept_build.y
		chapter = Chapter.ROOTS
	elif chapter == Chapter.REMATCH:
		chapter = Chapter.RETURN
	else:
		return
	set_faded(false)
	colors_changed.emit()
	_restore()


func fuse() -> void:
	if chapter != Chapter.REMATCH or stolen.size() != Crystals.ALL.size():
		return
	chapter = Chapter.DAWN
	crystals.assign([Crystals.PRISM, Crystals.MONO])
	stolen.clear()
	# The prism remembers the two combat facets, not four separate items.
	weapon = _kept_build.x
	step = _kept_build.y
	set_faded(false)
	colors_changed.emit()
	_restore()
