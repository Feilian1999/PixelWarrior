class_name TouchControls
extends CanvasLayer
## On-screen stick and buttons for phones. They press the same input actions as
## the keyboard, so gameplay code does not know about touch. HUD icons and panels
## are tapped through Godot's mouse-from-touch emulation instead.

const STICK_RADIUS := 26.0
const MOVES := ["move_left", "move_right", "move_up", "move_down"]

var hud: Hud
var _canvas := Control.new()
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _held := {}


func _ready() -> void:
	layer = 11
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_paint)
	hud.page_changed.connect(_release_hidden)


## Buttons shown for the current page: [action, glyph, center, radius].
func _buttons() -> Array:
	var size := _canvas.get_viewport_rect().size
	var world := hud.world
	if hud.page == Hud.Page.MAP:
		return [["restart", "試", size - Vector2(30, 30), 16.0]]
	if hud.page != Hud.Page.PLAY:
		return []
	var list := [
		["attack", "斬", size - Vector2(58, 58), 24.0],
		["dash", "衝", size - Vector2(112, 34), 17.0],
		["interact", "觸", size - Vector2(36, 112), 16.0],
	]
	if Run.knows_fade():
		list.append(["fade", "復" if Run.faded else "褪", size - Vector2(108, 93), 20.0])
		if Run.complete():
			list.append(["swap", "換", size - Vector2(157, 62), 15.0])
	elif not world.mirrors:
		list.append(["swap", "換", size - Vector2(100, 92), 13.0])
	if world.active >= 0 and not world.locked():
		list.append(["back", "退", Vector2(size.x - 26, 58), 13.0])
	elif Run.defeated.has(world.site) and Run.can_challenge(world.site):
		list.append(["restart", "試", Vector2(size.x - 26, 58), 13.0])
	return list


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# This layer may consume the event before the GameInput autoload sees it.
		GameInput.touch = true
		GameInput.pad = false
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_steer(event.position)
		get_viewport().set_input_as_handled()


func _touch_down(finger: int, at: Vector2) -> void:
	if hud.tap_icons(at):
		get_viewport().set_input_as_handled()
		return
	for b in _buttons():
		if at.distance_to(b[2]) <= b[3] + 8:
			_held[finger] = b[0]
			Input.action_press(b[0])
			get_viewport().set_input_as_handled()
			return
	var size := _canvas.get_viewport_rect().size
	if hud.page == Hud.Page.PLAY and _stick_id < 0 and at.x < size.x * 0.45 and at.y > 40:
		_stick_id = finger
		_stick_origin = at
		_steer(at)
		get_viewport().set_input_as_handled()


func _touch_up(finger: int) -> void:
	if _held.has(finger):
		Input.action_release(_held[finger])
		_held.erase(finger)
	if finger == _stick_id:
		_release_stick()


func _steer(at: Vector2) -> void:
	_stick = ((at - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	var v := _stick if _stick.length() > 0.2 else Vector2.ZERO
	var amounts := [maxf(-v.x, 0), maxf(v.x, 0), maxf(-v.y, 0), maxf(v.y, 0)]
	for i in 4:
		if amounts[i] > 0:
			Input.action_press(MOVES[i], amounts[i])
		else:
			Input.action_release(MOVES[i])


## A reload (long-press 試 on the chart) frees this layer while a finger is down;
## Input.action_press would otherwise stay pressed into the next scene.
func _exit_tree() -> void:
	_release_stick()
	for action in _held.values():
		Input.action_release(action)
	_held.clear()


func _release_stick() -> void:
	_stick_id = -1
	_stick = Vector2.ZERO
	for action in MOVES:
		Input.action_release(action)


func _release_hidden() -> void:
	# Cancel movement at the page change itself. Two physics ticks may
	# run before the next render on slower touchscreens.
	if hud.page != Hud.Page.PLAY and _stick_id >= 0:
		_release_stick()
	if _held.is_empty():
		return
	var shown := _buttons().map(func(b): return b[0])
	for finger in _held.keys():
		if not shown.has(_held[finger]):
			Input.action_release(_held[finger])
			_held.erase(finger)


func _process(_delta: float) -> void:
	# Some actions also disappear during scripted changes in the world.
	if not _held.is_empty():
		_release_hidden()
	_canvas.queue_redraw()


func _paint() -> void:
	if not GameInput.touch:
		return
	var size := _canvas.get_viewport_rect().size
	if hud.page == Hud.Page.PLAY:
		var base := _stick_origin if _stick_id >= 0 else Vector2(66, size.y - 62)
		_canvas.draw_circle(base, STICK_RADIUS + 4, Color(PaletteLib.INK, 0.35))
		_canvas.draw_arc(base, STICK_RADIUS + 4, 0, TAU, 24, Color(PaletteLib.SLATE, 0.8))
		_canvas.draw_circle((base + _stick * STICK_RADIUS).round(), 11, Color(PaletteLib.DUSK, 0.85))
		_canvas.draw_arc((base + _stick * STICK_RADIUS).round(), 11, 0, TAU, 16, PaletteLib.WHITE)
	for b in _buttons():
		var held: bool = _held.values().has(b[0])
		var center: Vector2 = b[2]
		var r: float = b[3]
		_canvas.draw_circle(center, r, Color(PaletteLib.INK, 0.75 if held else 0.5))
		_canvas.draw_arc(center, r, 0, TAU, 24, PaletteLib.FIRE if held else PaletteLib.SLATE, 1)
		var font_size := 24 if r >= 20 else 12
		var w := Hud.FONT.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_canvas.draw_string(Hud.FONT, (center + Vector2(-w / 2, font_size * 0.4)).round(), b[1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PaletteLib.WHITE)
