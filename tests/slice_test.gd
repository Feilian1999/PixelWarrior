extends Node
## Play the pilgrimage using normal inputs, chart travel and the default health.
## No teleporting actors, granting inventory, changing health or skipping phases.
var hero: Player
var world: Room
var hud: Hud
var shots := ""
var failures := 0
var count := 0
var elapsed := 0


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
		shots = args[0]
		DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _physics_process(_delta: float) -> void:
	elapsed += 1
	if elapsed > 12000:
		push_error("Timed out before completion")
		get_tree().quit(1)


func _run() -> void:
	seed(1729)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _wait(8)
	var main := get_tree().current_scene
	hero = main.player
	world = main.room
	hud = main.hud
	_check(Run.weapon == -1 and Run.step == -1 and Run.crystals.is_empty(), "faded start / two empty sockets")
	_check(world.active < 0 and get_tree().get_nodes_in_group("enemies").is_empty(), "no waves at spawn")
	await _tap("attack")
	_check(hero.state == Player.State.MOVE, "no weapon before picking up the seed")
	await _shot("01_origin")
	await _tap("socket")
	await _shot("02_empty")
	await _tap("attack")
	_check(Run.weapon == -1, "locked crystal cannot be equipped")
	await _tap("socket")
	await _go(Basin.SEED)
	_check(Run.crystals == [0] and Run.weapon == 0 and Run.step < 0, "walk to collect the ember")
	await _tap("interact")
	_check(world.active < 0, "the crown stays asleep until the three returns")
	await _tap("atlas")
	for i in range(1, Basin.PINS.size()):
		var path := world.trail.route(hero.position, Basin.PINS[i])
		_check(not path.is_empty() and path[-1].distance_to(Basin.PINS[i]) < 12, "route reaches pin %d" % i)
	await _shot("03_valley")
	await _tap("attack")
	_check(world.waypoint == 1, "mark golden grounds on chart")
	for phase in 3:
		await _tap("attack")
		_check(int(hero.strike) == phase, "sword combo %d" % (phase + 1))
		await _wait(23)
	Input.action_press("attack")
	await _wait(38)
	Input.action_release("attack")
	await _wait(6)
	_check(hero.strike == Player.Strike.CHARGE, "hold and release charged strike")
	await _wait(25)
	await _route([Vector2(805, 706), Vector2(730, 677), Vector2(650, 597)])
	await _shot("04_cliffs")
	await _route([Vector2(546, 592), Vector2(400, 570), Vector2(348, 596)])
	_check(world.active < 0 and world.site == 1, "west route reaches a dormant titan")
	await _tap("interact")
	_check(world.active == 1, "interact to awaken the chimer")
	await _gold()
	_check(Run.crystals.has(1) and Run.step == 1 and Run.defeated == [1], "first victory auto-fills movement socket")
	await _tap("socket")
	await _shot("06_crystals")
	await _tap("swap")
	_check(Run.weapon == 1 and Run.step == 0, "swap crystal roles")
	await _tap("move_down")
	await _tap("attack")
	_check(Run.weapon == 1, "locked tide crystal stays unavailable")
	await _tap("socket")
	await _tap("attack")
	await _wait(7)
	await _shot("07_lance")
	await _wait(22)
	await _memories()
	await _lake()
	await _garden()
	await _king()
	_check(Run.complete() and Run.world_restore == 1.0, "all four colors restored")
	_check(hud.page == Hud.Page.END, "ending reached")
	await _wait(23)
	await _shot("17_finale")
	await _tap("attack")
	await _wait(25)
	await _shot("18_restored")
	await _tap("atlas")
	Input.action_press("restart")
	await _wait(110)
	Input.action_release("restart")
	_check(get_tree().current_scene != main and Run.crystals.is_empty() and Run.defeated.is_empty(), "explicit fresh journey")
	print("ALL CHECKS PASSED" if failures == 0 else "FAILED")
	print(count, " checks, ", elapsed, " physics ticks")
	get_tree().quit(failures)


func _gold() -> void:
	var o: Vector2 = Basin.SITES[1]
	await _go(o + Vector2(-115, 7))
	await _phase(&"aim")
	await _shot("05a_gold")
	await _tap("socket")
	var frozen := world.boss.time
	await _wait(24)
	_check(world.boss.time == frozen, "gem page pauses duel")
	await _tap("back")
	await _phase(&"lock")
	_axis(Vector2.DOWN)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(&"rest")
	_check(world.boss.broken == 1, "first bell rings")
	await _wait(24)
	_axis(Vector2.RIGHT)
	await _tap("dash")
	await _go(o + Vector2(109, 8))
	await _phase(&"lock")
	await _shot("05b_aim")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(Titan.OPEN)
	await _shot("05c_open")
	_check(world.boss.broken == 2, "second bell opens core")
	await _strike_core()


