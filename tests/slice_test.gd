extends Node
## Play the pilgrimage using normal inputs, chart travel and the default health.
## No teleporting actors, granting inventory, changing health or skipping phases.
var walk_graph := preload("res://tests/walk_graph.gd").new()
var hero: Player
var world: Room
var hud: Hud
var shots := ""
var failures := 0
var count := 0
var elapsed := 0
var _captured := {}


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
		# Keep captures from other suites separate from the main walkthrough.
		var suite := scene_file_path.get_file().get_basename()
		if suite != "slice_test":
			shots = shots.path_join(suite)
		DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _physics_process(_delta: float) -> void:
	elapsed += 1
	if not shots.is_empty() and is_instance_valid(world) and world.boss and hero.hp > 0:
		if world.active != Room.FINAL:
			_capture_motion()
	if elapsed > 12000:
		push_error("Timed out before completion")
		get_tree().quit(1)


func _capture_motion() -> void:
	var boss = world.boss
	var name := ""
	match boss.phase:
		Titan.INTRO:
			if boss.hue == 1 and boss.progress() > 0.88:
				name = "05_awakening"
		&"rest":
			if boss.hue == 1 and boss.time < 0.1:
				name = "05_impact"
		&"rush":
			if boss.broken > 0 and boss.progress() > 0.47:
				name = "05_charge"
		&"splash":
			if boss.broken > 0 and boss.progress() > 0.4:
				name = "09_spout"
		&"play":
			if boss.broken > 0 and boss.volley_time > 1.38:
				name = "12_silk"
		&"trace":
			if boss.broken > 0 and boss.progress() > 0.85:
				name = "14_coals"
		&"burn":
			if boss.progress() > 0.14:
				name = "14_fire"
		&"throw":
			if boss.broken > 0 and boss.time >= 0.10:
				name = "15_blades"
		Titan.FRACTURE:
			if boss.progress() > 0.64:
				name = ["16_orbit", "05_recoil", "09_tide", "12_pollen"][boss.hue]
	if not name.is_empty() and not _captured.has(name):
		_captured[name] = true
		_shot(name)


func _run() -> void:
	seed(1729)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _wait(8)
	var main := get_tree().current_scene
	hero = main.player
	world = main.room
	hud = main.hud
	_check_stairs()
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
		var path := walk_graph.route(hero.position, Basin.PINS[i])
		_check(not path.is_empty() and path[-1].distance_to(Basin.PINS[i]) < 12, "route reaches pin %d" % i)
	_check(hud.marked == 0, "chart opens on the nearest location")
	await _tap("move_right")
	await _shot("03_valley")
	await _tap("attack")
	_check(hud.page == Hud.Page.MAP, "chart has no tracking action")
	await _tap("interact")
	_check(hud.page == Hud.Page.MAP and hero.position.distance_to(Basin.SEED) < 20, "uncleared sites cannot be recalled")
	await _tap("atlas")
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
	await _route([Vector2(1208, 1059), Vector2(1095, 1016), Vector2(975, 896)])
	await _shot("04_cliffs")
	await _route([Vector2(819, 888), Vector2(600, 855), Vector2(522, 864)])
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
	await _endgame()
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


func _check_stairs() -> void:
	# Probe the real player shape without moving the actor. Each flight must
	# have a clear landing at both ends and a solid curb on either side.
	for flight in [Vector3i(616, 546, 76), Vector3i(872, 636, 60), Vector3i(1236, 720, 84),
			Vector3i(2082, 568, 76), Vector3i(1363, 1592, 56), Vector3i(2018, 1524, 64)]:
		var center := Vector2(flight.x, flight.y)
		var half_width: float = flight.z * 0.5
		for direction: Vector2 in [Vector2.UP, Vector2.DOWN]:
			var clear := true
			for lane: float in [7.0 - half_width, 0.0, half_width - 7.0]:
				var start := center - direction * 30 + Vector2(lane, 0)
				if hero.test_move(Transform2D(0, start), direction * 60):
					clear = false
			_check(clear, "cross stairs at %s toward %s" % [center, direction])
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
			var hit := KinematicCollision2D.new()
			var blocked := hero.test_move(Transform2D(0, center), side * (half_width + 4), hit)
			_check(blocked and absf(hit.get_travel().length() + 4 - half_width) < 2,
				"side wall at %s toward %s" % [center, side])
			# The last two treads widen below the curb. A projecting end can
			# trap the player here even if all straight paths are clear.
			var corner := center + side * (half_width + 1) + Vector2.DOWN * 23
			var diagonal := -side * 12 + Vector2.UP * 5
			_check(not hero.test_move(Transform2D(0, corner), diagonal)
				and not hero.test_move(Transform2D(0, corner + diagonal), -diagonal),
				"diagonal stair entrance at %s on %s" % [center, side])
		var area := Rect2i(int(center.x - half_width), int(center.y) - 30, flight.z, 60)
		_check(_clear_of_props(area), "stairs and landings visible at %s" % center)


