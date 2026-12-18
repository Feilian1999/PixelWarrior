class_name MirrorLand
extends Node2D
## A single descent followed by an ascent through the three pools.
signal learned
signal escaped
const START := Vector2(0, 1012)
const PLATES := [Vector2(-83, 914), Vector2(83, 914)]
const RINGS := [Vector2(-90, 614), Vector2(90, 614)]
const SPRING := Vector2(0, 360)
const EXIT := Vector2(0, 101)
const GATES := [772.0, 449.0]
const STREAMS := [267.0, 183.0]
const PERIOD := 2.65
const WHITE := PaletteLib.WHITE
const INK := PaletteLib.INK

var hero: Player
var echo: ColorEcho
var clock := 0.0
var tide := 0.0
var pressed := [false, false]
var caught := [false, false]
var open := [false, false]
var lift := [0.0, 0.0]
var _grab := [0.0, 0.0]
var _hands: Array[Sprite2D] = []
var _loops: Array[Sprite2D] = []
var _objects := RelicLayer.new()
var _stone := Node2D.new()
var _reset_time := 0.0
var _finished := false


func _ready() -> void:
	# Resolve gates after the player has taken the current step.
	process_physics_priority = 1
	var floor_art := Sprite2D.new()
	floor_art.texture = preload("res://assets/terrain/mirrors_index.png")
	floor_art.material = PaletteLib.make("basin")
	floor_art.position = Vector2(0, 608)
	add_child(floor_art)
	var walls := StaticBody2D.new()
	walls.collision_layer = Layers.WORLD
	walls.collision_mask = 0
	var banks := CollisionShape2D.new()
	banks.shape = preload("res://assets/terrain/mirror_banks.tres")
	walls.add_child(banks)
	add_child(walls)
	add_child(_stone)
	_stone.draw.connect(_draw_water)
	_objects.setup(VesperArt.RELICS, "vesper", _draw_objects)
	add_child(_objects)
	for i in 2:
		var ring := VesperArt.piece(VesperArt.MASK, 10+2*i)
		ring.position = RINGS[i]
		add_child(ring)
		_loops.append(ring)
		var hand := VesperArt.piece(VesperArt.HAND, 8*i, 0.52)
		add_child(hand)
		_hands.append(hand)
	_pose(0.0)
	Fx.sound(self, "ebb")
	Fx.burst(self, START, PaletteLib.JADE)


func camera_focus() -> Vector2:
	return Vector2(0, clampf(hero.position.y - position.y - 35.0, 182.0, 1000.0))


func region() -> String:
	var y := hero.position.y - position.y
	return "水鏡" if y > GATES[0] else ("雙掌" if y > GATES[1] else "靜泉")


func _physics_process(delta: float) -> void:
	if _finished:
		return
	clock += delta
	_reset_time = maxf(0, _reset_time - delta)
	var local := hero.position - position
	if not Run.knows_fade():
		tide += delta
		if tide >= PERIOD:
			tide -= PERIOD
			echo.capture(hero)
			Run.set_faded(not Run.faded)
		_mechanisms(local)
		if open[1] and local.distance_to(SPRING) <= 24:
			echo.erase()
			Run.learn_fade()
			Fx.sound(self, "win")
			Fx.burst(self, SPRING, WHITE)
			learned.emit()
		elif local.y < 326:
			hero.position.y = position.y + 326
			hero.velocity.y = maxf(0, hero.velocity.y)
	else:
		_cross(local)
	for i in 2:
		if open[i]:
			lift[i] = minf(1.0, lift[i] + delta * 1.8)
		if lift[i] < 0.88 and local.y < GATES[i] + 10:
			hero.position.y = position.y + GATES[i] + 10
			hero.velocity.y = maxf(0, hero.velocity.y)
			break
	_pose(delta)
	_stone.queue_redraw()
	_objects.queue_redraw()


func _mechanisms(local: Vector2) -> void:
	if not open[0]:
		for i in 2:
			var at: Vector2 = PLATES[i]
			var on_pad := local.distance_to(at) < 24 or (echo.remaining > 0 and echo.position.distance_to(position + at) < 24)
			if on_pad and not pressed[i]:
				Fx.sound(self, "note%d" % i)
				Fx.burst(self, at, PaletteLib.JADE)
			pressed[i] = on_pad
		if pressed[0] and pressed[1]:
			_open_gate(0)
	elif not open[1]:
		for i in 2:
			if not caught[i] and echo.matches(i == 1, position + RINGS[i], 31):
				caught[i] = true
				echo.erase()
				Fx.sound(self, "clasp")
				Fx.burst(self, RINGS[i], PaletteLib.FIRE if i == 0 else WHITE)
		if _grab[0] >= 1.0 and _grab[1] >= 1.0:
			_open_gate(1)