func _strike_core() -> void:
	var spot := world.boss.position + world.boss.core + Vector2(0, 9)
	await _go(spot, 22)
	_axis(hero.position.direction_to(spot))
	await _tap("attack")
	_axis(Vector2.ZERO)
	await _phase(Titan.FALL)
	await _wait(68)
	_check(world.active == -1 and hero.hp == Player.MAX_HP, "clean victory and reset")


func _memories() -> void:
	await _route([Vector2(277, 618), Vector2(288, 702), Vector2(386, 766), Vector2(465, 754), Vector2(526, 805)])
	_axis(Vector2.DOWN)
	await _wait(26)
	_axis(Vector2.ZERO)
	_check(hero.position.y < 834, "cliff lip blocks walking across ravine")
	await _go(Vector2(526, 805))
	await _tap("dash")
	_check(hero.state == Player.State.VAULT, "dash on a wind glyph launches a vault")
	await _wait(12)
	await _shot("08a_vault")
	await _wait(24)
	await _go(Basin.MEMORIES[0])
	await _tap("interact")
	_check(Run.echoes == [0], "recover first optional memory")
	await _tap("interact")
	_check(Run.echoes.size() == 1, "no duplicate memories")
	await _travel(0)
	await _route([Vector2(953, 898), Vector2(890, 961), Vector2(903, 1057),
			Vector2(990, 1126), Basin.MEMORIES[2]])
	await _tap("interact")
	_check(Run.echoes.has(2), "southern detour")
	await _route([Vector2(1156, 1152), Vector2(1267, 1123)])
	await _tap("dash")
	await _wait(41)
	await _go(Vector2(1340, 1012))
	await _route([Vector2(1391, 921), Vector2(1480, 874), Vector2(1612, 906)])


func _travel(id: int) -> void:
	await _tap("atlas")
	for i in Basin.PINS.size():
		if hud.marked == id:
			break
		await _tap("move_right")
	await _tap("interact")
	_check(hero.position.distance_to(Basin.SITES[id]) < 88, "chart recall to site %d" % id)
	await _wait(5)


func _lake() -> void:
	var o: Vector2 = Basin.SITES[2]
	await _tap("interact")
	_check(world.active == 2, "southern path leads to the manta")
	for i in 810:
		if hero.hp == 0:
			break
		await get_tree().physics_frame
	_check(hud.page == Hud.Page.DOWN and hero.hp == 0, "standing still loses to the tide")
	await _wait(25)
	await _shot("08b_death")
	await _tap("restart")
	_check(hero.hp == Player.MAX_HP and world.active == 2 and Run.defeated == [1], "retry keeps crystals and prior victories")
	await _phase(&"breach")
	await _go(o + Vector2(46, 27))
	await _phase(&"surge")
	await _wait(36)
	await _shot("09a_surge")
	await _reflect()
	_check(world.boss.broken == 1, "dash against a horizontal wave")
	await _phase(&"breach")
	await _go(o + Vector2(13, -20))
	await _phase(&"surge")
	await _reflect()
	await _phase(Titan.OPEN)
	_check(world.boss.broken == 2, "vertical crest reflected")
	await _shot("09b_manta")
	await _strike_core()
	_check(Run.crystals.has(2) and Run.world_restore == 0.5, "two victories restore half the valley")
	await _tap("socket")
	await _tap("move_down")
	await _tap("attack")
	await _tap("socket")
	_check(Run.weapon == 2 and Run.step == 0, "tide disc with ember step")
	await _tap("dash")
	await _wait(10)
	_check(hero.empowered > 0, "ember step empowers next swing")
	await _tap("attack")
	_check(hero.strike == Player.Strike.CHARGE, "empowered strike without charging")
	await _wait(16)
	await _shot("10_disc")
	await _wait(20)


func _reflect() -> void:
	var boss = world.boss
	for i in 180:
		if (hero.position - boss.position).dot(boss.axis) - boss.crest < 44:
			break
		await get_tree().physics_frame
	_axis(-boss.axis)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(&"return")