func _clear_of_props(area: Rect2i) -> bool:
	for prop in world.terrain.get_children():
		if not prop is Sprite2D or prop.texture != Terraces.GROVE:
			continue
		var local := Rect2i(area.position - Vector2i(prop.position), area.size)
		var overlap := local.intersection(Rect2i(prop.get_rect()))
		for y in range(overlap.position.y, overlap.end.y):
			for x in range(overlap.position.x, overlap.end.x):
				if prop.is_pixel_opaque(Vector2(x, y)):
					return false
	return true


func _gold() -> void:
	var o: Vector2 = Basin.SITES[1]
	await _go(o + world.boss.bells[0])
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
	await _go(o + world.boss.bells[1])
	await _phase(&"lock")
	await _shot("05b_aim")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _phase(Titan.FRACTURE)
	await _shot("05c_skid")
	_check(world.boss.broken == 2, "second bell opens core")
	await _strike_core()


func _strike_core() -> void:
	# Follow the moving heart using ordinary directional input. Make one dash
	# through the returning tide or the sword orbit. Get behind the bronze shell.
	var boss = world.boss
	var dashed := false
	var swung := false
	var captured := false
	for i in 300:
		if boss.phase == Titan.FALL or hero.hp == 0:
			break
		if not boss.heart_active() or boss.phase == Titan.SEAL:
			_fail("missed heart %d at %s, hero %s HP %d" % [world.active, boss.core, boss.feet(), hero.hp])
			return
		var spot: Vector2 = boss.position + boss.core + Vector2(0, 9)
		var to := spot - hero.position
		var dest := spot
		if world.active == 1:
			var front := signf(boss.body.x - boss.core.x)
			dest.x -= front * 31
			if (hero.position.x - spot.x) * front > -12:
				dest.y += -34 if to.y > 0 else 34
		var dir := hero.position.direction_to(dest)
		_axis(dir if hero.position.distance_to(dest) > 6 else Vector2.ZERO)
		if boss.phase == Titan.OPEN and not captured:
			captured = true
			await _shot(["16_core", "05d_heart", "09b_manta", "12b_hearts"][world.active])
		if not dashed and hero.dash_cd <= 0:
			var rush: bool = world.active == 0 and to.length() < 98 and boss.progress() > 0.39
			if world.active == 2 and boss.feet().dot(boss.axis) - boss.crest < 41:
				rush = true
				_axis(-boss.axis)
			if rush:
				dashed = true
				await _tap("dash")
				continue
		if boss.phase == Titan.OPEN and hero.state == Player.State.MOVE and to.length() < 36:
			if world.active != 1 or to.x * signf(boss.body.x - boss.core.x) > 16:
				_axis(to.normalized())
				await _tap("attack")
				_axis(Vector2.ZERO)
				swung = true
				break
		await get_tree().physics_frame
	_axis(Vector2.ZERO)
	_check(swung and hero.hp > 0, "reach moving heart %d" % world.active)
	await _phase(Titan.FALL)
	for i in 130:
		if world.active < 0:
			break
		await get_tree().physics_frame
	await _wait(9)
	_check(world.active == -1 and hero.hp == Player.MAX_HP, "clean victory and reset")


