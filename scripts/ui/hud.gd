class_name Hud
extends CanvasLayer
## Full-size panels pause the world, including the clocks behind attack cues.
## A one-tick close barrier prevents a confirmation from also waking a titan.
signal travelled
enum Page { PLAY, GEMS, MAP, DOWN, RETREAT, END }

const FONT := preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_tw.ttf")
const CHART := preload("res://assets/terrain/chart_index.png")
const INK := PaletteLib.INK
const NIGHT := PaletteLib.SOOT
const EDGE := PaletteLib.SLATE
const DIM := PaletteLib.DUSK
const WHITE := PaletteLib.WHITE
const JADE := PaletteLib.JADE
const GOLD := PaletteLib.FIRE
const SOCKETS := [Rect2(34, 51, 190, 94), Rect2(256, 51, 190, 94)]
const CHART_AT := Vector2(32, 45)
const CLOSE := Rect2(426, 19, 22, 22)

var world: Room
var page := Page.PLAY
var focus := 0
var cursor := 0
var marked := 0
var _canvas := Control.new()
var _map := Sprite2D.new()
var _markers := Node2D.new()
var _time := 0.0
var _age := 0.0
var _notice := ""
var _detail := ""
var _notice_time := 0.0
var _unlock := false
var _reset := 0.0
var _tip := ""
var _tip_time := 0.0
## Full-size panels keep their 480×270 layout and sit centered in the view.
var _view := Vector2(480, 270)
var _off := Vector2.ZERO


func _ready() -> void:
	layer = 10
	process_physics_priority = -10
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_map.texture = CHART
	_map.centered = false
	_map.position = CHART_AT + _off
	_map.material = PaletteLib.make("basin")
	_map.visible = false
	add_child(_map)
	_markers.visible = false
	add_child(_markers)
	_markers.draw.connect(_pins.bind(_markers))
	_canvas.draw.connect(_paint)
	world.notice.connect(show_notice)
	world.defeated.connect(func(): open(Page.DOWN))
	world.cleared.connect(_victory)
	_layout()


## The view widens on wide screens (stretch aspect "expand").
func _layout() -> void:
	_view = get_viewport().get_visible_rect().size
	_off = ((_view - Vector2(480, 270)) / 2).floor()
	_map.position = CHART_AT + _off
	_markers.position = _off


func show_notice(title: String, info: String) -> void:
	_notice = title
	_detail = info
	_notice_time = 2.45


func _victory(hue: int, first: bool, trial: bool) -> void:
	if trial:
		show_notice("無傷討伐", "%s　金印 %d／4" % [Crystals.TITLES[hue], Run.flawless.size()])
	elif first and Run.complete():
		open(Page.END)
	elif first:
		var info := "已裝入身法槽" if Run.crystals.size() == 2 else "可在雙晶介面更換"
		if Run.can_challenge(0):
			info = "三色已歸位　古樹下的王冠甦醒了"
		show_notice("尋回" + Crystals.NAMES[hue], info)
	else:
		show_notice("試煉完成", Crystals.TITLES[hue] + "再次沉睡")


func open(next: Page) -> void:
	page = next
	_age = 0
	_reset = 0
	_tip_time = 0
	_notice_time = 0
	_unlock = page == Page.PLAY
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world.player.disarm()
	_map.visible = page == Page.MAP
	_markers.visible = _map.visible
	if page == Page.GEMS:
		focus = 0
		cursor = maxi(Run.weapon, 0)
	if page == Page.MAP:
		marked = Basin.closest(world.player.position, Basin.PINS, INF)
	_canvas.queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	_age += delta
	_tip_time -= delta
	if _unlock:
		world.process_mode = Node.PROCESS_MODE_INHERIT
		_unlock = false
	if page == Page.PLAY:
		_notice_time -= delta
		if world.player.state == Player.State.VAULT or (world.boss and world.boss.phase == Titan.FALL):
			return
		if Input.is_action_just_pressed("socket"):
			open(Page.GEMS)
		elif Input.is_action_just_pressed("atlas") and world.active < 0:
			open(Page.MAP)
		elif Input.is_action_just_pressed("back") and world.active >= 0:
			open(Page.RETREAT)
		elif Input.is_action_just_pressed("swap"):
			_swap()
	elif page in [Page.DOWN, Page.RETREAT, Page.END]:
		if _age < 0.25:
			return
		if _accept() or Input.is_action_just_pressed("restart"):
			_confirm()
		elif _cancel():
			_cancel_page()
	elif _cancel():
		open(Page.PLAY)
	elif page == Page.GEMS:
		_gem_input()
	elif page == Page.MAP:
		_map_input(delta)