func _garden() -> void:
	await _route([Vector2(1725, 842), Vector2(1731, 749), Vector2(1700, 638),
			Vector2(1576, 536), Vector2(1430, 488), Vector2(1391, 384), Vector2(1396, 306)])
	await _tap("dash")
	await _wait(41)
	await _go(Basin.MEMORIES[1])
	await _tap("interact")
	_check(Run.echoes.size() == 3, "three memories grant a ward")
	await _go(Vector2(1468, 319))
	await _tap("interact")
	await _wait(41)
	await _route([Vector2(1367, 258), Vector2(1307, 238), Vector2(1198, 256)])
	await _tap("interact")
	_check(world.active == 3 and hero.shield, "eastern ridge reaches the dream garden with ward")
	await _phase(&"display")
	var moth = world.boss
	await _wait(16)
	await _shot("11_flowers")
	var order: Array = moth.melody.duplicate()
	var o: Vector2 = Basin.SITES[3]
	var wrong: Vector2 = o + moth.FLOWERS[order[3]]
	await _go(wrong, 20)
	await _phase(&"play")
	_axis(hero.position.direction_to(wrong))
	await _tap("attack")
	_axis(Vector2.ZERO)
	await _phase(&"wrong")
	await _phase(&"display")
	_check(order == moth.melody, "wrong flower replays the same melody")
	await _go(o + moth.FLOWERS[order[0]], 24)
	await _phase(&"play")
	for i in 3:
		var spot: Vector2 = o + moth.FLOWERS[order[i]]
		await _go(spot, 27)
		_axis(hero.position.direction_to(spot))
		await _tap("attack")
		_axis(Vector2.ZERO)
		await _wait(13)
		_check(moth.broken == i+1, "tide disc plays note %d once" % (i+1))
		if i == 1:
			await _shot("12_beams")
	await _phase(Titan.OPEN)
	await _wait(12)
	await _strike_core()
	_check(Run.can_challenge(0) and Run.crystals.size() == 4, "crown awakens")
	await _tap("socket")
	await _tap("move_down")
	await _tap("attack")
	await _tap("move_right")
	await _tap("move_up")
	await _tap("move_up")
	await _tap("attack")
	_check(Run.weapon == 3 and Run.step == 2, "dream nova with tide grace")
	await _shot("13_all_gems")
	await _tap("socket")
	await _tap("swap")
	await _tap("swap")
	_check(Run.weapon == 3 and Run.step == 2, "quick swap outside the menu")
	await _travel(0)


func _king() -> void:
	await _go(Basin.SEED + Vector2(0, 60))
	await _tap("interact")
	_check(world.active == 0, "final duel at the starting tree")
	await _tap("back")
	await _wait(21)
	_check(hud.page == Hud.Page.RETREAT, "retreat requires a choice")
	await _tap("attack")
	_check(not hero.in_duel and Run.defeated.size() == 3, "retreat preserves progress")
	await _tap("interact")
	var king = world.boss
	for i in 3:
		await _phase(&"trace")
		if i == 1:
			await _shot("14_king")
		# Lure every fire circle to one place, then dash out of the cluster.
		await _wait(ceil(king.duration * 60) - 18)
		_axis(Vector2.LEFT if i == 0 or i == 2 else Vector2.RIGHT)
		await _tap("dash")
		_axis(Vector2.ZERO)
		await _wait(7)
		_check(hero.invulnerable > 0, "tide step grants grace after dash")
		await _phase(&"burn")
		await _go(king.position + king.body + Vector2(0, 61), 9)
		await _phase(&"throw")
		if i == 1:
			await _shot("15_sword")
		await _tap("attack")
		await _phase(&"rebound")
		await _wait(25)
		_check(king.broken == i + 1, "return white blade %d" % (i+1))
	await _phase(Titan.OPEN)
	await _shot("16_core")
	await _strike_core()


func _phase(wanted: StringName, timeout := 300) -> void:
	for i in timeout:
		if not world.boss or hero.hp == 0:
			break
		if world.boss.phase == wanted:
			return
		await get_tree().physics_frame
	var phase := str(world.boss.phase) if world.boss else "no boss"
	_fail("waiting for %s, got %s at %s HP %d" % [wanted, phase, hero.position, hero.hp])


func _route(points: Array) -> void:
	for p in points:
		await _go(p)


func _go(to: Vector2, tolerance := 9.0) -> void:
	for i in 280:
		if hero.position.distance_to(to) <= tolerance:
			_axis(Vector2.ZERO)
			await _wait(6)
			return
		_axis(hero.position.direction_to(to))
		await get_tree().physics_frame
	_axis(Vector2.ZERO)
	_fail("blocked walking to %s at %s" % [to, hero.position])


func _axis(dir: Vector2) -> void:
	for key in ["move_up", "move_down", "move_left", "move_right"]:
		Input.action_release(key)
	if absf(dir.x) > 0.38:
		Input.action_press("move_right" if dir.x > 0 else "move_left")
	if absf(dir.y) > 0.38:
		Input.action_press("move_down" if dir.y > 0 else "move_up")


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(4)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	count += 1
	if ok:
		print("  ok   ", label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	print("  FAIL ", label)
	failures += 1
	get_tree().quit(failures)


func _shot(name: String) -> void:
	if shots.is_empty():
		return
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var err := get_tree().root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
	if err != OK:
		_fail("screenshot write %s" % name)