func _memories() -> void:
	await _route([Vector2(416, 927), Vector2(432, 1053), Vector2(579, 1149), Vector2(698, 1131), Vector2(789, 1208)])
	_axis(Vector2.DOWN)
	await _wait(26)
	_axis(Vector2.ZERO)
	_check(hero.position.y < 1251, "cliff lip blocks walking across ravine")
	await _go(Vector2(789, 1208))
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
	await _route([Vector2(1430, 1347), Vector2(1335, 1442), Vector2(1355, 1586),
			Vector2(1485, 1689), Basin.MEMORIES[2]])
	await _tap("interact")
	_check(Run.echoes.has(2), "southern detour")
	await _route([Vector2(1734, 1728), Vector2(1901, 1685)])
	await _tap("dash")
	await _wait(41)
	await _go(Vector2(2010, 1518))
	await _route([Vector2(2087, 1382), Vector2(2220, 1311), Vector2(2445, 1363)])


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
	await _phase(Titan.FRACTURE)
	_check(world.boss.broken == 2, "vertical crest reflected")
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
	await _route([Vector2(2588, 1263), Vector2(2597, 1124), Vector2(2550, 957),
			Vector2(2364, 804), Vector2(2145, 732), Vector2(2087, 576), Vector2(2094, 459)])
	await _tap("dash")
	await _wait(41)
	await _go(Basin.MEMORIES[1])
	await _tap("interact")
	_check(Run.echoes.size() == 3, "three memories grant a ward")
	await _go(Vector2(2202, 479))
	await _tap("interact")
	await _wait(41)
	await _route([Vector2(2051, 387), Vector2(1961, 357), Vector2(1770, 365)])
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
	await _phase(Titan.FRACTURE)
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
		await _phase(Titan.FRACTURE if i == 2 else &"recover")
		_check(king.broken == i + 1, "return white blade %d" % (i+1))
	await _phase(Titan.FRACTURE)
	await _shot("16_fracture")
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


func _endgame() -> void:
	elapsed = 0
	_check(Run.guardians_cleared() and not Run.complete() and hud.page == Hud.Page.PLAY, "crown opens the roots, not the ending")
	var build := Vector2i(Run.weapon, Run.step)
	await _go(Basin.DESCENT)
	_check(world.at_descent(), "reach the stairs below the witness")
	await _shot("17a_roots")
	await _tap("interact")
	_check(world.active == Room.FINAL and not hero.shield and Run.chapter == Run.Chapter.THEFT, "four crystals take the place of health")
	await _wait(99)
	await _shot("17b_awakening")
	await _tap("attack")
	var previous := 4
	var saw_theft := false
	var saw_rift := false
	for tick in 2600:
		if Run.crystals.size() != previous:
			previous -= 1
			_check(Run.crystals.size() == previous and Run.stolen.size() == 4-previous and
				hero.hp == Player.MAX_HP and not Run.complete(), "each contact takes just one crystal, %d remain" % previous)
			if previous == 2:
				_check(Vector2i(Run.weapon,Run.step) == build, "reserve stolen before equipment")
			elif previous == 1:
				_check(Run.step == -1 and Run.weapon == build.x, "step taken before sword")
		if world.mirrors:
			break
		if not saw_theft and previous == 2 and world.boss.phase == &"siphon" and world.boss.progress() >= 0.44:
			saw_theft = true
			await _shot("17b_theft")
		if not saw_rift and world.boss.phase == &"drop" and world.boss.progress() >= 0.63:
			saw_rift = true
			await _shot("17b_rift")
		await get_tree().physics_frame
	_check(saw_theft and saw_rift, "crystals fly to the palm before the floor splits")
	_check(world.mirrors != null and Run.crystals.is_empty() and previous == 0 and hud.page == Hud.Page.PLAY, "exile instead of defeat")
	await _solve_pools()
	await _go(Basin.DESCENT)
	await _tap("interact")
	_check(world.active == Room.FINAL and Run.chapter == Run.Chapter.REMATCH, "return to the giant")
	await _win_rematch()
	_check(hud.page == Hud.Page.END and Run.complete(), "giant falls and ending opens")
	_check(Run.crystals == [Crystals.PRISM, Crystals.MONO] and Run.stolen.is_empty(), "four hues fused into a single prism")
	_check(Vector2i(Run.weapon, Run.step) == build and not Run.faded, "prism remembers equipped pair")