func _process(_delta: float) -> void:
	_layout()
	_canvas.queue_redraw()
	if page == Page.MAP:
		_markers.queue_redraw()


func _accept() -> bool:
	return Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("interact")


func _cancel() -> bool:
	return Input.is_action_just_pressed("back") or Input.is_action_just_pressed("dash")


func _confirm() -> void:
	if page == Page.DOWN:
		world.retry()
	elif page == Page.RETREAT:
		world.retreat()
	open(Page.PLAY)


func _cancel_page() -> void:
	if page == Page.DOWN:
		world.retreat()
	open(Page.PLAY)


func _gem_input() -> void:
	if Input.is_action_just_pressed("socket"):
		open(Page.PLAY)
	elif Input.is_action_just_pressed("atlas") and world.active < 0:
		open(Page.MAP)
	elif Input.is_action_just_pressed("swap"):
		_swap()
	elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
		_select(1 - focus)
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
		cursor = posmod(cursor + (1 if Input.is_action_just_pressed("move_down") else -1), 4)
		_tip_time = 0
		Fx.sound(self, "note%d" % cursor)
	elif _accept():
		_equip()


func _map_input(delta: float) -> void:
	_reset = _reset + delta if Input.is_action_pressed("restart") else 0.0
	if _reset >= 1.5:
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("atlas"):
		open(Page.PLAY)
	elif Input.is_action_just_pressed("socket"):
		open(Page.GEMS)
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_right"):
		marked = (marked + 1) % Basin.PINS.size()
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_left"):
		marked = posmod(marked - 1, Basin.PINS.size())
	elif Input.is_action_just_pressed("interact"):
		_travel()


func _travel() -> void:
	if marked >= 4:
		_hint("石碑只能徒步抵達")
		return
	if marked != 0 and not Run.defeated.has(marked):
		_hint("復色後才能傳送")
		return
	world.travel(marked)
	travelled.emit()
	open(Page.PLAY)


func _select(slot: int) -> void:
	focus = slot
	cursor = maxi(0, Run.weapon if focus == 0 else Run.step)
	if focus == 1 and Run.step < 0:
		cursor = 1
	_tip_time = 0


func _equip() -> void:
	if Run.equip(focus, cursor):
		Fx.sound(self, "note%d" % cursor)
		_hint("已裝入" + ("武器槽" if focus == 0 else "身法槽"))
	elif Run.crystals.has(cursor):
		_hint("需要兩枚不同的水晶")
	else:
		_hint("先取回這枚水晶")


func _swap() -> void:
	if Run.swap():
		Fx.sound(self, "parry")
		_select(focus)
		if page == Page.PLAY:
			_notice_time = 0
	elif page == Page.PLAY:
		show_notice("水晶不足", "需要兩枚水晶才能對調")
	else:
		_hint("需要兩枚水晶才能對調")


func _hint(s: String) -> void:
	_tip = s
	_tip_time = 1.15


