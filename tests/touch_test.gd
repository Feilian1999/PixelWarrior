extends Node
## Phone controls: the stick and buttons press the normal actions, HUD icons and
## panels respond to taps, and the view widens on wide screens.
var hero: Player
var world: Room
var hud: Hud
var touch: TouchControls
var shots := ""
var failures := 0
var count := 0


func _ready() -> void:
	if get_tree().current_scene == self:
		var runner: Node = load(scene_file_path).instantiate()
		runner.set_meta("runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	if not has_meta("runner"):
		return
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name() != "headless":
		shots = args[0].path_join("touch_test")
		DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _run() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _wait(8)
	var main := get_tree().current_scene
	hero = main.player
	world = main.room
	hud = main.hud
	for child in main.get_children():
		if child is TouchControls:
			touch = child
	_check(touch != null, "touch controls in the main scene")
	await _press(0, Vector2(200, 200))
	await _release(0, Vector2(200, 200))
	_check(GameInput.touch, "a touch switches prompts to touch glyphs")
	_check(world.prompt().begins_with("左側搖桿"), "movement prompt names the stick")
	await _shot("01_touch")

	# Stick: hold left of the hero and drag upward toward the ember.
	var start := hero.position
	await _press(1, Vector2(70, 300))
	await _drag(1, Vector2(70, 270))
	await _wait(20)
	_check(hero.position.y < start.y - 10, "stick walks the hero")
	await _shot("02_stick")
	await _wait(60)
	await _release(1, Vector2(70, 270))
	_check(not Input.is_action_pressed("move_up"), "lifting the thumb stops walking")
	_check(Run.weapon == 0, "walk to the ember with the stick")

	# Buttons press the same actions as the keyboard.
	await _press(2, touch._buttons()[0][2])
	_check(hero.state != Player.State.MOVE, "attack button swings")
	await _release(2, touch._buttons()[0][2])
	await _wait(40)

	# HUD icons open panels; panel buttons respond to taps.
	await _tap(Vector2(40, 16))
	_check(hud.page == Hud.Page.GEMS, "tap crystals opens the socket page")
	_check(touch._buttons().is_empty(), "buttons hide behind panels")
	await _shot("03_gems")
	await _tap(Hud.CLOSE.get_center() + hud._off)
	_check(hud.page == Hud.Page.PLAY, "tap × closes the panel")
	await _tap(Vector2(hud._view.x - 50, 16))
	_check(hud.page == Hud.Page.MAP, "tap region opens the chart")
	await _shot("04_map")
	await _tap(Hud.CLOSE.get_center() + hud._off)
	_check(hud.page == Hud.Page.PLAY, "chart closes")

	# A second finger taps an icon while the thumb holds the stick.
	await _press(1, Vector2(70, 300))
	await _drag(1, Vector2(100, 300))
	await _press(2, Vector2(40, 16))
	_check(hud.page == Hud.Page.GEMS, "second finger opens crystals while walking")
	_check(not Input.is_action_pressed("move_right"), "panel releases the stick")
	await _release(2, Vector2(40, 16))
	await _release(1, Vector2(100, 300))
	await _tap(Hud.CLOSE.get_center() + hud._off)

	# Long-press 試 on the chart restarts without leaving the action held.
	await _tap(Vector2(hud._view.x - 50, 16))
	var restart: Vector2 = touch._buttons()[0][2]
	await _press(3, restart)
	await _wait(110)
	var main2 := get_tree().current_scene
	_check(main2 != null and main2.hud != hud, "long-press restarts the journey")
	_check(not Input.is_action_pressed("restart"), "restart is not stuck after reload")
	await _release(3, restart)
	hud = main2.hud
	await _wait(10)

	# Wider phone screen: the view expands instead of adding bars.
	get_window().size = Vector2i(1688, 780)
	await _wait(30)
	_check(hud._view.x > 760 and is_equal_approx(hud._view.y, 360), "wide screen widens the view")
	await _shot("05_phone")
	print("ALL TOUCH PASSED, %d checks" % count if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(failures)


func _to_window(at: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * at


func _press(finger: int, at: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = _to_window(at)
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(2)


func _release(finger: int, at: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = _to_window(at)
	ev.pressed = false
	Input.parse_input_event(ev)
	await _wait(2)


func _drag(finger: int, at: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = finger
	ev.position = _to_window(at)
	Input.parse_input_event(ev)
	await _wait(2)


func _tap(at: Vector2) -> void:
	await _press(0, at)
	await _release(0, at)
	await _wait(2)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	count += 1
	if ok:
		print("  ok   ", label)
	else:
		print("  FAIL ", label)
		failures += 1


func _shot(name: String) -> void:
	if shots.is_empty():
		return
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_tree().root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
