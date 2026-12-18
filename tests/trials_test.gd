extends "res://tests/routes_test.gd"
## Follow a complete run with all combinations and one-heart rematches.


func _run() -> void:
	await _order([2, 1, 3])
	await _wait(25)
	await _tap("attack")
	await _wait(7)
	elapsed = 0
	_check(hud.page == Hud.Page.PLAY and world.site == 0, "continue exploring after finale")
	await _loadouts()
	await _tap("restart")
	_check(world.trial and hero.hp == 1 and not hero.shield, "one life in a rematch trial")
	await _duel_sword()
	_check(Run.flawless == [0], "first gold seal")
	await _ready_trial(1)
	await _wait(270)
	_check(hero.hp == 0 and hud.page == Hud.Page.DOWN, "one failed charge is fatal")
	await _wait(21)
	await _tap("restart")
	_check(world.trial and hero.hp == 1 and world.active == 1, "retry preserves challenge type")
	await _gold_trial()
	await _ready_trial(2)
	await _tide_sword()
	await _ready_trial(3)
	await _moth_trial()
	_check(Run.flawless.size() == 4 and Run.defeated.size() == 4, "four seals, no duplicate crystals")
	print("ALL TRIALS PASSED, ", count, " checks")
	get_tree().quit(failures)


func _endgame() -> void:
	# Both the four loose crystals and the fused prism must support all pairs.
	await _loadouts()
	await super._endgame()


func _ready_trial(i: int) -> void:
	await _travel(i)
	await _go(Basin.SITES[i] + Vector2(0, 50))
	await _tap("restart")
	_check(world.trial and hero.hp == 1 and world.active == i, "new challenge at %d" % i)


func _loadouts() -> void:
	var names := []
	await _tap("socket")
	for weapon in 4:
		for step in 4:
			if step == weapon:
				continue
			await _equip(0, weapon)
			await _equip(1, step)
			_check(Run.weapon == weapon and Run.step == step, "equipped %d + %d" % [weapon, step])
			var style := Crystals.style(weapon, step)
			if not names.has(style):
				names.append(style)
	_check(names.size() == 12, "twelve ordered builds")
	await _equip(0, 0)
	await _equip(1, 3)
	await _tap("socket")
	var start := hero.position
	await _tap("dash")
	await _wait(10)
	_check(hero.rewind > 0 and hero.position.distance_to(start) > 42, "shadow leaves an anchor")
	await _tap("dash")
	_check(hero.position.distance_to(start) < 1, "return to dash origin")
	await _wait(45)
	await _tap("socket")
	await _equip(1, 1)
	await _tap("socket")
	_axis(Vector2.RIGHT)
	await _tap("dash")
	await _wait(9)
	_check(hero.spare and hero.dash_cd > 0, "sun step stores a second dash")
	_axis(Vector2.LEFT)
	await _tap("dash")
	_axis(Vector2.ZERO)
	_check(not hero.spare and hero.state == Player.State.DASH, "sun step spends it")
	await _wait(45)
	await _tap("socket")
	await _equip(1, 2)
	await _tap("socket")
	await _go(Basin.SEED + Vector2(0, 50))


func _equip(slot: int, hue: int) -> void:
	if hud.focus != slot:
		await _tap("move_down" if Run.complete() else "move_right")
	for i in 4:
		if hud.cursor == hue:
			break
		await _tap("move_right" if Run.complete() else "move_down")
	await _tap("attack")


func _gold_trial() -> void:
	var o: Vector2 = Basin.SITES[1]
	await _go(o + world.boss.bells[0])
	await _phase(&"lock")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(&"stomp")
	await _wait(9)
	_axis(Vector2.DOWN)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _wait(8)
	await _go(o + world.boss.bells[1])
	await _phase(&"lock")
	_axis(Vector2.DOWN)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(Titan.FRACTURE)
	await _strike_core()


func _moth_trial() -> void:
	await _phase(&"display")
	var moth = world.boss
	var o: Vector2 = Basin.SITES[3]
	var order: Array = moth.melody.duplicate()
	await _go(o + moth.FLOWERS[order[0]], 20)
	await _phase(&"play")
	for i in 4:
		var spot: Vector2 = o + moth.FLOWERS[order[i]]
		for frame in 370:
			if not hero.hp:
				_fail("hit while playing note %d at %s" % [i+1, hero.position])
				return
			var danger: bool = moth.volley_time > 0.64 and moth.volley_time < 1.38
			if hero.position.distance_to(spot) < 22 and not danger and hero.state == Player.State.MOVE:
				break
			_axis(hero.position.direction_to(spot))
			if moth.volley_time >= 1.07 and moth.volley_time < 1.13 and hero.dash_cd <= 0:
				await _tap("dash")
			await get_tree().physics_frame
		_axis(hero.position.direction_to(spot))
		await _tap("attack")
		_axis(Vector2.ZERO)
		await _wait(15)
		_check(moth.broken == i+1, "avoid light while sounding note %d" % (i+1))
	await _phase(Titan.FRACTURE)
	await _strike_core()