func _input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	_layout()
	var at: Vector2 = event.position
	if page == Page.PLAY:
		tap_icons(at)
		return
	at -= _off
	if page in [Page.GEMS, Page.MAP] and CLOSE.has_point(at):
		open(Page.PLAY)
	elif page == Page.GEMS:
		for i in 2:
			if SOCKETS[i].has_point(at):
				_select(i)
				return
		if Rect2(224, 69, 32, 56).has_point(at):
			_swap()
		for i in 4:
			if _chip(i).has_point(at):
				cursor = i
				_equip()
	elif page == Page.MAP:
		for i in Basin.PINS.size():
			if _pin(i).distance_to(at) < 13:
				marked = i
				return
		if Rect2(302, 175, 142, 28).has_point(at):
			_travel()
	elif _age > 0.25:
		if Rect2(92, 156, 146, 33).has_point(at):
			_confirm()
		elif Rect2(240, 156, 150, 33).has_point(at):
			_cancel_page()


## The crystal and region icons. Touch calls this for any finger, since Godot
## only turns the first finger into a mouse click. Returns true when one was hit.
func tap_icons(at: Vector2) -> bool:
	if page != Page.PLAY:
		return false
	if world.player.state == Player.State.VAULT or (world.boss and world.boss.phase == Titan.FALL):
		return false
	_layout()
	if Rect2(4, 4, 116, 28).has_point(at):
		open(Page.GEMS)
		return true
	if world.active < 0 and Rect2(_view.x - 114, 4, 110, 28).has_point(at):
		open(Page.MAP)
		return true
	return false


# ---- Pixel lettering and carved UI ----

func _box(rect: Rect2, fill: Color, border := INK) -> void:
	_canvas.draw_rect(rect, fill)
	_canvas.draw_rect(rect, border, false, 1)


func _label(s: String, x: float, baseline: float, col := WHITE, size := 12) -> void:
	_canvas.draw_string(FONT, Vector2(x, baseline), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _center(s: String, x: float, baseline: float, col := WHITE, size := 12) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(s, roundf(x - w / 2), baseline, col, size)


func _facet(points: Array, color: Color) -> void:
	_canvas.draw_colored_polygon(PackedVector2Array(points), color)


func _gem(p: Vector2, hue: int, r: int) -> void:
	var pigment := PaletteLib.tint(hue)
	var hi := p + Vector2(0, -r)
	var lo := p + Vector2(0, r)
	var x := roundf(r * 0.57)
	var left := p - Vector2(x, 0)
	var right := p + Vector2(x, 0)
	var middle := p + Vector2(0, floorf(r * 0.22))
	if hue < 0:
		_canvas.draw_polyline(PackedVector2Array([hi, right, lo, left, hi]), DIM)
		return
	_facet([hi, right, lo, left], PaletteLib.shade(hue))
	_facet([left, hi, middle], pigment)
	_facet([middle, right, lo], pigment)
	_facet([left, hi, p - Vector2(x * 0.38, 0)], WHITE)
	_canvas.draw_line(hi, right, pigment)
	_canvas.draw_line(left, lo, pigment)
	if r >= 16:
		_canvas.draw_line(middle, right, WHITE)
		_canvas.draw_line(hi, middle, WHITE)
		_canvas.draw_line(middle, lo, WHITE)
		for j in 4:
			var t := _time * 1.4 + j * PI * 0.5
			var q := p + Vector2(cos(t) * 29, sin(t) * 12).round()
			_canvas.draw_rect(Rect2(q, Vector2(2, 2)), pigment)


func _panel(title: String) -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, _view), Color(0.025, 0.022, 0.065, 0.76))
	_canvas.draw_set_transform(_off)
	_box(Rect2(19, 9, 442, 252), INK, DIM)
	_box(Rect2(22, 12, 436, 246), NIGHT, EDGE)
	for x in [24, 456]:
		for y in [14, 256]:
			_canvas.draw_rect(Rect2(x - 2, y - 2, 5, 5), GOLD)
	_label(title, 36, 39, WHITE, 24)
	_center("×", 437, 34, WHITE)
	_canvas.draw_line(Vector2(35, 222), Vector2(444, 222), EDGE)