func _open_gate(i: int) -> void:
	open[i] = true
	echo.erase()
	Fx.sound(self, "gong")
	Fx.shake(0.27)
	Fx.burst(self, Vector2(0, GATES[i]), PaletteLib.JADE)


func _cross(local: Vector2) -> void:
	# Both streams span the full bridge and are thicker than one dash tick.
	for i in 2:
		if absf(local.y - STREAMS[i]) < 13 and Run.faded != (i == 0):
			Fx.burst(self, local, WHITE)
			Fx.sound(self, "surf")
			Fx.shake(0.22)
			echo.erase()
			hero.place(position + SPRING)
			Run.set_faded(false)
			_reset_time = 0.44
			return
	if local.distance_to(EXIT) < 28 and not Run.faded:
		_finished = true
		escaped.emit()


func _pose(delta: float) -> void:
	for i in 2:
		if caught[i]:
			_grab[i] = minf(1.0, _grab[i] + delta * 2.6)
		var grip: float = _grab[i]
		var ring: Vector2 = RINGS[i] + Vector2((-44 if i == 0 else 44) * lift[1], 0)
		_loops[i].position = ring.round()
		Titan.set_frame(_loops[i], 10 + 2*i + int(caught[i]))
		var ready := Run.faded == (i == 1)
		var reach := 14.0 * smoothstep(0.55, 1.0, tide/PERIOD) if ready else 0.0
		_hands[i].position = (ring - Vector2(0, lerpf(90.0-reach, 15.0, grip))).round()
		var pose := 2 if ready else 0
		if caught[i]:
			pose = 2 + roundi(3*grip)
		Titan.set_frame(_hands[i], 8*i + pose)


func _draw_water() -> void:
	if clock < 1.0:
		_stone.draw_set_transform(START, 0, Vector2(1, 0.42))
		for j in 3:
			var age := clock - j*0.13
			if age > 0 and age < 0.74:
				_stone.draw_arc(Vector2.ZERO, 12 + 58*age, 0, TAU, 40,
						PaletteLib.SURF if age > 0.4 else PaletteLib.JADE)
		_stone.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var gate: float = GATES[i]
		var gap := roundi(52 * smoothstep(0.0, 1.0, lift[i]))
		for side in [-1, 1]:
			var x: int = side * (gap + 25)
			_stone.draw_rect(Rect2(x-26, gate-34, 52, 38), INK)
			for j in 4:
				_stone.draw_rect(Rect2(x-24, gate-32+j*8, 48, 7), PaletteLib.SLATE)
				_stone.draw_rect(Rect2(x-23, gate-32+j*8, 46, 1), PaletteLib.DUSK)
			VesperArt.jewel(_stone, Vector2(x-side*16, gate-16), 2 if open[i] else -1, 8)
		if not Run.knows_fade():
			var r := floorf(12 + 62 * tide / PERIOD)
			var pool := Vector2(0, 922 if i == 0 else 604)
			for j in 2:
				_stone.draw_set_transform(pool, 0, Vector2(1, 0.52))
				_stone.draw_arc(Vector2.ZERO, r + 4*j, 0, TAU, 48, PaletteLib.SLATE if j else PaletteLib.DUSK)
			_stone.draw_set_transform(Vector2.ZERO)
		var lock_pos: Vector2 = _loops[i].position
		VesperArt.chain(_stone, Vector2(-42 if i==0 else 42, GATES[1]), lock_pos, 13)
	for j in 34:
		var at := Vector2(122*sin(j*3.26 + clock*0.1), 922 + 55*cos(j*2.2))
		if j%2:
			at.y -= 318
		_stone.draw_rect(Rect2(at.round(), Vector2(3 + roundi(2*sin(j+clock)), 1)), PaletteLib.SURF)
	if _reset_time > 0:
		_stone.draw_arc(SPRING, 36*(1-_reset_time/0.45), 0, TAU, 24, WHITE)


func _draw_objects() -> void:
	for i in 2:
		_objects.stamp(24 + 2*i + int(pressed[i]), PLATES[i])
		VesperArt.current(_objects, i, int(clock*8), STREAMS[i], 56)
	if not Run.knows_fade():
		_objects.stamp(16 + int(clock*6)%4, SPRING - Vector2(0, 12 + sin(clock*3)*3))
	else:
		_objects.stamp(3 + int(clock*9)%5, EXIT - Vector2(0, 6))
