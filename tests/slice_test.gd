extends Node
## End-to-end test of the vertical slice. Drives input, checks game state, saves screenshots.
## Run (needs a window for screenshots):
##   Godot --path . res://tests/slice_test.tscn -- <screenshot_dir>
## Exit code = number of failed checks.

var _fails: Array[String] = []
var _shot_dir := ""


func _ready() -> void:
	if get_tree().current_scene == self:
		# launched as the test scene: move a copy under root so it survives scene changes
		var runner: Node = load(scene_file_path).instantiate()
		runner.set_meta("runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	if not has_meta("runner"):
		return
	var args := OS.get_cmdline_user_args()
	_shot_dir = args[0] if args.size() > 0 else ""
	_run()


func _run() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	var main := get_tree().current_scene
	var player: Player = main.player
	var room: Room = main.room
	_check(player != null and room != null, "scene builds player and room")

	# movement
	var p0 := player.position
	Input.action_press("move_right")
	await _secs(0.4)
	Input.action_release("move_right")
	_check(player.position.x > p0.x + 20.0, "player moves right")

	# dash
	await _secs(0.3)
	p0 = player.position
	Input.action_press("move_left")
	await _frames(2)
	await _tap("dash")
	await _secs(0.2)
	Input.action_release("move_left")
	_check(player.position.x < p0.x - 40.0, "dash covers distance (%.0f px)" % (p0.x - player.position.x))

	# wall collision
	player.position = room.cell_center(Vector2i(2, 8))
	Input.action_press("move_left")
	await _secs(0.5)
	Input.action_release("move_left")
	_check(player.position.x >= 16.0 + 3.0, "walls block the player (x=%.1f)" % player.position.x)
	player.position = room.cell_center(Vector2i(15, 9))

	# wave 1
	await _secs(1.2)
	var enemies := _alive()
	_check(enemies.size() == 3, "wave 1 spawns 3 enemies (%d)" % enemies.size())
	_check(Run.world_restore == 0.0, "world starts faded")
	_shot("01_wave1_faded")

	var e: Enemy = enemies[0]
	var hp0 := e.hp
	await _strike(player, e)
	_check(e.hp < hp0, "attack damages an enemy (%d -> %d)" % [hp0, e.hp])

	player.hp = 999   # keep the bot alive while it clears waves
	await _kill_all(player)
	await _secs(1.5)
	_check(Run.orbs.red >= 6, "red orbs collected (%d)" % Run.orbs.red)
	_check(Run.level("red") >= 1, "red reaches level 1")
	_check(Run.world_restore > 0.0, "world regains some color (%.2f)" % Run.world_restore)

	# wave 2
	await _secs(1.5)
	_check(room.wave == 2, "wave 2 starts")
	_shot("02_wave2")
	await _kill_all(player)
	await _secs(1.5)
	_check(Run.orbs.yellow >= 4, "yellow orbs collected (%d)" % Run.orbs.yellow)
	_check(Run.has_mix(), "red + yellow unlocks 熾閃")

	# wave 3: mix dash through an enemy
	await _secs(1.5)
	_check(room.wave == 3, "wave 3 starts")
	var target: Enemy = _alive()[0]
	player.position = room.cell_center(Vector2i(8, 9))
	target.position = player.position + Vector2(40, 0)
	hp0 = target.hp
	Input.action_press("move_right")
	await _frames(2)
	await _tap("dash")
	await _secs(0.06)
	_shot("03_mix_dash")
	await _secs(0.15)
	Input.action_release("move_right")
	_check(target.dead or target.hp < hp0, "熾閃 dash explosions damage enemies")
	await _kill_all(player)
	await _secs(4.0)
	_check(room.is_cleared, "room is cleared after 3 waves")
	_check(Run.world_restore > 0.99, "world fully restored (%.2f)" % Run.world_restore)
	_shot("04_cleared")

	# death
	player.hp = Player.MAX_HP
	for i in Player.MAX_HP:
		player._invuln = 0.0
		player.state = Player.State.MOVE
		await get_tree().physics_frame
		await get_tree().physics_frame
		var info := HitInfo.new()
		info.damage = 1
		player.hurtbox.receive(info)
		await _frames(1)
	_check(player.state == Player.State.DEAD, "player dies at 0 hp")
	await _secs(1.0)
	_shot("05_dead")

	# restart
	var ev := InputEventAction.new()
	ev.action = "restart"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(10)
	_check(get_tree().current_scene != main and Run.orbs.red == 0 and Run.world_restore == 0.0, "R restarts a fresh run")

	print("")
	if _fails.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("FAILED %d: %s" % [_fails.size(), ", ".join(_fails)])
	get_tree().quit(_fails.size())


# ---- helpers ----

func _alive() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return not n.dead)


func _strike(player: Player, e: Enemy) -> void:
	player.facing = Vector2.RIGHT
	player.state = Player.State.MOVE
	e.position = player.position + Vector2(14, 0)
	await _tap("attack")
	await _secs(0.35)


func _kill_all(player: Player) -> void:
	# wait until the whole wave has spawned, then cut it down
	for i in 60:
		if not _alive().is_empty():
			break
		await _secs(0.1)
	await _secs(1.0)
	var guard := 0
	while not _alive().is_empty() and guard < 80:
		guard += 1
		await _strike(player, _alive()[0])


func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_fails.append(label)


func _shot(name: String) -> void:
	if _shot_dir == "":
		return
	await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(_shot_dir.path_join(name + ".png"))