func _paint() -> void:
	_canvas.draw_set_transform(Vector2.ZERO)
	match page:
		Page.PLAY:
			_play()
		Page.GEMS:
			_sockets()
		Page.MAP:
			_chart()
		_:
			_dialog()


func _play() -> void:
	var hero := world.player
	_box(Rect2(5, 5, 116, 24), INK, EDGE)
	for j in Player.MAX_HP:
		var col := PaletteLib.RED if hero.hp > j else PaletteLib.RED_DARK
		if world.trial:
			col = GOLD if j == 0 and hero.hp > 0 else EDGE
		var x := 11 + 12 * j
		for k in 4:
			_canvas.draw_rect(Rect2(x + k, 15 + k, 9 - k * 2, 1), col)
		_canvas.draw_rect(Rect2(x + 1, 13, 3, 2), col)
		_canvas.draw_rect(Rect2(x + 5, 13, 3, 2), col)
		_canvas.draw_rect(Rect2(x + 4, 19, 1, 1), col)
	if hero.shield:
		_canvas.draw_line(Vector2(11, 23), Vector2(44, 23), JADE, 2)
	_gem(Vector2(58, 17), Run.weapon, 9)
	_gem(Vector2(78, 17), Run.step, 9)
	_label(GameInput.glyph("socket"), 97, 21, DIM)
	if hero.dash_cd > 0:
		_canvas.draw_rect(Rect2(70, 26, 16 * (1 - hero.dash_cd / Player.COOLDOWN), 1), GOLD)
	if hero.spare or hero.rewind > 0:
		_canvas.draw_rect(Rect2(86, 12, 3, 3), PaletteLib.tint(Run.step))
	if world.boss:
		_duel()
		return
	_box(Rect2(_view.x - 122, 5, 117, 24), INK, EDGE)
	_label(Basin.region(hero.position), _view.x - 115, 21, WHITE)
	_label(GameInput.glyph("atlas"), _view.x - 39, 21, GOLD)
	var prompt := world.prompt()
	if _notice_time > 0:
		_box(Rect2(_view.x / 2 - 168, _view.y - 56, 336, 50), INK, EDGE)
		_center(_notice, _view.x / 2, _view.y - 32, WHITE, 24)
		_center(_detail, _view.x / 2, _view.y - 14, JADE)
	elif prompt != "":
		_band(prompt, WHITE)


func _band(text: String, col: Color) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 26
	_box(Rect2(roundf(_view.x / 2 - width / 2), _view.y - 26, width, 21), INK, EDGE)
	_center(text, _view.x / 2, _view.y - 11, col)


func _duel() -> void:
	# Leave the arena unobstructed once the idol comes to life.
	var enemy := world.boss
	if enemy.phase != Titan.INTRO:
		return
	_box(Rect2(_view.x / 2 - 67, 5, 134, 23), INK, GOLD if world.trial else EDGE)
	_center(Crystals.TITLES[enemy.hue] + ("　無傷" if world.trial else ""), _view.x / 2, 21, enemy.pigment)


func _chip(i: int) -> Rect2:
	return Rect2(35 + 104 * i, 153, 98, 28)


