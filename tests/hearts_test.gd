extends "res://tests/routes_test.gd"
## Lose one opening on purpose at each shrine. No changes to the hero,
## the boss, the clock, the inventory or the physics simulation.

func _run() -> void:
	await _order([1, 3, 2])
	if failures == 0:
		print("ALL HEARTS PASSED, ", count, " checks")
	get_tree().quit(failures)


func _strike_core() -> void:
	var boss = world.boss
	var o: Vector2 = boss.position
	await _phase(Titan.FRACTURE)
	var at: Vector2 = boss.core
	await _wait(35)
	_check(at.distance_to(boss.core) > 10, "heart leaves its original position at site %d" % world.active)
	await _tap("socket")
	var locked: Vector2 = boss.core
	await _wait(16)
	_check(boss.core == locked, "inventory freezes moving heart")
	await _tap("back")
	if world.active == 1:
		# Swing into the exposed plate from the armored side.
		_axis(Vector2.LEFT)
		await _tap("dash")
		for j in 175:
			var delta: Vector2 = boss.core + Player.STRIKE_HEIGHT - boss.feet()
			if boss.phase == Titan.OPEN and delta.length() < 35:
				break
			_axis(delta.normalized())
			await get_tree().physics_frame
		await _phase(Titan.OPEN)
		_axis(Vector2.LEFT)
		await _tap("attack")
		_axis(Vector2.ZERO)
		await _wait(3)
		_check(boss.phase == Titan.OPEN and boss._clang > 0, "plate blocks a frontal strike")
	else:
		await _phase(Titan.OPEN)
	await _phase(Titan.SEAL)
	_check(world.boss == boss and not Run.defeated.has(world.active), "a missed opening does not grant a victory")
	match world.active:
		1:
			await _phase(&"aim")
			_check(boss.intact == [false, true], "only the final bell returns")
			_axis(Vector2.RIGHT)
			await _tap("dash")
			await _go(o + boss.bells[1])
			await _phase(&"lock")
			_axis(Vector2.DOWN)
			await _tap("dash")
			_axis(Vector2.ZERO)
		2:
			await _phase(&"breach")
			_check(boss.broken == 1, "one reflection preserved")
			await _go(o + Vector2(12, -44))
			await _phase(&"surge")
			await _reflect()
		3:
			await _phase(&"display")
			_check(boss.broken == 2, "only the missing note is played again")
			var target: Vector2 = o + boss.FLOWERS[boss.melody[2]]
			await _go(target, 23)
			await _phase(&"play")
			_axis(hero.position.direction_to(target))
			await _tap("attack")
			_axis(Vector2.ZERO)
		0:
			await _phase(&"trace")
			_check(boss.broken == 2, "last return is replayable")
			await _wait(ceil(boss.duration * 60) - 18)
			_axis(Vector2.RIGHT)
			await _tap("dash")
			_axis(Vector2.ZERO)
			await _phase(&"burn")
			await _go(o + boss.body + Vector2(0, 61))
			await _phase(&"throw")
			_axis(Vector2.UP)
			await _tap("attack")
			_axis(Vector2.ZERO)
			await _phase(&"rebound")
	await _phase(Titan.FRACTURE)
	await super._strike_core()
