extends "res://tests/slice_test.gd"
## All six permutations with the starter sword, without the optional ward.
## Only this test harness has access to the automated walking graph.

const ORDERS := [[1,2,3], [1,3,2], [2,1,3], [2,3,1], [3,1,2], [3,2,1]]

var _shadow_first := false


func _run() -> void:
	for sequence in ORDERS:
		_shadow_first = sequence[1] > sequence[2]
		await _order(sequence)
	print("ALL ROUTES PASSED, ", count, " checks")
	get_tree().quit(failures)


func _order(sequence: Array) -> void:
	elapsed = 0
	print("ORDER ", sequence)
	seed(135 + sequence[0] * 10 + sequence[1])
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _wait(10)
	var game := get_tree().current_scene
	hero = game.player
	world = game.room
	hud = game.hud
	await _go(Basin.SEED)
	for hue in sequence:
		if not Run.defeated.is_empty():
			await _travel(0)
		await _follow_chart(hue)
		await _tap("interact")
		_check(world.active == hue and Run.weapon == 0 and not hero.shield, "awaken with starter blade")
		match hue:
			1: await _gold()
			2: await _tide_sword()
			3: await _petals()
		_check(Run.defeated.has(hue) and Run.crystals.has(hue), "crystal belongs to defeated titan")
	_check(Run.can_challenge(0), "crown unlocked in this order")
	await _travel(0)
	await _go(Basin.SEED + Vector2(0, 54))
	await _tap("interact")
	await _duel_sword()
	await _endgame()
	_check(Run.complete(), "whole pilgrimage without the ward")


func _first_clasp() -> void:
	if not _shadow_first:
		await super._first_clasp()
		return
	# Survive the first tide away from both loops, then use the shadow
	# first. The mask must also be solvable in reverse order.
	await _phase(&"strike")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _go(Basin.DEPTHS + Vector2(-29, 56))
	await _phase(&"sweep")
	await _go(Basin.DEPTHS + Vector2(-29, -8))
	await _phase(&"undertow")
	await _tap("fade")
	_axis(Vector2.DOWN)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(&"grip")
	_check(world.boss.broken == 0 and Run.faded, "side-step the first grip")
	await _cross_arena(1)
	await _lure(1)
	_check(world.boss.caught == [false, true], "start with the moon clasp")


func _follow_chart(hue: int) -> void:
	var to: Vector2 = Basin.SITES[hue]
	for i in 850:
		if hero.position.distance_to(to) < 56:
			break
		var path := walk_graph.route(hero.position, to)
		if path.size() < 2:
			break
		_axis(hero.position.direction_to(path[mini(4, path.size()-1)]))
		await get_tree().physics_frame
	_axis(Vector2.ZERO)
	await _wait(10)
	_check(world.site == hue, "walked to site %d via trail" % hue)


func _tide_sword() -> void:
	var o: Vector2 = Basin.SITES[2]
	await _phase(&"breach")
	await _go(o + Vector2(42, 20))
	await _phase(&"surge")
	await _reflect()
	await _phase(&"breach")
	await _go(o + Vector2(12, -25))
	await _phase(&"surge")
	await _reflect()
	if world.trial:
		await _phase(&"breach")
		await _go(o + Vector2(-41, 2))
		await _phase(&"surge")
		await _reflect()
	await _phase(Titan.FRACTURE)
	await _strike_core()


func _petals() -> void:
	await _phase(&"display")
	var moth = world.boss
	var o: Vector2 = Basin.SITES[3]
	var order: Array = moth.melody.duplicate()
	await _go(o + moth.FLOWERS[order[0]], 24)
	await _phase(&"play")
	for i in moth.required:
		var spot: Vector2 = o + moth.FLOWERS[order[i]]
		await _go(spot, 24)
		_axis(hero.position.direction_to(spot))
		await _tap("attack")
		_axis(Vector2.ZERO)
		await _wait(15)
		_check(moth.broken == i+1, "blade sounds one note")
	await _phase(Titan.FRACTURE)
	await _strike_core()


func _duel_sword() -> void:
	var king = world.boss
	for i in 3:
		await _phase(&"trace")
		await _wait(ceil(king.duration * 60) - 18)
		_axis(Vector2.LEFT if i != 1 else Vector2.RIGHT)
		await _tap("dash")
		_axis(Vector2.ZERO)
		await _phase(&"burn")
		await _go(king.position + king.body + Vector2(0, 61), 9)
		await _phase(&"throw")
		_axis(Vector2.UP)
		await _tap("attack")
		_axis(Vector2.ZERO)
		await _phase(&"rebound")
		await _phase(Titan.FRACTURE if i == 2 else &"recover")
		_check(king.broken == i + 1, "return blade with an ordinary cut")
	await _phase(Titan.FRACTURE)
	await _strike_core()