func _sockets() -> void:
	_panel("雙晶共鳴")
	_center(Crystals.style(Run.weapon, Run.step), 240, 35, GOLD)
	_label("%d／4" % Run.crystals.size(), 376, 34, DIM)
	for i in 2:
		var hue := Run.weapon if i == 0 else Run.step
		var x := 129 + i * 222
		var box: Rect2 = SOCKETS[i]
		var col := PaletteLib.tint(hue)
		_box(box, INK, GOLD if focus == i else EDGE)
		_label(("" if GameInput.touch else (GameInput.glyph("attack") if i == 0 else GameInput.glyph("dash")) + "　") + ("武器" if i == 0 else "身法"),
				x - 85, 68, GOLD if focus == i else DIM)
		var center := Vector2(x, 82)
		for j in 2:
			_canvas.draw_arc(center, 24 + j * 4, 0, TAU, 9, PaletteLib.shade(hue))
		_gem(center + Vector2(0, roundf(sin(_time*3 + i)*2)), hue, 23)
		var title := "空槽"
		var skill := "在初始之地拾取赤燼" if i == 0 else "取回第二枚水晶"
		if hue >= 0:
			title = Crystals.NAMES[hue] + "・" + (Crystals.WEAPONS[hue] if i == 0 else Crystals.STEPS[hue])
			skill = Crystals.CUTS[hue] if i == 0 else Crystals.DODGES[hue]
		_center(title, x, 122, col)
		_center(skill, x, 138, WHITE if hue >= 0 else DIM)
	_center("換" if GameInput.touch else GameInput.glyph("swap"), 240, 98, GOLD)
	for i in 4:
		var chip := _chip(i)
		var owned := Run.crystals.has(i)
		_box(chip, EDGE if cursor == i else INK, GOLD if cursor == i else EDGE)
		_gem(chip.position + Vector2(15, 14), i if owned else -1, 9)
		_label(Crystals.NAMES[i], chip.position.x + 29, 172, PaletteLib.tint(i) if owned else DIM)
		var state := "未得"
		if owned:
			state = "武器" if i == Run.weapon else ("身法" if i == Run.step else "可用")
		_label(state, chip.position.x + 64, 172, WHITE if owned else DIM)
	var detail: String = Crystals.CUTS[cursor] if focus == 0 else Crystals.DODGES[cursor]
	var action: String = Crystals.WEAPONS[cursor] if focus == 0 else Crystals.STEPS[cursor]
	_center("%s　%s" % [action, detail], 240, 199, PaletteLib.tint(cursor))
	var status := "選到另一槽的水晶會自動對調"
	if not Run.crystals.has(cursor):
		status = "來源　" + Crystals.PLACES[cursor] + ("的赤燼" if cursor == 0 else "・" + Crystals.TITLES[cursor])
	_center(_tip if _tip_time > 0 else status, 240, 216, WHITE if _tip_time > 0 else DIM)
	var help := "點選上方的槽，再點下方的水晶裝入　點中間 換 對調　點 × 關閉"
	if not GameInput.touch:
		help = "左右 選槽　上下 選晶　%s 裝入　%s 對調　%s 返回" % [
				GameInput.glyph("attack"), GameInput.glyph("swap"), "B" if GameInput.pad else "C"]
	_center(help, 240, 244)


func _pin(i: int) -> Vector2:
	return (CHART_AT + Basin.PINS[i] / Basin.MAP_SCALE).round()


func _pins(ink: Node2D) -> void:
	if page != Page.MAP:
		return
	for i in 4:
		var p := _pin(i)
		var col := PaletteLib.tint(i)
		ink.draw_circle(p, 8, INK)
		ink.draw_arc(p, 6, 0, TAU, 5, col, 2)
		if i == marked:
			ink.draw_arc(p, 12, 0, TAU, 8, WHITE)
		if Run.flawless.has(i):
			ink.draw_arc(p, 9, 0, TAU, 5, GOLD, 1)
		if Run.defeated.has(i):
			ink.draw_rect(Rect2(p - Vector2.ONE*2, Vector2(5, 5)), col)
	for i in Basin.MEMORIES.size():
		var pos := _pin(i + 4)
		if i + 4 == marked:
			ink.draw_arc(pos, 9, 0, TAU, 17, WHITE)
		ink.draw_rect(Rect2(pos - Vector2(2, 2), Vector2(5, 5)), JADE if Run.echoes.has(i) else DIM)
	var at := (CHART_AT + world.player.position / Basin.MAP_SCALE).round()
	ink.draw_circle(at, 3, WHITE)
	ink.draw_arc(at, 4 + sin(_time*4), 0, TAU, 12, WHITE)