func _solve_pools() -> void:
	var land := world.mirrors
	var at := land.position
	await _tap("atlas")
	_check(hud.page == Hud.Page.PLAY, "cannot bypass the pools by map recall")
	await _tap("fade")
	_check(not Run.knows_fade() and not Run.faded, "cannot cast the skill yet")
	await _go(at+MirrorLand.PLATES[0])
	await _shot("17c_water")
	for i in 190:
		if world.echo.matches(false, hero.position, 18) and world.echo.remaining > 1.8:
			break
		await get_tree().physics_frame
	_check(Run.faded and world.echo.remaining > 1.8 and not land.open[0], "water makes a bright imprint")
	await _go(at+MirrorLand.PLATES[1])
	_check(land.open[0] and not land.open[1], "traveller and echo hold two plates")
	await _go(at+Vector2(0,792))
	await _go(at+Vector2(0,660))
	for side in 2:
		await _go(at+MirrorLand.RINGS[side])
		for tick in 370:
			if land.caught[side]:
				break
			await get_tree().physics_frame
		_check(land.caught[side] and Run.faded == (side==0), "statue %d caught the matching imprint" % side)
		await _shot("17d_statue_%d" % side)
	await _go(at+Vector2(0,470))
	await _go(at+MirrorLand.SPRING)
	_check(Run.crystals == [Crystals.MONO] and Run.weapon == Crystals.MONO and not Run.faded, "take black and white crystal")
	await _shot("17e_spring")
	await _cross_streams()


func _cross_streams() -> void:
	var at := world.mirrors.position
	await _tap("fade")
	await _go(at+Vector2(0,228))
	_check(Run.faded and Run.world_restore == 0 and world.echo.matches(false,at+MirrorLand.SPRING,16), "pass the color current in gray")
	await _shot("17f_veil")
	await _tap("fade")
	_axis(Vector2.UP)
	for tick in 110:
		if world.mirrors == null:
			break
		await get_tree().physics_frame
	_axis(Vector2.ZERO)
	await _wait(10)
	_check(world.mirrors == null and Run.chapter == Run.Chapter.RETURN and not Run.faded and not hero.shield,
			"return through the shadow with color restored")


func _win_rematch() -> void:
	await _first_clasp()
	await _break_second()
	await _strike_giant()


func _first_clasp() -> void:
	var at := Basin.DEPTHS
	await _phase(&"strike")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _go(at+Vector2(-100,56))
	await _phase(&"sweep")
	await _go(at+UnseenRig.RINGS[0],7)
	await _lure(0)


func _break_second() -> void:
	var side := 1 if world.boss.caught[0] else 0
	await _cross_arena(side)
	await _lure(side)
	await _phase(Titan.FRACTURE)
	await _go(Basin.DEPTHS + Vector2(39 if side == 1 else -39, 32), 6)
	await _shot("17h_torn")
	await _phase(Titan.OPEN)


func _cross_arena(side: int) -> void:
	var at := Basin.DEPTHS
	await _phase(&"borrow")
	await _wait(35)
	_axis(Vector2.RIGHT if side == 1 else Vector2.LEFT)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _go(at + Vector2(100 if side == 1 else -100, 52))
	await _phase(&"strike")
	_axis(Vector2.UP)
	await _tap("dash")
	_axis(Vector2.ZERO)
	await _wait(16)
	if world.boss.broken == 0:
		await _go(at + Vector2(100 if side == 1 else -100, 56))
		await _phase(&"sweep")
	await _go(at + UnseenRig.RINGS[side], 7)


func _lure(side: int) -> void:
	var previous := world.boss.broken
	await _phase(&"undertow")
	await _tap("fade")
	_check(world.echo.matches(side==1,Basin.DEPTHS+UnseenRig.RINGS[side],25), "leave echo on clasp %d" % side)
	_axis(Vector2.DOWN)
	await _tap("dash")
	await _wait(9)
	_axis(Vector2.ZERO)
	await _shot("17g_tide_%d" % side)
	await _phase(&"grip")
	_check(world.boss.broken == previous + 1 and world.boss.caught[side], "giant grabs its own clasp %d" % side)


func _strike_giant() -> void:
	var giant := world.boss
	await _shot("17i_heart")
	var previous := giant.core
	for tick in 85:
		if giant.phase != Titan.OPEN:
			break
		var to := giant.position + giant.core + Player.STRIKE_HEIGHT - hero.position
		# Lead the swinging heart by the startup and extension of the blade.
		var motion := giant.core - previous
		previous = giant.core
		_axis((to + motion * 7).normalized())
		if tick >= 2 and to.length() < 37 and hero.state == Player.State.MOVE:
			await _tap("attack")
			break
		await get_tree().physics_frame
	_axis(Vector2.ZERO)
	await _phase(Titan.FALL)
	await _wait(136)
	await _shot("17j_fusion")
	await _wait(48)
