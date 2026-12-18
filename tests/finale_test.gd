extends "res://tests/routes_test.gd"
## Play one complete journey with failed attempts, using only normal inputs.
## Ensure each restart returns to the intended side of the point of no return.


func _run() -> void:
	await _order([1, 2, 3])
	await _wait(22)
	await _tap("attack")
	await _wait(7)
	await _tap("swap")
	_check(Run.crystals == [Crystals.PRISM, Crystals.MONO] and Run.weapon == 1 and Run.step == 0,
			"swap facets without splitting the prism")
	await _tap("fade")
	_check(Run.faded and Run.world_restore == 0 and Run.complete(), "fade remains usable in the valley")
	await _tap("socket")
	var life := world.echo.remaining
	await _wait(35)
	_check(world.echo.remaining == life and life > 0, "open panel pauses the echo")
	await _tap("back")
	await _wait(25)
	await _trigger()
	_check(not Run.faded and Run.world_restore == 1 and world.echo.gray, "RT restores the colored world")
	await _wait(140)
	_check(not world.echo.visible and world.echo.remaining == 0, "an unused echo expires")
	print("ALL FINALE PASSED, ", count, " checks")
	get_tree().quit(failures)


func _endgame() -> void:
	elapsed = 0
	var inventory := Run.crystals.duplicate()
	var build := Vector2i(Run.weapon, Run.step)
	await _go(Basin.DESCENT)
	await _tap("interact")
	await _phase(&"strike")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _go(Basin.DEPTHS + Vector2(0, -15), 4)
	await _wait(16)
	_axis(Vector2.UP)
	await _tap("attack")
	_axis(Vector2.ZERO)
	await _wait(5)
	_check(world.boss._clang > 0 and world.boss.broken == 0, "the intact mask turns away the sword")
	await _phase(&"sweep")
	await _go(Basin.DEPTHS + Vector2(0, 68))
	await _phase(&"undertow")
	_check(Run.stolen.is_empty() and not Run.knows_fade(), "dodge both hands in the first encounter")
	await _phase(&"siphon")
	_check(Run.crystals.size() == 3 and hero.hp == Player.MAX_HP, "the tide advances a perfect first attempt")
	await _tap("socket")
	var pause := world.boss.time
	for step in Run.stolen[0]:
		await _tap("move_down")
	await _tap("attack")
	_check(world.boss.time == pause and Run.weapon == build.x, "cannot equip a stolen crystal during the theft")
	await _tap("swap")
	_check(Run.weapon == build.y, "can still use the remaining crystals")
	await _tap("back")
	await _retreat()
	_check(Run.chapter == Run.Chapter.ROOTS and Run.stolen.is_empty() and Run.crystals == inventory,
			"retreat restores the full inventory in its original order")
	_check(Run.world_restore == 1 and Vector2i(Run.weapon, Run.step) == build, "retreat restores the original build")
	await super._endgame()


func _retreat() -> void:
	await _tap("back")
	_check(hud.page == Hud.Page.RETREAT, "retreat asks for confirmation")
	await _wait(20)
	await _tap("attack")
	_check(world.active < 0 and not hero.in_duel and world.terrain.visible, "back under the tree")


func _solve_pools() -> void:
	var land := world.mirrors
	var at := land.position
	_axis(Vector2.UP)
	await _wait(68)
	await _tap("dash")
	await _wait(44)
	_axis(Vector2.ZERO)
	_check(not land.open[0] and hero.position.y - at.y >= MirrorLand.GATES[0] + 10,
			"dash cannot skip the first sealed gate")
	await _go(at + MirrorLand.START)
	for tick in 340:
		if not Run.faded and land.tide < 0.3:
			break
		await get_tree().physics_frame
	await super._solve_pools()


func _cross_streams() -> void:
	var land := world.mirrors
	var spring := land.position + MirrorLand.SPRING
	_axis(Vector2.UP)
	await _wait(18)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _wait(14)
	_check(hero.position.distance_to(spring) < 12 and not Run.faded, "color current sends a dash back to shore")
	await _tap_fade()
	_check(Run.faded and world.echo.matches(false, spring, 16), "touch casts fade at the spring")
	await _tap_fade()
	_check(Run.faded, "cooldown prevents double tap from erasing an imprint")
	await _go(land.position + Vector2(0, 225))
	_axis(Vector2.UP)
	await _wait(16)
	_axis(Vector2.ZERO)
	await _wait(9)
	_check(hero.position.distance_to(spring) < 12 and not Run.faded and world.echo.remaining == 0,
			"shadow sends the gray traveller back to shore")
	_check(land.open == [true, true] and Run.crystals == [Crystals.MONO] and not hero.shield,
			"current preserves the two open gates and black and white crystal")
	await super._cross_streams()


func _win_rematch() -> void:
	await _tap("fade")
	await _phase(&"strike")
	await _wait(22)
	_check(hero.hp == Player.MAX_HP - 1 and Run.knows_fade(), "solid impacts hurt in gray but cannot steal the crystal")
	await _retreat()
	_check(Run.chapter == Run.Chapter.RETURN and not Run.faded and Run.crystals == [Crystals.MONO],
			"retreat from the rematch keeps the black and white crystal")
	await _go(Basin.DESCENT)
	await _tap("fade")
	await _tap("interact")
	_check(Run.faded and world.boss.side == 1 and world.echo.remaining == 0,
			"enter in gray to meet the shadow hand first, leaving the old imprint outside")
	await _phase(&"undertow", 460)
	await _tap("fade")
	_axis(Vector2.RIGHT)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(&"grip")
	_check(world.boss.broken == 0 and not Run.complete(), "an echo off the clasp cannot break the mask")
	for tick in 980:
		if hero.hp == 0:
			break
		await get_tree().physics_frame
	_check(hud.page == Hud.Page.DOWN and Run.knows_fade(), "rematch death offers a retry")
	await _wait(22)
	await _tap("restart")
	_check(Run.chapter == Run.Chapter.REMATCH and world.boss.phase == Titan.INTRO and not Run.faded and
			hero.hp == Player.MAX_HP and Run.crystals == [Crystals.MONO], "retry skips theft and mirrors")
	await super._win_rematch()


func _strike_giant() -> void:
	var before := world.boss.core
	await _wait(28)
	_check(world.boss.core.distance_to(before) > 20, "the exposed heart swings away")
	await _phase(Titan.SEAL)
	_check(not Run.complete(), "a missed heart closes without granting the prism")
	await _phase(&"borrow")
	_check(world.boss.broken == 1 and world.boss.caught == [true, false], "only the last clasp slips")
	await _tap("fade")
	await _break_second()
	await super._strike_giant()


func _tap_fade() -> void:
	var at := get_viewport().get_visible_rect().size - Vector2(108, 93)
	for down in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 1
		ev.position = get_tree().root.get_final_transform() * at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(3)


func _trigger() -> void:
	for strength in [1.0, 0.0]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_TRIGGER_RIGHT
		ev.axis_value = strength
		Input.parse_input_event(ev)
		await _wait(3)