func _chart() -> void:
	_panel("失色之谷")
	_center("討伐 %d／4　記憶 %d／3" % [Run.defeated.size(), Run.echoes.size()], 295, 34, JADE)
	_box(Rect2(31, 44, 258, 178), INK, EDGE)
	var status := "等待喚醒"
	var lore: String
	if marked < 4:
		var col := PaletteLib.tint(marked)
		_center(Crystals.PLACES[marked], 373, 69, col, 24)
		_center(Crystals.TITLES[marked] + "　" + Crystals.NAMES[marked], 373, 92, WHITE)
		if Run.flawless.has(marked):
			status = "已獲金印"
		elif Run.defeated.has(marked):
			status = "已復色　可再戰"
		elif not Run.can_challenge(marked):
			status = "沉睡中"
		lore = Crystals.LORE[marked]
	else:
		_center("記憶石碑", 373, 69, JADE, 24)
		_center(["西南離島", "東北離島", "南方海角"][marked-4], 373, 92)
		status = "已拾回" if Run.echoes.has(marked-4) else "尚未拾回"
		lore = Basin.REMNANTS[marked-4] if Run.echoes.has(marked-4) else "風化的石頭，留著陌生的字跡。"
	_center(status, 373, 110, GOLD if Run.flawless.has(marked) else DIM)
	var lines := lore.replace("。", "").split("，")
	for i in lines.size():
		_center(lines[i], 373, 132 + i*15, PaletteLib.tint(marked) if marked < 4 else JADE)
	if marked < 4:
		var available := marked == 0 or Run.defeated.has(marked)
		_box(Rect2(302, 175, 142, 28), INK, JADE if available else EDGE)
		_center(("點此" if GameInput.touch else GameInput.glyph("interact")) + "　傳送" if available else "尚未復色", 373, 194, JADE if available else DIM)
	else:
		_center("記憶　%d／3" % Run.echoes.size(), 373, 193, DIM)
	var help := "方向 選擇　B 關閉　長按 Start 重新啟程" if GameInput.pad else "方向 選擇　M 關閉　長按 R 重新啟程"
	if GameInput.touch:
		help = "點選地點　點 × 關閉　長按右下 試 重新啟程"
	_center(_tip if _tip_time > 0 else help, 240, 244)
	if _reset > 0:
		_canvas.draw_rect(Rect2(35, 248, 410 * _reset / 1.5, 3), PaletteLib.RED)


func _dialog() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, _view), Color(0.05, 0.04, 0.09, 0.62))
	_canvas.draw_set_transform(_off)
	_box(Rect2(74, 73, 332, 125), NIGHT, GOLD if page == Page.END else EDGE)
	var title := "試煉中斷" if world.trial else "你褪色了"
	var detail: String = Crystals.TITLES[world.active] if world.active >= 0 else ""
	var ok := "再次挑戰"
	var cancel := "回到祭場"
	if page == Page.END:
		title = "四季重臨"
		detail = "四枚水晶同時亮起。灰燼裡，長出了第一朵花。"
		ok = "繼續探索"
	elif page == Page.RETREAT:
		title = "離開這場試煉？"
		detail = "保留已取回的水晶，這場戰鬥將重新開始。"
		ok = "退出戰鬥"
		cancel = "繼續戰鬥"
	_center(title, 240, 108, GOLD if page == Page.END else WHITE, 24)
	_center(detail, 240, 135, JADE)
	_center(("" if GameInput.touch else GameInput.glyph("attack") + "　") + ok, 240 if page == Page.END else 165, 176, WHITE)
	if page != Page.END:
		_center(("" if GameInput.touch else GameInput.glyph("dash") + "　") + cancel, 315, 176, WHITE)
